#!/bin/bash
# Run one scene for a specified number of frames with real autoloads active —
# for verifying a deep/late code path that validate.sh's quick 150-frame pass
# won't reach: a timed cutscene beat, a QTE loop, a chapter's ending sequence,
# anything gated behind `await wait(N)` for N > ~2 seconds of real time.
#
# validate.sh only catches _ready()/_build_world() errors. Interactive bugs —
# a signal that only fires after the player does something, a reference that
# only goes stale after a later story beat — need either this (for anything
# reachable by pure time passing) or actual manual play (for anything gated
# behind a real interact/dialogue-choice input, which this cannot simulate).
#
# Usage: deep_check.sh <scene-path> [frames] [godot-binary]
#   frames defaults to 900 (~15s at 60fps) — enough to reach e.g. the drive
#   scene's car crash. Increase for a scene with a longer setup before the
#   part you're checking.
#
# Example: deep_check.sh res://scenes/prologue/drive.tscn 1000

set -uo pipefail

SCENE="${1:?Usage: deep_check.sh <scene-path> [frames] [godot-binary]}"
FRAMES="${2:-900}"
GODOT="${3:-/usr/local/bin/godot}"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
cd "$PROJECT_ROOT"

LOG="/tmp/enara_deep_$(basename "$SCENE" .tscn).log"
WAIT_SECS=$(( FRAMES / 60 + 4 ))

echo "Running $SCENE for $FRAMES frames (~${WAIT_SECS}s wall time)..."
( "$GODOT" --headless --path . "$SCENE" --quit-after "$FRAMES" > "$LOG" 2>&1 & )
sleep "$WAIT_SECS"

if grep -qE "SCRIPT ERROR|Parse Error|Compile Error" "$LOG"; then
	echo "FAIL — errors found:"
	grep -E "SCRIPT ERROR|Parse Error|Compile Error" -A3 "$LOG"
	exit 1
fi
echo "OK — no script errors over $FRAMES frames. (Log: $LOG)"
echo "Reminder: this only proves time-gated code paths are clean. Anything"
echo "behind a player choice/interact still needs manual play or a scripted"
echo "input-injection test."
