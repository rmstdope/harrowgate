# hg-93x.2 — the gate records no result, so the review packet reports none

## What happened

`sh tools/check.sh` passed at the pull request's head, but `scripts/review-packet` said "No gate
result is recorded for b545942…" and told the reviewer to run the suites itself. The reviewer ran
the whole gate a second time.

## Why

The packet reads what `scripts/gate-record add` wrote. `tools/check.sh`, the project's declared
`gate_fast` and `gate_full`, never calls it.

## Cost

One more full gate run per cold review. The pull request's "passed" rests on the builder's word
until the reviewer repeats it. Small today, and it grows with the suite.

## Prevent by

Have `tools/check.sh` (or a wrapper declared as `gate_fast` in `.cerebro/project.conf`) call
`.cerebro/cerebro/scripts/gate-record add` when the checkout has it, leaving CI unaffected.

## Seen before

No: nothing in `docs/retrospectives/` mentions it.
