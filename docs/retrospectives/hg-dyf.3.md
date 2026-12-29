# hg-dyf.3 — the gate passes when a test file does not parse

- **Producer:** Cyclops
- **Date:** 2026-12-29
- **PR:** #24

## `sh tools/check.sh` exited 0 with a whole test file skipped

**What happened.** The new tests in `tests/unit/test_casting.gd` called `Casting.roll` with an
argument it did not yet take. The run meant to be RED exited 0 and reported 153 of 153 passing:
the log held `Parse Error` and `Ignoring script res://tests/unit/test_casting.gd`, and every test
in that file was left out.

**Why.** GUT warns about a script it cannot load and carries on. `tools/check.sh` trusts its exit
status and does not look for the warning.

**Cost.** One extra run here. The larger risk is a green gate and green CI on a change that breaks
a test file, with its tests silently gone.

**Prevent by.** In `tools/check.sh`, fail when the GUT log holds `Ignoring script` or
`SCRIPT ERROR: Parse Error`.

**Seen before.** none found.
