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
