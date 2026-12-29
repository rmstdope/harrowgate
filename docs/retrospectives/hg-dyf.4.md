# hg-dyf.4 — two open pull requests both took decision D76

- **Producer:** Cyclops
- **Date:** 2026-12-29
- **PR:** #25

## A sibling bead merged first, and the pull request was sent back

**What happened.** PR #25 was reviewed and green, and `ship` returned it because it conflicted with
main. PR #24 (hg-dyf.3, casting levels) had merged first. Both changed `Casting.roll`,
`tests/unit/test_casting.gd` and *Magic* in `docs/rules.md`, and both added a decision numbered
D76 to `docs/decisions.md`.

**Why.** A decision's number is picked from the branch's own copy of `docs/decisions.md`, so two
branches open at once pick the same one. Why the two beads, which change the same function, were
open at once is not established.

**Cost.** A second producer session: a rebase with four conflicted files, a renumbering to D77 and
a second full review. The two features also met in a case neither plan covered (which dice a
mishap rolls at a higher casting level).

**Prevent by.** A dependency between beads that change the same function, set when a family is
split; and, in `skills/produce-bead`, checking the next free decision number against
`origin/main` and the open pull requests before writing the entry.

**Seen before.** none found.
