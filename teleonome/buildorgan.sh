#!/bin/bash
# buildorgan.sh - builds one organ from its public GitHub repository, on the Pi itself.
#
#   ./buildorgan.sh <repository> [branch]      e.g. ./buildorgan.sh cerebellum
#
# The organ's pom puts its jar in /home/pi/Teleonome (outputDirectory ../../ from /home/pi/Teleonome/build/<repo>).
# Every organ's pom has organbuilder as its parent (relativePath ../organbuilder/pom.xml), so organbuilder is
# cloned or updated beside it and its pom installed in ~/.m2 first (2026-12-21: a Pi made from the factory's bundle
# has no build folder, and a single organ could not build there). Organs that use the framework need it installed in
# ~/.m2: ./buildorgan.sh framework first, or ./buildorgans.sh framework <organ>, which keeps that order.
# Restart the organ afterwards (Medula restarts a dead one within 5 minutes).
#
# ./buildorgan.sh organbuilder builds every organ (organbuilder's pom builds them all, in order).
set -euo pipefail

if [ $# -lt 1 ]; then
    echo "usage: $0 <repository> [branch]"
    exit 1
fi
REPO="$1"
BRANCH="${2:-}"
OWNER="${TELEONOME_GITHUB_OWNER:-arifainchtein}"
BUILD=/home/pi/Teleonome/build

command -v git >/dev/null || { echo "git is not installed: sudo apt-get install -y git"; exit 1; }
command -v mvn >/dev/null || { echo "maven is not installed: sudo apt-get install -y maven"; exit 1; }

# clone_or_update <repository> [branch]: public repositories, no password, no key
clone_or_update() {
    local repo="$1" branch="${2:-}"
    if [ -d "$repo/.git" ]; then
        git -C "$repo" fetch --quiet origin
        if [ -n "$branch" ]; then git -C "$repo" checkout --quiet "$branch"; fi
        git -C "$repo" pull --quiet --ff-only
    elif [ -n "$branch" ]; then
        git clone --quiet --branch "$branch" --single-branch "https://github.com/$OWNER/$repo.git"
    else
        git clone --quiet "https://github.com/$OWNER/$repo.git"
    fi
    echo "$repo at $(git -C "$repo" log -1 --format='%h %ci %s')"
}

mkdir -p "$BUILD"
cd "$BUILD"
if [ "$REPO" != organbuilder ]; then
    # the parent pom: beside the organ for its build, and in ~/.m2 for the organs that depend on this one
    clone_or_update organbuilder
    mvn -q -N -f organbuilder/pom.xml install
fi
clone_or_update "$REPO" "$BRANCH"
cd "$REPO"
# install as well as package: the framework (and deviceviews) must be in ~/.m2 for the organs that use them.
# Not -q (2026-12-21): Maven shows what it downloads and builds, so a long first build on a Pi does not look stuck
mvn -B clean install -DskipTests
echo "built $REPO"
