#!/bin/bash
# buildorgan.sh - builds one organ from its public GitHub repository, on the Pi itself.
#
#   ./buildorgan.sh <repository> [branch]      e.g. ./buildorgan.sh cerebellum
#
# The organ's pom puts its jar in /home/pi/Teleonome (outputDirectory ../../ from /home/pi/Teleonome/build/<repo>).
# It needs the framework already installed in the local Maven repository: run buildorgans.sh once first, or
# ./buildorgan.sh framework. Restart the organ afterwards (Medula restarts a dead one within 5 minutes).
set -euo pipefail

if [ $# -lt 1 ]; then
    echo "usage: $0 <repository> [branch]"
    exit 1
fi
REPO="$1"
BRANCH="${2:-}"
OWNER="${TELEONOME_GITHUB_OWNER:-arifainchtein}"
BUILD=/home/pi/Teleonome/build

mkdir -p "$BUILD"
cd "$BUILD"
if [ -d "$REPO/.git" ]; then
    git -C "$REPO" fetch --quiet origin
    if [ -n "$BRANCH" ]; then git -C "$REPO" checkout --quiet "$BRANCH"; fi
    git -C "$REPO" pull --quiet --ff-only
else
    if [ -n "$BRANCH" ]; then
        git clone --quiet --branch "$BRANCH" --single-branch "https://github.com/$OWNER/$REPO.git"
    else
        git clone --quiet "https://github.com/$OWNER/$REPO.git"
    fi
fi
echo "$REPO at $(git -C "$REPO" log -1 --format='%h %ci %s')"
cd "$REPO"
# install as well as package: the framework (and deviceviews) must be in ~/.m2 for the organs that use them
mvn -q clean install -DskipTests
echo "built $REPO"
