#!/bin/sh
# Build the zip to upload to CurseForge (or hand to a friend):
#   dist/StrangerBuff-<version>.zip, holding one top-level StrangerBuff/ folder.
# The version comes from StrangerBuff.toc. Only the addon's own files go in.
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
VERSION="$(sed -n 's/^## Version: *//p' "$SRC/StrangerBuff.toc" | tr -d '\r')"
[ -n "$VERSION" ] || { echo "No version found in StrangerBuff.toc" >&2; exit 1; }

OUT="$SRC/dist/StrangerBuff-$VERSION.zip"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/StrangerBuff" "$SRC/dist"
rsync -a --exclude '.*' \
  --exclude 'install.sh' --exclude 'package.sh' --exclude 'art' --exclude 'dist' \
  "$SRC/" "$TMP/StrangerBuff/"

rm -f "$OUT"
(cd "$TMP" && zip -r -X -q "$OUT" StrangerBuff)
echo "Built $OUT"
