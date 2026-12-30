# hg-as8 — retrospective

- **Producer:** Storm
- **Date:** 2026-12-30
- **PR:** #59

## Tests that sample a pose each `wait_physics_frames(1)` miss every other tick

**What happened.** New tests looped `await wait_physics_frames(1)` to record how far the weapon
swept. Four failed against correct code, reading -38 or -54 degrees where the sweep reaches -60.
**Why.** GUT's `wait_physics_frames(n)` returns after n + 1 physics frames (`addons/gut/awaiter.gd`,
`_on_tree_physics_frame`), so the loop saw every second tick.
**Cost.** One full check run (about four minutes) and a rewrite of the sampling.
**Prevent by.** An entry in `.cerebro/traps.md`: to see every tick in a test, await
`get_tree().physics_frame`; `wait_physics_frames(1)` spans two.
**Seen before.** none found.

## `test_hero_parry.gd` fails when it is run alone

**What happened.** The reviewer ran the file by itself: 3 tests failed, on this branch and on
`origin/main` (97de7d5). The whole of `sh tools/check.sh` passes.
**Why.** not established. It depends on which test files run before it.
**Cost.** None yet; a change of file order could turn the gate red.
**Prevent by.** A bead to make `tests/unit/test_hero_parry.gd` set up everything it relies on.
**Seen before.** none found.
