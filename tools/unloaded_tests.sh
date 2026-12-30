#!/bin/sh
# Names the scripts that a GUT run could not load or left out, from the run's log. GUT exits 0 and
# reports that all tests passed in that case, so its own status cannot be trusted.
# Usage: sh tools/unloaded_tests.sh LOG
# Prints one path on each line and exits 1 if there are any.
# tests/unit/test_unloaded_tests.gd checks these patterns against a real run.
set -eu

# LC_ALL=C: the log can hold bytes that are not valid text, and they must not stop the search.
named="$(LC_ALL=C sed -n \
	-e 's/^ERROR: Failed to load script "\([^"]*\)".*/\1/p' \
	-e 's/.*Ignoring script \(.*\) because it does not extend GutTest.*/\1/p' \
	-e 's/^  !!!  *\(.*\) could not be loaded.*/\1/p' \
	"$1" | sort -u)"

if [ -n "$named" ]; then
	printf '%s\n' "$named"
	exit 1
fi
