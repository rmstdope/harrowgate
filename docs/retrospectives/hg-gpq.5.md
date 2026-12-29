# hg-gpq.5 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-29
- **PR:** #9

## The Axis guard refuses commands shaped like the producer skill's own

**What happened.** The `PreToolUse:Bash` guard blocked two commands before they ran: one reading
several files with `src/rules/{hit,combatant}.gd` ("Brace expansion is not yet supported"), and
one holding `$C/agent-state` and a `git commit` with a multi-line message ("Dynamic/escaped shell
argument cannot be resolved safely"). `produce-bead` prescribes commands using `$(...)` and shell
variables.

**Why.** The guard will not analyse brace expansion, and reports a limit of its analysis for
dynamic arguments. Which part of the second command it objected to is not established.

**Cost.** Two blocked calls, each rewritten with literal paths and split up.

**Prevent by.** A line in `.cerebro/traps.md`: in Bash calls use literal paths, with no brace
expansion and no variables holding script paths.

**Seen before.** `docs/retrospectives/hg-gpq.1.md` records a different Axis guard error.
