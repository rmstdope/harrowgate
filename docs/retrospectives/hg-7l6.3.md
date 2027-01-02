# hg-7l6.3 — retrospective

- **Producer:** Storm
- **Date:** 2027-01-02
- **PR:** #101

## Two parts of one family were built at once on the same code, with no edge between them

**What happened.** hg-7l6.1 was in review while this bead started, and it added the posing code
(`body_pose.gd`, `posed_body.gd`, `PersonFigure.pose`) that this bead needed too. Nothing on the
board said so; it was found by looking at the sibling's worktree.
**Why.** The parts of hg-7l6 have no `blocks` edge between them, though they pose the same person.
**Cost.** About ten minutes waiting for #98 to merge, and one rebase conflict.
**Prevent by.** When a family is split, a `bd dep add` between parts that change the same file, or
a line in `agree-epic`'s breakdown step asking for one.
**Seen before.** `docs/retrospectives/hg-dyf.4.md` mentions work by a sibling; not checked further.
