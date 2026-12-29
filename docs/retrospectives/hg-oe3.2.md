# hg-oe3.2 — retrospective

- **Producer:** Storm
- **Date:** 2026-12-29
- **PR:** #34

## The hero stuck on a far wall of the larger room instead of sliding

**What happened.** With the floor grown from 12 to 36 metres, three slide tests in
`tests/unit/test_location.gd` failed: at x 17.5 a push at an angle into the wall moved the hero
next to nothing. `test_move` there reported a hit on `Floor`, normal up, depth 0.00017; at the
middle of the room it reported none.
**Why.** The capsule's underside rests exactly on the floor's top, and far from the middle the
physics reports that as a hit. `Hero._walk` slides only once, so the floor used up the slide and
the wall stopped the hero. That it is float precision is my inference, not established.
**Cost.** A probe script and a few minutes; the existing tests caught it.
**Prevent by.** An entry in `.cerebro/traps.md`: a height-locked body must not collide with the
floor under it (`FLOOR_LAYER` in `src/game/location.gd`).
**Seen before.** none found.

## The review sub-agent's probes were refused again

**What happened.** The reviewer of #34 could not run its mutation and corner probes: the Axis
content-exclusion guard failed twice with `Cannot open repo
.../.cerebro/cerebro/.cerebro/cerebro`.
**Why.** not established
**Cost.** The probes never ran; the producer wrote the checks as tests instead.
**Prevent by.** Report the doubled `.cerebro/cerebro` path to whoever maintains the Axis guard
(https://go.se.axis.com/tools-support).
**Seen before.** hg-oe3.1, hg-9ba.3, hg-gpq.1.
