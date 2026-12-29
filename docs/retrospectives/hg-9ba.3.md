# hg-9ba.3 — retrospective

- **Producer:** Storm
- **Date:** 2026-12-29
- **PR:** #18

## A new test file made a test in another script fail

**What happened.** After adding `tests/unit/test_arena_combatants.gd`,
`test_arena_starts_with_a_hero_and_a_pack` in the next script found the hero 1.25 m from the
start. It passed when the arena tests ran alone, and when the new file was left out. Waiting two
physics frames in the new file's `after_each` fixed it.
**Why.** Most likely the earlier arenas' bodies were still in the physics space, because those
tests never let physics run; the next arena's hero was then pushed out of them. Not verified
beyond the fix working.
**Cost.** Two extra full test runs.
**Prevent by.** In the arena tests, a shared `after_each` that waits two physics frames, or a note
in `docs/prototypes/combat-arena.md` under `tests/` saying a test that builds the arena must do so.
**Seen before.** none found.

## The review sub-agent could not run the gate

**What happened.** The reviewer of #18 tried `tools/check.sh` on an exported copy of the head. The
Axis content-exclusion guard's hook failed on the call and on one retry:
`Cannot open repo .../.cerebro/worktrees/hg-9ba.3/.cerebro/cerebro/.cerebro/cerebro: No such file or directory`.
It points to https://go.se.axis.com/tools-support.
**Why.** not established
**Cost.** The review ran no suite locally; CI covered it.
**Prevent by.** Report the doubled `.cerebro/cerebro` path to whoever maintains the Axis guard.
**Seen before.** hg-gpq.1.
