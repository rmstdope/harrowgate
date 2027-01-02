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
value (`guard_share()`), or call `_process` with the time wanted; do not wait in seconds.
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
