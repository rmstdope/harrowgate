# hg-60q.3 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-30
- **PR:** #49

## The review sub-agent overwrote the producer's screenshots

**What happened.** The producer saved four windowed screenshots in the session's scratchpad. The
review sub-agent rendered its own into the same directory and replaced `late.png`, `flash.png`
and `wall.png`. It said so in its report.
**Why.** A sub-agent shares its parent's scratchpad, and both picked the obvious file names.
**Cost.** None here, as the producer had already looked at them. Evidence cited afterwards would
have been the reviewer's.
**Prevent by.** A line in `agents/review-subagent.md`: write any file into a new directory of its
own under the scratchpad.
**Seen before.** none found.
