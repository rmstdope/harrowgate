# hg-iw5 — retrospective

- **Producer:** Storm
- **Date:** 2026-12-30
- **PR:** #51

## A background game window behaved unlike a focused one in four ways

**What happened.** While building the verifier's tool: (1) real mouse events posted to the game
never arrived, though real keys did; (2) waiting for `frame_post_draw` hung once the window was
covered; (3) the game took the focus at launch, and the navigator's own mouse then switched the aim
during a gamepad check, so no lock-on ring was drawn and it looked like a game bug; (4) code to give
the focus back parsed `lsappinfo` output wrongly, and seemed to work because the navigator clicked
away each time.

**Why.** (2) macOS stops Godot drawing a covered window; `RenderingServer.force_draw` draws it
anyway. (4) The parser was written from a guess at the format, with no test on real output. (1) not
established.

**Cost.** About an hour, and one question to the navigator.

**Prevent by.** A tool that reads another program's output gets a test on a copy of that output
before it is trusted; `tools/verify/test_play.py` now has one. When a game behaves oddly under
`tools/verify`, read the hero's input source before suspecting the game.

**Seen before.** None found.

## The Axis guard hook failed on two ordinary commands

**What happened.** A `sed` edit with `\[` in its pattern was refused twice with "Pattern syntax
error near position 62: invalid range pattern". The first reviewer's copy of a test file into the
worktree failed twice with "Cannot open repo .../.cerebro/cerebro/.cerebro/cerebro", so three of its
findings were read from code and not run.

**Why.** Not established.

**Cost.** One experiment dropped, and a review weaker than it would have been.

**Prevent by.** Report both, with `~/.copilot/logs/axis-copilot-guard/decisions.jsonl`, to whoever
maintains the Axis guard.

**Seen before.** The doubled `.cerebro/cerebro` path: hg-gpq.1, hg-9ba.3.
