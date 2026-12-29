# hg-60q.1 — retrospective

- **Producer:** Cyclops
- **Date:** 2026-12-30
- **PR:** #41

## A scripted windowed run did not aim where its synthetic mouse motion pointed

**What happened.** A screenshot script (`godot --path . -s …`) moved the mouse with
`tests/unit/support/play.gd` to a dummy and attacked. The hero faced down the screen and struck
nothing. Headless, the same helper aims correctly.
**Why.** In a real window `get_mouse_position()` appears to answer with the OS cursor; that is an
inference, not established.
**Cost.** Two extra windowed runs, and one that hung until stopped because the script's runtime
error left the tree running.
**Prevent by.** An entry in `.cerebro/traps.md`: in a windowed scripted run aim with the right
stick, and start it with `--quit-after`.
**Seen before.** none found (hg-oe3.3 has the headless coordinate trap).

## A synthetic click moved the cursor

**What happened.** `Play.click` sent a button event with no position, and the hero turned to the
picture's top left corner before striking: six tests failed.
**Why.** `Input.parse_input_event` takes the cursor's place from a button event too.
**Cost.** One round of red tests.
**Prevent by.** Already done in `play.gd` (`click` sends the cursor's own place); a line in
`.cerebro/traps.md` for the next event helper.
**Seen before.** hg-oe3.3, the same class of fault.
