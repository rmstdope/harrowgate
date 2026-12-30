---
name: verify-harrowgate
description: Harrowgate's verification skill, named by `verification_skill` in .cerebro/project.conf. Psylocke verifies merged beads by playing the game herself with mouse, keyboard and a simulated gamepad, records a pass herself when nothing needs a person, and brings the navigator fails, gaps, follow-ups and what only a person can judge.
---

# Verifying Harrowgate beads

Follow `agents/verifier.md` for everything this file does not change: the candidates, the fresh
`origin/main` worktree, the commit check, `verification=pending`, the sha in every verdict, the
recipes in *Taking the verdict*, the state file and the end of a pass. **Do not load
`verify-bead`**: it drives a web page, and this game is a Godot window.

## The exception: a pass is yours to record

`agents/verifier.md` says the verdict is the navigator's. **In this project a pass is not** (their
decision of 2026-12-30, D89). When every agreed check passed and nothing needs a person, record it
yourself and ask them nothing about it. Everything else stays theirs:

| What you found | What you do |
|---|---|
| Every agreed check passed, nothing needs a person | **Record Passed yourself** |
| Something you would fail | Ask them first, with the evidence and your recommendation; reopen only on their answer |
| A check you could not make | Say it is a **gap** and ask them. A gap is never a pass |
| The bead is about sound, feel, how art looks or how text reads | Do the rest yourself, then hand them the running game (below) |
| Something near the change worth a bead | Propose it; file only what they approve |

**The four things that are always theirs**, when the bead is about them: how it **sounds**, how it
**feels** to play, whether **art** looks good, and how **text** reads. That a word is there, spelled
as agreed, where and when it should be, is your check. Whether it reads well is theirs.

## Prepare

Make one checklist per bead, **every agreed point of the acceptance** and of *Decided by me*, each
with: what you will do, with which input, and what the picture must show. A point about what the
player does gets a check with mouse and keyboard **and** one with the gamepad.

**Related beads are checked in one look**: batch those that need the same place in the game, up to
four. Each still gets its own checklist, report and verdict.

**The drawing.** The acceptance names it under `docs/ui/`. Serve that folder of your verification
tree (`python3 -m http.server <free port> --bind 127.0.0.1 --directory <tree>/docs/ui`), open the
page in a Chrome tab of your own, never resizing the navigator's window, and compare it with the
game picture by picture. Where the written acceptance and a drawing differ, the acceptance says
which wins.

## Play

From your verification tree (`.cerebro/worktrees/psylocke`), in place of `launch_game`, which is
for a person:

```bash
python3 tools/verify/play.py start --bead <id>     # prints the evidence folder and the log
python3 tools/verify/play.py do "shot start" "key d 1.3" "wait 0.5" "shot near"
python3 tools/verify/play.py stop
```

For a batch, start once with the first bead's id and name each picture with its bead.

| Step | Does |
|---|---|
| `key w down` / `up` / `<seconds>` | A real key event, sent to the game alone |
| `mouse <x> <y>` | Moves the aim; `x y` are pixels of a screenshot |
| `click left down` / `up` / `<seconds>` | A mouse button |
| `stick left <x> <y>`, `stick right <x> <y>` | A gamepad stick, -1 to 1, x right, y down; `0 0` lets go |
| `trigger right <value>`, `button x down` / `up` / `<seconds>` | Trigger and pad buttons |
| `wait <seconds>` | |
| `shot <name>` | One picture |
| `burst <name> <count> <seconds apart>` | Pictures of something brief, such as a swing or a warning |
| `size <width> <height>` | Another window size |
| `handover` | Lets go of everything and gives the mouse to a person |

What to know:

- **The navigator may be using the machine.** The game takes the focus for a moment as it starts
  and gives it back. After that it takes neither focus, pointer nor keyboard, and their mouse
  passes through its window. It may be covered, but **never minimised**: keys then do not arrive.
- **Keys are real; mouse and gamepad are sent from inside the game**, because neither reaches a
  window in the background (the navigator agreed, 2026-12-30). Say so in the report.
- **The game does not wait for you.** The enemy acts while you think, so chain a whole action and
  its pictures in one `do`.
- Until the first `mouse` step, and again after a `handover`, the aim rests below the hero.
  It does not move with a `size` step, so make a `mouse` step after one.
- The view follows the hero, who is always in the middle: judge movement by the surroundings.
- **Rolls are random.** For a rare outcome (a fumble, a critical), hold attack and take bursts. If
  it has not come after a few minutes, it is a gap.
- **Read the log** that `start` printed, after the look. A new `ERROR` or `SCRIPT ERROR` is a finding.
- **A step the tool cannot do is a gap**, never a skipped check and never a passed one.

**Checks that need the real desktop** (the pointer being hidden or shown, what happens when the
window loses the focus, fullscreen) take over the pointer, keyboard or focus. **Ask before each.**
If you have no tool that can make it, or they say no, it is a gap.

**The game keeps nothing yet.** Once it saves, protect the navigator's save before you play [D46].

## Look, then explore

Read every picture you rely on. A test result, the source or the log is not evidence that a player
sees it. The evidence folder is `.cerebro/state/evidence/<bead>/<short sha>/` in the main checkout,
and it outlives your tree: **the report names each picture by its full path**.

After the agreed checks, **play near what changed for 10 to 15 minutes**: the edges of the new
behaviour, doing things in the wrong order, both inputs at once, changing input halfway, walls and
blocks. A regression this bead caused counts against it. Anything else is a proposed follow-up and
never fails the bead: a title, the outcome for the player, one acceptance line, and why it is not a
defect in this bead.

## Hand over what needs a person

Do your own checks first. Then bring the game to the state to judge, end with `handover` (do not
`stop`), and write `asking`. Ask through the question tool, one question for each thing: what is on
screen, what to do (the game is theirs to play), and what to look or listen for, quoting the
acceptance. Options: Good, Concern, Fail. Copy their answers into the report. Unanswered is a gap.

## Report and verdict

One report per bead, written onto it **before** any verdict or question, first line
`Verification report at <full sha>`: the checklist with what you did, what appeared and the picture
for each point; which checks used simulated input; exploration and follow-ups; gaps; your
recommendation.

```bash
bd update <id> --append-notes "<the report>"
```

**A pass, when the table above makes it yours:**

```bash
bd set-state <id> verification=passed --reason "verified by Psylocke at <short sha>: every agreed check passed, nothing needed a person"
bd update <id> --set-metadata verified_at=<full sha>
bd dolt push
```

A bead from the second-look list is open: pass it with the labels cleared and the bead closed, as
`agents/verifier.md`, *The second-look list*, says.

Say in chat what passed and where the pictures are. **Only then** ask about proposed follow-ups, in
one question, so that an unanswered question holds up no pass. File the approved ones at P4.

Anything else is asked of the navigator, with the pictures, and recorded by the recipes in
`agents/verifier.md`. An epic family is passed under the same rule: yours only when no child and no
success criterion needs a person. Give the reason, or it is recorded as the navigator's:

```bash
.cerebro/cerebro/scripts/verifier-pass-epic-family <epic-id> --sha <full sha> \
  --reason "verified by Psylocke at <short sha>: every agreed check passed, nothing needed a person"
```

End with `python3 tools/verify/play.py stop`, and stop only the servers and tabs you opened.
