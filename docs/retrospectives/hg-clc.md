# hg-clc — retrospective

- **Producer:** Storm
- **Date:** 2027-01-02
- **PR:** #88

## A `godot -s` script in a fresh worktree hung until it was stopped

**What happened.** A script run with `godot --path <tree> -s <script>` to take pictures of the game
never exited. The command sat for its five minute timeout and then longer in the background.
**Why.** The worktree had never been imported (no `.godot/`), which is the likely cause: after
`godot --headless --import` the same script finished. The hung run printed nothing that was read,
so this is not established. A `-s` script that does not reach `quit()` runs for ever.
**Cost.** About five minutes.
**Prevent by.** An entry in `.cerebro/traps.md`: in a fresh tree, run `godot --headless --import`
before any `godot -s`, and give a one-off script `--quit-after <frames>`.
**Seen before.** none found.
