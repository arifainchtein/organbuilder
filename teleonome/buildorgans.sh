#!/bin/bash
# buildorgans.sh - builds a Teleonome's organs from their public GitHub repositories, on the Pi itself.
# A Teleonome made by the factory gets jars built elsewhere (createteleonome.sh --bundle); this is the machinery for
# anyone who builds their own, or to rebuild after changing the source.
#
#   ./buildorgans.sh <organ> [<organ> ...]   e.g. ./buildorgans.sh framework TeleonomeHypothalamus
#                                            builds those with buildorgan.sh, always in dependency order (framework
#                                            first), whatever order they are given in (as on annabelle-teleonome)
#   ./buildorgans.sh                         clones or updates every repository in /home/pi/Teleonome/build and builds
#                                            them all with organbuilder's pom (createteleonome.sh --build)
#   --branch <branch>                        anywhere: that branch of every repository
#
# Each organ's pom puts its jar two folders up (outputDirectory ../../), so built in /home/pi/Teleonome/build/<repo>
# the jars land where the Teleonome runs them: /home/pi/Teleonome/*.jar, heart/Heart.jar, tomcat/webapps/ROOT.war.
# The running organs keep the old jar until they restart: pkill -f <Organ>.jar and Medula starts it again within
# 5 minutes, or sudo systemctl restart teleonome for all of them.
#
# 2026-12-21: organ names again, as on annabelle-teleonome; until then the only argument was a branch, so
# "./buildorgans.sh framework TeleonomeHypothalamus" asked for a branch called framework.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OWNER="${TELEONOME_GITHUB_OWNER:-arifainchtein}"
BUILD=/home/pi/Teleonome/build
# the dependency order (organbuilder's pom builds them in this order too)
REPOS="organbuilder deviceviews framework TeleonomeHypothalamus medula heart hippocampus cerebellum thalamus teleonomewebapp fertilizer serialtalker sertoli birthcertificatecreator"

BRANCH=""
ORGANS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --branch) [ $# -ge 2 ] || { echo "--branch needs a branch name"; exit 1; }; BRANCH="$2"; shift 2 ;;
        -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
        *) ORGANS+=("$1"); shift ;;
    esac
done

command -v git >/dev/null || { echo "git is not installed: sudo apt-get install -y git"; exit 1; }
command -v mvn >/dev/null || { echo "maven is not installed: sudo apt-get install -y maven"; exit 1; }

if [ ${#ORGANS[@]} -gt 0 ]; then
    # only the ones asked for, in dependency order; a name not in REPOS is built last, as given
    ORDERED=()
    for repo in $REPOS; do
        for o in "${ORGANS[@]}"; do [ "$o" = "$repo" ] && ORDERED+=("$repo"); done
    done
    for o in "${ORGANS[@]}"; do
        case " $REPOS " in *" $o "*) ;; *) echo "note: $o is not one of the usual organs; building it last"; ORDERED+=("$o") ;; esac
    done
    for organ in "${ORDERED[@]}"; do
        echo "=== buildorgan.sh $organ ==="
        bash "$HERE/buildorgan.sh" "$organ" "$BRANCH"
    done
    exit 0
fi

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
mvn -B -f organbuilder/pom.xml clean package -DskipTests
echo "== done =="
ls -la /home/pi/Teleonome/*.jar /home/pi/Teleonome/heart/Heart.jar /home/pi/Teleonome/tomcat/webapps/ROOT.war 2>/dev/null || true
