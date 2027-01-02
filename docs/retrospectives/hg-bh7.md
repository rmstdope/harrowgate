# hg-bh7 — retrospective

- **Producer:** Storm
- **Date:** 2027-01-02
- **PR:** #106

## Two pull requests that did not conflict in text left `main` red

**What happened.** #100 took the argument off `HeroWeapon.block()`. #86, merged 90 seconds later,
added a test that passed one. Neither conflicted in text, and `main` failed its checks afterwards.
The CI runs for both merge commits were cancelled, so the first red one was a later commit.
**Why.** #86 had no bead, and its test was never run together with #100's change before the merge.
**Cost.** A P0 bead, and no pull request could merge meanwhile.
**Prevent by.** Require a branch to be up to date before it merges, in the branch protection of
`main`.
**Seen before.** none found.
