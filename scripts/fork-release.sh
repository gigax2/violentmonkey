#!/bin/sh
# Fork: build the release zips for TAG (e.g. v2.50.1-github.3).
# Bakes TAG into the service worker and writes it to fork-release.txt, which the
# Windows updater compares and fork-self-reload.js checks after files are replaced.
set -e
TAG="${1:?usage: scripts/fork-release.sh vX.Y.Z-github.N}"
VER="${TAG#v}"
VER="${VER%-github.*}"
N="${TAG##*-github.}"
OUT="${2:-release}"
cd "$(dirname "$0")/.."
mkdir -p "$OUT"
FORK_RELEASE="$TAG" pnpm build:mv3
echo "$TAG" > dist-mv3/fork-release.txt
# Android (Vivaldi loads the unzipped folder from Documents): keeps the icons out of gallery apps
: > dist-mv3/.nomedia
FORK_RELEASE="$TAG" pnpm build
echo "$TAG" > dist/fork-release.txt
python3 -c "
import shutil, sys
shutil.make_archive(sys.argv[1] + '-chrome-edge', 'zip', 'dist-mv3')
shutil.make_archive(sys.argv[1] + '-firefox', 'zip', 'dist')
" "$OUT/violentmonkey-github-$VER-$N"
ls -l "$OUT"
