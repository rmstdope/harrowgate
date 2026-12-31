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

status=0
"$GODOT" --headless -s tools/studio/write_lists.gd >"$log" 2>&1 || status=$?
cat "$log"
if [ "$status" -ne 0 ]; then
	exit "$status"
fi
# Godot exits 0 when a script cannot be loaded or stops on an error, so the script must also have
# said that it wrote the list.
if ! grep -q "^Wrote [0-9]* meshes to " "$log"; then
	echo "The mesh list was not written." >&2
	exit 1
fi
