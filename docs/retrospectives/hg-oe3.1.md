# hg-oe3.1 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-29
- **PR:** #29

## A held key's repeat pressed an action that had just been released

**What happened.** The hero releases the walk actions when the window loses focus
(`Input.action_release`). A later key event with `echo = true` pressed the action again, and the
hero walked. The first focus-loss test passed because it sent no repeat; the reviewer asked, and
the extended test failed.
**Why.** Godot 4.7.2 updates action state from echo events too. Seen with synthetic events only.
**Cost.** One review round and a fix.
**Prevent by.** An entry in `.cerebro/traps.md`: releasing an action does not hold against a key
repeat; ignore repeats until a fresh press (`WalkInput.hear`), and test with an echo event.
**Seen before.** none found.

## move_and_slide keeps full speed while sliding along a wall

**What happened.** In `MOTION_MODE_FLOATING` with `wall_min_slide_angle` 0, the hero slid along a
45 degree wall at 6 m/s, where the plan expected the projected 4.24.
**Why.** The engine gives the slid motion the length of what was left of the move.
**Cost.** A few minutes; a test caught it.
**Prevent by.** An entry in `.cerebro/traps.md`: for a slide slower than walking, use
`move_and_collide` and slide the remainder (`src/game/hero.gd`, `_walk`).
**Seen before.** none found.

## The review sub-agent's scratch copy was refused

**What happened.** The first reviewer of #29 could not run its probe: the Axis content-exclusion
guard failed on a `git archive` copy of the head, with `Cannot open repo
.../.cerebro/cerebro/.cerebro/cerebro`.
**Why.** not established
**Cost.** That probe never ran; the follow-up review's probes did.
**Prevent by.** Report the doubled `.cerebro/cerebro` path to whoever maintains the Axis guard
(https://go.se.axis.com/tools-support).
**Seen before.** hg-9ba.3, hg-gpq.1.
