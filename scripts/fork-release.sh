#!/bin/sh
# Fork: build the release zips for TAG (e.g. v2.50.1-github.3).
# Bakes TAG into the service worker and writes it to fork-release.txt, which the
# Windows updater compares and fork-self-reload.js checks after files are replaced.
# The chrome-web-store zip is for the private store item "Gigamonkey" (tools/chrome-web-store).
set -e
TAG="${1:?usage: scripts/fork-release.sh vX.Y.Z-github.N}"
VER="${TAG#v}"
VER="${VER%-github.*}"
N="${TAG##*-github.}"
OUT="${2:-release}"
cd "$(dirname "$0")/.."
mkdir -p "$OUT"
BASE="$OUT/violentmonkey-github-$VER-$N"
zipdir() { python3 -c 'import shutil, sys; shutil.make_archive(sys.argv[1], "zip", sys.argv[2])' "$1" "$2"; }
FORK_RELEASE="$TAG" pnpm build:mv3
echo "$TAG" > dist-mv3/fork-release.txt
# Android (Vivaldi loads the unzipped folder from Documents): keeps the icons out of gallery apps
: > dist-mv3/.nomedia
zipdir "$BASE-chrome-edge" dist-mv3
# Same code with the store item's name, version and icons. The store updates it: no updater files.
rm dist-mv3/fork-release.txt dist-mv3/.nomedia
FORK_RELEASE="$TAG" FORK_CWS=1 MV3=1 NODE_ENV=production pnpm exec gulp manifest icons
# Its pages use the store name too, e.g. where they say which extension to look for in chrome://extensions
python3 -c 'import pathlib, sys
for f in pathlib.Path(sys.argv[1]).glob("*/messages.json"):
    f.write_text(f.read_text("utf-8").replace("Violentmonkey", "Gigamonkey"), "utf-8")' dist-mv3/_locales
zipdir "$BASE-chrome-web-store" dist-mv3
FORK_RELEASE="$TAG" pnpm build
echo "$TAG" > dist/fork-release.txt
zipdir "$BASE-firefox" dist
ls -l "$OUT"
