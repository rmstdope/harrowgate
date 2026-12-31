# hg-5ls.2 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-31
- **PR:** #72

## The machine's content guard blocked shell commands, and the reviewer ran no tests

**What happened.** A hook named "Axis guard" refused two kinds of call. The producer's `cat` of a
file named through `$(ls ...)` was refused as a command whose paths it cannot determine, and said
to rewrite it with literal paths, which worked. The review sub-agent's first command was refused
the same way for its shell variables. Its next, a `git archive` and `tar` scratch copy of the
worktree, failed inside the guard with "Cannot open repo .../.cerebro/cerebro/.cerebro/cerebro:
No such file or directory", with an instruction not to work around it and to tell the user. The
reviewer stopped there and reviewed by reading only, running no tests.

**Why.** Not established. The path in the second message repeats `.cerebro/cerebro`, the
submodule's path, so the guard may resolve it twice.

**Cost.** A review without test runs. The gate and CI covered the tests.

**Prevent by.** A person reporting the second failure to the guard's owners; and a line in
`produce-bead` and `review-subagent.md` to use literal paths, since the skills' own examples use
`$(...)` and variables.

**Seen before.** hg-60q.4, hg-9ba.2, hg-9ba.3, hg-gpq.1, hg-gpq.5, hg-iw5, hg-oe3.1, hg-oe3.2.
