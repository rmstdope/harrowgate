# hg-bqt — retrospective

- **Producer:** Cyclops
- **Date:** 2027-01-02
- **PR:** #99

## The branch conflicted and a test no longer held: the dodge changed while the bead was built

**What happened.** The agreed drawings of hg-bqt showed copies of a hero that hops: upright, and
lifted off the floor. While the bead was being built, hg-7l6.2 merged and replaced a person's hop
with a duck and slide on the floor. `git rebase origin/main` conflicted in two files, a test that
asserted a lifted copy had to be rewritten, and the merged `tests/unit/test_hero_person.gd` went
over gdlint's limit of 20 tests.

**Why.** The two beads change the same third of a second of the game and had no dependency between
them. hg-7l6.2 names hg-bqt as the place where the copies' look is decided.

**Cost.** A rebase with two conflicts, one test rewritten, one test file split, and the gate and the
filming run again.

**Prevent by.** A step in the `agree-experience` skill: when an acceptance names another bead as
drawing the same movement, add a dependency between the two, so the second is drawn and built on the
first.

**Seen before.** none found
