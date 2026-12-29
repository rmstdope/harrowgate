#!/bin/sh
# Runs every check that CI runs: formatting, linting and the unit tests.
# Usage: sh tools/check.sh
# Set GODOT to the Godot binary if it is not on the PATH as "godot".
set -eu

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
GDTOOLKIT="gdtoolkit==4.8.0"

echo "== Format"
uvx --from "$GDTOOLKIT" gdformat --check src tests

echo "== Lint"
uvx --from "$GDTOOLKIT" gdlint src tests

echo "== Import"
"$GODOT" --headless --import >/dev/null 2>&1 || true

echo "== Unit tests"
"$GODOT" --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit
