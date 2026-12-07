#!/bin/bash
# Fetch a CC0 tiling texture from ambientCG.com and install it into
# assets/textures/<output-name>.png, using ProcMat's drop-in convention
# (src/world/procedural_materials.gd). Also appends a sourced entry to
# assets/textures/SOURCES.md.
#
# Usage: fetch_texture.sh <search query> <output-name> [resolution]
#        fetch_texture.sh --id=<AssetID> <output-name> [resolution]
#   resolution: 1K (default), 2K, or 4K — keep 1K unless you have a specific
#   reason not to; this is a stylized low-poly night game, not a texture demo.
#
# The search picks whatever ambientCG ranks as the single top/most-popular
# match for your query — always sanity-check what you got (this has already
# once returned a muddy leaf-litter GROUND texture for a "leaves" query aimed
# at tree canopy foliage). Check the match with:
#   curl -s "https://ambientcg.com/api/v2/full_json?type=Material&limit=1&q=<AssetID>" \
#     | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['foundAssets'][0]['tags'])"
# If the tags don't match what you actually need, either refine the query or,
# once you've found the right asset by browsing ambientcg.com yourself,
# fetch it directly by ID with --id=<AssetID> instead of guessing queries.
#
# Examples:
#   fetch_texture.sh "moss" moss 1K
#   fetch_texture.sh --id=Leaf001 foliage 1K

set -euo pipefail

QUERY="${1:?Usage: fetch_texture.sh <search query>|--id=<AssetID> <output-name> [resolution]}"
OUT_NAME="${2:?Usage: fetch_texture.sh <search query>|--id=<AssetID> <output-name> [resolution]}"
RES="${3:-1K}"

DIRECT_ID=""
if [[ "$QUERY" == --id=* ]]; then
	DIRECT_ID="${QUERY#--id=}"
fi

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
TEX_DIR="$PROJECT_ROOT/assets/textures"
SOURCES_MD="$TEX_DIR/SOURCES.md"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$TEX_DIR"

if [ -n "$DIRECT_ID" ]; then
	ASSET_ID="$DIRECT_ID"
	echo "Using explicit asset ID: $ASSET_ID"
else
	echo "Searching ambientCG for: $QUERY"
	SEARCH_JSON="$TMP_DIR/search.json"
	curl -sL "https://ambientcg.com/api/v2/full_json?type=Material&limit=8&sort=Popular&q=$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))" "$QUERY")" \
		-o "$SEARCH_JSON"

	set +e
	ASSET_ID="$(python3 - "$SEARCH_JSON" <<'PYEOF'
import json, sys
with open(sys.argv[1]) as f:
	data = json.load(f)
assets = data.get("foundAssets", [])
if not assets:
	sys.exit(1)
print(assets[0]["assetId"])
PYEOF
	)"
	PY_STATUS=$?
	set -e

	if [ "$PY_STATUS" -ne 0 ] || [ -z "$ASSET_ID" ]; then
		echo "No ambientCG match found for '$QUERY'. Try fewer/simpler words (e.g. \"moss\" not \"forest moss ground cover\")." >&2
		exit 1
	fi
fi

if [ -z "$DIRECT_ID" ]; then
	echo "Best match: $ASSET_ID"
fi
ZIP_PATH="$TMP_DIR/$ASSET_ID.zip"
DL_URL="https://ambientcg.com/get?file=${ASSET_ID}_${RES}-PNG.zip"
echo "Downloading: $DL_URL"
curl -sL "$DL_URL" -o "$ZIP_PATH"

if ! file "$ZIP_PATH" | grep -q "Zip archive"; then
	echo "Download did not return a zip file (asset may not have a PNG set at $RES). Contents:" >&2
	head -c 300 "$ZIP_PATH" >&2
	exit 1
fi

EXTRACT_DIR="$TMP_DIR/extracted"
mkdir -p "$EXTRACT_DIR"
unzip -q "$ZIP_PATH" -d "$EXTRACT_DIR"

COLOR_MAP="$(find "$EXTRACT_DIR" -iname "*_Color.png" -o -iname "*_Color.jpg" | head -1)"
if [ -z "$COLOR_MAP" ]; then
	echo "No Color map found in the downloaded set." >&2
	exit 1
fi

DEST="$TEX_DIR/$OUT_NAME.png"
cp "$COLOR_MAP" "$DEST"
echo "Installed: $DEST"

{
	echo ""
	echo "- \`$OUT_NAME.png\` — ambientCG asset **$ASSET_ID** (https://ambientcg.com/view?id=$ASSET_ID), CC0 1.0 (Public Domain). Fetched via fetch_texture.sh with query \"$QUERY\"."
} >> "$SOURCES_MD"
echo "Recorded source in $SOURCES_MD"

echo "Done. Re-run Godot import (see validate.sh) before the texture is usable in-engine."
