#!/bin/sh
# Starts the game. It imports first, so that classes added by a pull are known to Godot.
# Usage: sh tools/play.sh [arguments for the game, such as --seed=7]
# Set GODOT to the Godot binary if it is not on the PATH as "godot".
set -eu

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

if ! "$GODOT" --headless --import >"$log" 2>&1; then
	cat "$log"
	echo "The Godot import failed." >&2
	exit 1
fi

"$GODOT" --path . -- "$@"
