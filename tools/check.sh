#!/bin/sh
# Runs every check that CI runs: formatting, linting, the asset lock, the decision numbers and the unit tests.
# Usage: sh tools/check.sh
# Set GODOT to the Godot binary if it is not on the PATH as "godot".
set -eu

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
GDTOOLKIT="gdtoolkit==4.8.0"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

echo "== Format"
uvx --from "$GDTOOLKIT" gdformat --check src tests prototypes tools/studio tools/verify

echo "== Lint"
uvx --from "$GDTOOLKIT" gdlint src tests prototypes tools/studio tools/verify

# The tool the verifier plays the game with.
echo "== Verification tool"
python3 -m unittest discover -s tools/verify

# Every file under assets/ must have a provenance record [D24].
echo "== Asset lock"
# Run with the libraries the asset tools use, so that the tests of those tools are not skipped.
uv run -q --with numpy --with scipy --with pillow --with pygltflib==1.16.5 --with trimesh==5.2.6 --with scikit-image==0.26.0 python -m unittest discover -s tools/assets
python3 tools/assets/lock.py check

# Two branches must not give two decisions the same number.
echo "== Decision numbers"
python3 -m unittest discover -s tools/decisions
python3 tools/decisions/number.py check

# Content Studio's refresh command must not report a success it did not have.
echo "== Studio refresh"
python3 -m unittest discover -s tools/studio

# The import builds the class cache the tests need. Its output is long, so it is shown only when
# the import fails.
echo "== Import"
if ! "$GODOT" --headless --import >"$log" 2>&1; then
	cat "$log"
	echo "The Godot import failed." >&2
	exit 1
fi

# GUT exits 0 without running anything when its classes are not imported, so a zero exit status
# is not enough: the run must also report that tests passed.
echo "== Unit tests"
status=0
"$GODOT" --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit >"$log" 2>&1 ||
	status=$?
cat "$log"
# GUT leaves out a test file it cannot load, or a directory that is not there, and still passes.
if ! unloaded="$(sh tools/unloaded_tests.sh "$log")"; then
	echo "These scripts or test directories could not be loaded or did not run:" >&2
	echo "$unloaded" >&2
	exit 1
fi
if [ "$status" -ne 0 ]; then
	exit "$status"
fi
if ! grep -q "All tests passed" "$log"; then
	echo "The unit tests did not run: GUT reported no passing run." >&2
	exit 1
fi

# The refresh command itself, run for real. It comes after the unit tests, which fail on a stale
# committed list that this would otherwise rewrite first.
echo "== Studio lists"
sh tools/studio/refresh.sh
