# hg-oe3.3 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-30
- **PR:** #39

## A synthetic mouse event lands somewhere else in a headless test

**What happened.** Tests moved the mouse to a camera-projected point, and
`get_viewport().get_mouse_position()` answered (10800, 5400) for (600, 300): the hero never turned.
**Why.** The headless window is 64 by 64 while the picture is 1152 wide, and
`Input.parse_input_event` takes window pixels.
**Cost.** A probe test and one round of red tests that looked like a fault in the hero.
**Prevent by.** An entry in `.cerebro/traps.md`: give synthetic mouse events
`root.get_final_transform() * point` (`tests/unit/support/play.gd`, `mouse`).
**Seen before.** none found.

## A button left pressed by one test failed a prototype's test

**What happened.** A new helper pressed the gamepad's A button and `let_go` did not release it.
`prototypes/combat_arena/tests/test_held_parry.gd` then failed: A is its dodge.
**Why.** `Input`'s state is global and lives through the whole GUT run, prototypes included.
**Cost.** Four extra full runs of the suite.
**Prevent by.** A line in `.cerebro/traps.md`: whatever a helper in `tests/unit/support/play.gd`
can press, `let_go` releases.
**Seen before.** none found.
