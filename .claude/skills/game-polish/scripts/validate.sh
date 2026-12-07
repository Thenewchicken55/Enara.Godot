#!/bin/bash
# Headless validation for Enara. Run this after ANY .gd/.tscn/asset change,
# before calling a change "done". Godot has no separate "type check" step —
# static errors only surface when a script is actually loaded/compiled, and
# scenes not reachable from the main menu (most chapters) are NOT loaded by
# a plain `--quit` boot. This script loads every chapter scene directly so
# nothing behind an `await` or a story branch goes unchecked.
#
# Usage: validate.sh [path-to-godot-binary]
# Exit code is non-zero if any real error was found.

set -uo pipefail

GODOT="${1:-/usr/local/bin/godot}"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
cd "$PROJECT_ROOT"

if [ ! -x "$GODOT" ] && ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot binary not found at '$GODOT'. Pass the correct path as the first argument." >&2
	exit 1
fi

FAIL=0

echo "== Step 1/3: importing any new/changed assets =="
"$GODOT" --headless --path . --import > /tmp/enara_validate_import.log 2>&1
if grep -qi "error" /tmp/enara_validate_import.log; then
	echo "Import step reported errors:"
	grep -i "error" /tmp/enara_validate_import.log
	FAIL=1
fi

echo "== Step 2/3: boot + autoload sanity check =="
( "$GODOT" --headless --path . --quit-after 3 > /tmp/enara_validate_boot.log 2>&1 & )
sleep 8
# Real errors from a genuine run always include "SCRIPT ERROR", "Parse Error",
# "Compile Error", or a shader failure; the "N ObjectDB instances leaked"/
# "resources still in use" lines on forced --quit-after termination are
# expected noise, not bugs.
#
# SHADER ERROR matters: Godot reports a shader that fails to compile as
# "SHADER ERROR: ..." + "Shader compilation failed.", NOT as any of the
# script-error forms. A broken shader produces no script error at all, so
# omitting it made this harness report PASS while every scene silently
# rendered without its post-process (this is exactly how the 9-scalar mat3
# bug in screen_effects.gd survived multiple "validated" passes).
ERROR_PATTERN="SCRIPT ERROR|Parse Error|Compile Error|SHADER ERROR|Shader compilation failed"
if grep -qE "$ERROR_PATTERN" /tmp/enara_validate_boot.log; then
	echo "Boot check found real errors:"
	cat /tmp/enara_validate_boot.log
	FAIL=1
else
	echo "Boot check clean."
fi

echo "== Step 3/3: every chapter scene, loaded directly with autoloads active =="
# NOTE: godot --script mode does NOT initialize autoloads, so a scene whose
# _ready() touches an autoload on frame 1 (nearly all of them) will always
# throw a false-positive "Identifier not found" under --script. That's a
# harness quirk, not a real bug — this loop instead launches each scene as
# the actual main scene (godot ... res://scene.tscn), which DOES init
# autoloads, matching how the game is really played.
SCENES=(
	res://scenes/boot/boot.tscn
	res://scenes/prologue/drive.tscn
	res://scenes/prologue/aftermath.tscn
	res://scenes/chapter1/forest_limp.tscn
	res://scenes/fork/the_fork.tscn
	res://scenes/path1/path1_old_man.tscn
	res://scenes/path1/lost_ending.tscn
	res://scenes/path2/path2_babel.tscn
	res://scenes/path3/path3_monastery.tscn
	res://scenes/ending/ending.tscn
	res://scenes/credits/credits.tscn
)

for SCENE in "${SCENES[@]}"; do
	LOG="/tmp/enara_validate_$(basename "$SCENE" .tscn).log"
	( "$GODOT" --headless --path . "$SCENE" --quit-after 150 > "$LOG" 2>&1 & )
	sleep 6
	if grep -qE "$ERROR_PATTERN" "$LOG"; then
		echo "  FAIL: $SCENE"
		grep -E "$ERROR_PATTERN" "$LOG" | head -5
		FAIL=1
	else
		echo "  ok:   $SCENE"
	fi
done

echo ""
if [ "$FAIL" -eq 0 ]; then
	echo "VALIDATION PASSED — no script errors across boot or any chapter."
else
	echo "VALIDATION FAILED — see errors above. Fix before considering the change done."
fi
exit "$FAIL"
