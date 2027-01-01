# hg-6rp.3 — retrospective

- **Producer:** Cyclops
- **Date:** 2027-01-01
- **PR:** #80

## The tests were green while the shoes were under the floor and an enemy could jam

**What happened.** 619 tests passed, and the navigator accepted the look in the running game. The
review then found the chosen person's soles 2 to 10 cm under the floor while walking, and the
monster stuck for good between the barrel and the person.
**Why.** The height test measured the rest pose, not the poses played. The enemy test used the
narrow enemy and a person held still. `Route.toward` gave up when the kept spaces of two blocks
overlapped, which no fixed blocks of the room do.
**Cost.** One more round of fixes and a follow-up review.
**Prevent by.** For an animated figure, measure the skinned vertices of the planted foot and of
the other one in the poses played, on the figure as shown: the lowest vertex alone passed while the
planted foot hovered 8 cm up, which a follow-up review caught
(`tests/unit/test_person_figure.gd` now does). For a new obstacle, test with the widest enemy.
**Seen before.** none found.

## A wait for Content Studio's poses never ended

**What happened.** A script made a mesh take and its poses, then waited for the take's entry under
`poses` in `GET /api/meshes/<id>`. The poses were made, and the entry never came.
**Why.** The studio reports poses only for the chosen take and the one in the game.
**Cost.** About ten minutes.
**Prevent by.** Wait for `sheet_poses.png` in the take's folder, or say this in
`docs/asset-pipeline.md` where agents driving the studio are mentioned.
**Seen before.** none found.

## The Axis content-exclusion guard failed on ordinary commands

**What happened.** It refused a `sed` edit of a scratchpad script twice with "Pattern syntax error
… invalid range pattern", and refused the reviewer a copy of the project twice with "Cannot open
repo …/.cerebro/cerebro/.cerebro/cerebro".
**Why.** Not established.
**Cost.** A diagnostic was done another way; the review left one point unchecked, which the
producer had checked itself.
**Prevent by.** Report to Tools Support with the guard's decisions log.
**Seen before.** Other retrospectives name the Axis guard (`hg-gpq.1.md`, `hg-iw5.md`,
`hg-oe3.1.md`); whether any is the same failure was not checked.
