# hg-7l6.2 — retrospective

- **Producer:** Storm
- **Date:** 2027-01-02
- **PR:** #94

## Running one test file ran the whole suite

**What happened.** `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/test_hero_person.gd`
ran all 74 scripts, not the one named.
**Why.** `.gutconfig.json` is read anyway, and its `dirs` are added to `-gtest`.
**Cost.** About five minutes.
**Prevent by.** An entry in `.cerebro/traps.md`: pass `-gconfig=` with `-gtest` to run one file.
**Seen before.** none found.

## The content-exclusion guard failed on a command with a long grep pattern

**What happened.** A command with an inline `grep -v` of many alternatives was refused twice with
"Axis guard could not safely evaluate this call: Pattern syntax error … invalid range pattern".
**Why.** not established
**Cost.** The inspection it was for was not run.
**Prevent by.** A report to Tools Support with `~/.copilot/logs/axis-copilot-guard/decisions.jsonl`.
**Seen before.** `docs/retrospectives/hg-60q.4.md`.

## A scripted windowed run ignored a dodge

**What happened.** A screenshot script pressed space and the pictures showed the hero standing.
**Why.** The window had most likely lost focus; with the focus notification sent first, it dodged.
**Cost.** One extra run.
**Prevent by.** The entry in `.cerebro/traps.md` that `hg-60q.4` proposed, which is not there yet.
**Seen before.** `docs/retrospectives/hg-60q.4.md`.
