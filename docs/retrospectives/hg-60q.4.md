# hg-60q.4 — retrospective

- **Producer:** Wolverine
- **Date:** 2026-12-30
- **PR:** #50

## A scripted windowed run let go of a held button partway through

**What happened.** A screenshot script held the parry and the hero dropped it between two shots.
`hero._focused` was false: the window had lost focus to the desktop, and the hero then lets go of
held input, as agreed.
**Why.** A window started from a script does not reliably keep focus.
**Cost.** Four extra windowed runs, the first of them read as a fault in the game.
**Prevent by.** An entry in `.cerebro/traps.md`: in a windowed scripted run, check for lost focus
each frame and press held input again.
**Seen before.** `docs/retrospectives/hg-60q.1.md`, another fault of windowed scripted runs.

## The content-exclusion guard refused or failed on ordinary commands

**What happened.** Two reads failed with "Axis guard could not safely evaluate this call: No such
file or directory" after a relative `cd` from a directory where it did not exist. A command that
built paths from shell variables was refused whole, so its commit did not happen either. The
reviewer saw it fail to open a repository, and once report that it could not verify an output.
**Why.** not established
**Cost.** A few repeated calls.
**Prevent by.** An entry in `.cerebro/traps.md`: give the shell literal absolute paths, with no
variables, and check what a refused command had already been meant to do.
**Seen before.** none found.
