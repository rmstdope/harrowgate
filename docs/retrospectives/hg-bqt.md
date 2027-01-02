# hg-bqt: the dodge changed under the bead while it was being built

## What happened

The agreed experience and drawings of hg-bqt showed copies of a hero that hops: upright, and lifted
off the floor. While the bead was being built, hg-7l6.2 merged and replaced a person's hop with a
duck and slide on the floor. The pull request then conflicted, one of its tests asserted a lifted
copy, and the merged test file went over the linter's limit of 20 tests.

## Why

The two beads change the same half second of the game and had no dependency between them. hg-7l6.2
names hg-bqt as the place where the copies' look is decided; hg-bqt says "the hop itself does not
change".

## Cost

A rebase with two conflicts, one test rewritten, one test file split, and the gate and the filming
run again.

## Prevent by

At UX time, adding a dependency between two beads that draw the same movement, so that the second is
drawn and built on top of the first (`agree-experience`, when an acceptance names another bead).

## Seen before

Not established.
