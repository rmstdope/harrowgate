#!/bin/sh
# Starts the game. It imports first, so that classes added by a pull are known to Godot. A
# humanoid chosen in Content Studio first gets the shared bone map written into its import.
# Usage: sh tools/play.sh [arguments for the game]
# Set GODOT to the Godot binary if it is not on the PATH as "godot".
set -eu

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

python3 tools/studio/humanoid_import.py

if ! "$GODOT" --headless --import >"$log" 2>&1; then
	cat "$log"
	echo "The Godot import failed." >&2
	exit 1
fi

"$GODOT" --path . -- "$@"
