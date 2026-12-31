#!/bin/sh
# Content Studio's refresh command: writes the studio's lists from the game's data [D59].
# Usage: sh tools/studio/refresh.sh
# Set GODOT to the Godot binary if it is not on the PATH as "godot".
set -eu

cd "$(dirname "$0")/../.."

GODOT="${GODOT:-godot}"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

# The script finds the game's classes only once they are imported, as in a fresh clone they are not.
if ! "$GODOT" --headless --import >"$log" 2>&1; then
	cat "$log"
	echo "The Godot import failed." >&2
	exit 1
fi

"$GODOT" --headless -s tools/studio/write_lists.gd
