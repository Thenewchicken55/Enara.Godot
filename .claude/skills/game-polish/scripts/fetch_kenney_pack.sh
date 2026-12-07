#!/bin/bash
# Download a Kenney.nl asset pack (CC0, no login) and list its GLTF-format
# models so you can pick which ones to copy into assets/models/.
#
# Kenney has no public search/download API like ambientCG's, so this scrapes
# the pack's own page for its zip link (a stable-enough pattern: the page's
# HTML contains a literal /media/.../<slug>.zip href).
#
# Usage: fetch_kenney_pack.sh <asset-page-slug> [extract-dir]
#   slug is the part of the URL after kenney.nl/assets/, e.g. "nature-kit",
#   "car-kit", "space-kit". Find it by browsing kenney.nl/assets yourself
#   first — there's no reliable way to search by category from a script.
#
# Example: fetch_kenney_pack.sh car-kit /tmp/carkit
# Then browse <extract-dir>/Models/GLTF\ format/ (or similar) for .glb files,
# and `cp` whichever ones you want into assets/models/<name>.glb — see
# forest_builder.gd's _load_recolored_model()/_place_model() for how a
# dropped-in model gets recolored and auto-scaled once you wire a call site
# to check for it.

set -euo pipefail

SLUG="${1:?Usage: fetch_kenney_pack.sh <asset-page-slug> [extract-dir]}"
EXTRACT_DIR="${2:-/tmp/kenney_${SLUG}}"

PAGE_URL="https://kenney.nl/assets/${SLUG}"
echo "Fetching $PAGE_URL ..."
PAGE_HTML="$(mktemp)"
curl -sL "$PAGE_URL" -o "$PAGE_HTML"

ZIP_PATH_FRAGMENT="$(grep -oE '/media/pages/assets/[^"'"'"']*\.zip' "$PAGE_HTML" | head -1)"
rm -f "$PAGE_HTML"

if [ -z "$ZIP_PATH_FRAGMENT" ]; then
	echo "Could not find a .zip link on $PAGE_URL — check the slug is correct" >&2
	echo "(browse https://kenney.nl/assets to find the right one)." >&2
	exit 1
fi

DL_URL="https://kenney.nl${ZIP_PATH_FRAGMENT}"
echo "Downloading: $DL_URL"
ZIP_PATH="$(mktemp -t kenney_XXXX.zip)"
curl -sL "$DL_URL" -o "$ZIP_PATH"

if ! file "$ZIP_PATH" | grep -q "Zip archive"; then
	echo "Download did not return a zip file." >&2
	exit 1
fi

mkdir -p "$EXTRACT_DIR"
unzip -qo "$ZIP_PATH" -d "$EXTRACT_DIR"
rm -f "$ZIP_PATH"

echo ""
echo "Extracted to: $EXTRACT_DIR"
echo ""
echo "Available GLTF/.glb models:"
find "$EXTRACT_DIR" -iname "*.glb" | sed "s|$EXTRACT_DIR/||" | sort
echo ""
echo "Copy whichever ones you want:"
echo "  cp \"$EXTRACT_DIR/Models/GLTF format/<file>.glb\" assets/models/<your-name>.glb"
echo "Remember: everything from Kenney is CC0 — log what you took in"
echo "assets/models/SOURCES.md (source file name, pack name, CC0) and wire a"
echo "ForestBuilder (or new) call site to look for it, with a sensible"
echo "recolor palette and a primitive fallback if the file is ever missing."
