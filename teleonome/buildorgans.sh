#!/bin/bash
# buildorgans.sh - builds every organ of a Teleonome from its public GitHub repository, on the Pi itself.
# A Teleonome made by the factory never needs this (createteleonome.sh installs jars built elsewhere); it is the
# machinery for anyone who wants to build their own, or to rebuild after changing the source.
#
#   ./buildorgans.sh [branch]        clone or update all the repositories in /home/pi/Teleonome/build, then build them
#
# Each organ's pom puts its jar two folders up (outputDirectory ../../), so built in /home/pi/Teleonome/build/<repo>
# the jars land where the Teleonome runs them: /home/pi/Teleonome/*.jar, heart/Heart.jar, tomcat/webapps/ROOT.war.
# Stop the organs first if the Teleonome is running (sudo systemctl stop teleonome; sudo pkill -f '\.jar'), or the
# running ones keep the old jar until they restart.
set -euo pipefail

BRANCH="${1:-}"
OWNER="${TELEONOME_GITHUB_OWNER:-arifainchtein}"
BUILD=/home/pi/Teleonome/build
# organbuilder first: its pom is the one that builds all the others, in the right order (framework first)
REPOS="organbuilder deviceviews framework TeleonomeHypothalamus medula heart hippocampus cerebellum thalamus teleonomewebapp fertilizer serialtalker sertoli birthcertificatecreator"

command -v git >/dev/null || { echo "git is not installed: sudo apt-get install -y git"; exit 1; }
command -v mvn >/dev/null || { echo "maven is not installed: sudo apt-get install -y maven"; exit 1; }
mkdir -p "$BUILD"
cd "$BUILD"

for repo in $REPOS; do
    echo "== $repo =="
    if [ -d "$repo/.git" ]; then
        git -C "$repo" fetch --quiet origin
        if [ -n "$BRANCH" ]; then git -C "$repo" checkout --quiet "$BRANCH"; fi
        git -C "$repo" pull --quiet --ff-only
    else
        # public repositories: no password, no key
        if [ -n "$BRANCH" ]; then
            git clone --quiet --branch "$BRANCH" --single-branch "https://github.com/$OWNER/$repo.git"
        else
            git clone --quiet "https://github.com/$OWNER/$repo.git"
        fi
    fi
    echo "   $(git -C "$repo" log -1 --format='%h %ci %s')"
done

echo "== building (this takes a while on a Pi) =="
mvn -q -f organbuilder/pom.xml clean package -DskipTests
echo "== done =="
ls -la /home/pi/Teleonome/*.jar /home/pi/Teleonome/heart/Heart.jar /home/pi/Teleonome/tomcat/webapps/ROOT.war 2>/dev/null || true
