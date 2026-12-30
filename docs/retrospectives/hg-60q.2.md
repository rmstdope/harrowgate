# hg-60q.2 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-30
- **PR:** #44

## A movement test passed alone and failed in its file, after `wait_seconds`

**What happened.** `test_given_up_it_walks_home...` in `tests/unit/test_humanoid_enemy.gd` let an
enemy walk with `await wait_seconds(0.5)`. Run alone it walked about two metres; run after the
other tests of its file it had barely left its place (z -3.94 from -4.0), and the assertions
after it failed. With `await wait_physics_frames(30)` it passed in both.
**Why.** not established
**Cost.** Four extra runs of the file with prints.
**Prevent by.** An entry in `.cerebro/traps.md`: in a test, wait for movement in physics frames
(`wait_physics_frames`), not in seconds.
**Seen before.** none found.

## Shipping returned the pull request: two branches took decision number D83

**What happened.** `ship` returned PR #44 because it conflicted with main. This branch added D83
(a critical stops a warned blow) and round 13 to `docs/decisions.md`; the asset trial, merged
while #44 waited, had taken both. This one is now D84 in round 14.
**Why.** A decision's number is picked from the branch's own copy of `docs/decisions.md`.
**Cost.** A second producer session: a merge, a renumbering and another full gate.
**Prevent by.** A step in `skills/produce-bead`: before writing a decision entry, take the next
number that is free on `origin/main` and in every open pull request.
**Seen before.** `docs/retrospectives/hg-dyf.4.md` (D76), with the same prevention proposed; D81
in `docs/decisions.md` records an earlier one (D75).
