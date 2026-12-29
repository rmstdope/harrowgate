# hg-gpq.1 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-29
- **PR:** #4

## The gate passes when a test script fails to parse

**What happened.** During the red step, the new `tests/unit/test_skill_check.gd` referred to a
class that did not exist yet. GUT skipped the whole file, counted one warning and printed "All
tests passed". Checked afterwards with a throwaway test file calling `NoSuchClass.roll()`:
`sh tools/check.sh` printed `Parse Error` and still exited 0, with `Scripts 2` for three files.

**Why.** `tools/check.sh` requires a zero exit status from GUT and the text "All tests passed".
GUT gives both when it ignores a script it cannot load.

**Cost.** None on this bead. A broken or misnamed reference in any test file would leave its tests
unrun while the local gate and CI stay green.

**Prevent by.** In `tools/check.sh`, fail the unit test step when the log holds `SCRIPT ERROR` or
when GUT's `Scripts` count is lower than the number of `test_*.gd` files under `tests/unit`.

**Seen before.** none found

## The review sub-agent could not run the gate

**What happened.** The reviewer of #4 tried twice to run `tools/check.sh` in a scratch copy. The
Axis PreToolUse guard blocked it with an internal error, "Cannot open repo
.../.cerebro/cerebro/.cerebro/cerebro", so it relied on the CI run at the same head.

**Why.** not established

**Cost.** The review ran no suite locally. CI covered it.

**Prevent by.** Report the doubled `.cerebro/cerebro` path to whoever maintains the Axis guard,
with its log.

**Seen before.** none found
