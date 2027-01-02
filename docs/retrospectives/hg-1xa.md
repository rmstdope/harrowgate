# hg-1xa — retrospective

- **Producer:** Cyclops
- **Date:** 2027-01-02
- **PR:** #85

## The Axis content-exclusion guard blocked the reviewer's scratch copy

**What happened.** The review sub-agent tried to make a scratch copy of the tree, to run the new
tests with each behaviour removed. The guard blocked the command twice, the second time on an
unchanged retry: "Cannot open repo .../hg-1xa/.cerebro/cerebro/.cerebro/cerebro: No such file or
directory (os error 2)".
**Why.** Not established.
**Cost.** The review did not check by removal that the tests fail; it rests on the producer's own
runs and on the reviewer's reading of the code.
**Prevent by.** Report it to Tools Support (https://go.se.axis.com/tools-support) with
`~/.copilot/logs/axis-copilot-guard/decisions.jsonl`.
**Seen before.** hg-6rp.3, hg-9ba.3.
