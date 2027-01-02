# hg-rve — retrospective

- **Producer:** Wolverine
- **Date:** 2027-01-02
- **PR:** #100

## Waiting in seconds did not give a figure's blend its time

**What happened.** Tests waited `wait_seconds(0.2)` after pressing parry and read the person's
bones. The 0.08 s blend was only 0.2 to 0.45 of the way, so correct code failed.
**Why.** The blend runs in `_process`; `wait_seconds` counts physics time, which in a headless run
goes ahead of process time after a slow frame (loading a person).
**Cost.** Three extra test runs and a debugging script.
**Prevent by.** An entry in `.cerebro/traps.md`: in a test, wait for a figure's blend by its own
value (`guard_share`), or call `_process` with the time wanted; do not wait in seconds.
**Seen before.** none found.

## The tests posed another figure than the game shows

**What happened.** The guard tests pose `placeholder_person` (a trial rig). The game's hero is
`placeholder_mage`, whose hands came 0.30 m apart, not 0.51 m, leaving the weapon far off centre.
The review found it.
**Why.** `tests/unit/support/person_choice` maps only the trial rig, and rendered pictures were
judged by eye for reading as a guard, not for symmetry.
**Cost.** One round of review findings.
**Prevent by.** An entry in `.cerebro/traps.md`: a pose fitted to a skeleton is also tested on
`Location.HERO_MESH`.
**Seen before.** none found.

## Two experiences agreed side by side say opposite things about a failed parry

**What happened.** hg-rve agreed that on a failed parry "the stance stays up and does not move".
hg-7l6.3 agreed "the hero jolts, and the weapon stays up". Their mockups were committed a minute
apart. hg-7l6.3 merged first (#101), and `test_a_failed_parry_leaves_the_stance_still` failed when
the review merged it into this branch.

**Why.** Both change what the hero does while parrying. Why neither design session saw the other is
not established.

**Cost.** The bead went back to the UX stage after its build, two reviews and a return from
shipping.

**Prevent by.** A step in `agree-experience`: before recording the acceptance, read the acceptance
of every bead that is agreed and not yet merged, and of those merged that day, for the same figure
or input.

**Seen before.** Not in `docs/retrospectives/`.

## A windowed render script lets go of held buttons when the window loses focus

**What happened.** A script that held the parry and saved pictures from a real window showed the
hero without the guard in some of them, a different row on each run.
**Why.** The window lost focus while the script ran, and `Hero` then releases the parry action, as
it should for a player.
**Cost.** Two extra runs, and a check that the dropped guard was not a fault in the change.
**Prevent by.** An entry in `.cerebro/traps.md`: a script that renders from a window presses its
buttons again before each picture, and prints whether the state it asked for is up.
**Seen before.** none found.
