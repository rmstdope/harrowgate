# Harrowgate documentation

Harrowgate (working title) is a real-time action RPG in the manner of Diablo 2, built on
tabletop-style rules with small, flat numbers.

| File                 | What it holds                                             |
| -------------------- | --------------------------------------------------------- |
| `game-design.md`     | The current design: structure, party, play, release       |
| `rules.md`           | How the rules work in real time                           |
| `tech-stack.md`      | Engine, language, architecture, repository and checks     |
| `asset-pipeline.md`  | How art and audio are made, and under which licences      |
| `decisions.md`       | Every settled decision with its reason, in order          |
| `open-questions.md`  | What is not yet decided, and what will settle it          |
| `GLOSSARY.md`        | The project's own terms                                   |
| `research/`          | Research notes with sources                               |
| `prototypes/`        | One file per experiment: how to run it and what it found  |

The area files describe the current state. `decisions.md` is the history: a decision is changed
by adding a new entry, and the area files are then updated to match.

An entry's number is claimed before it is written, so that two branches open at once never use the
same one: run `python3 tools/decisions/number.py claim` on your branch. The claim is kept on
`origin`, and `sh tools/check.sh` refuses a new entry whose number the branch has not claimed. An
unused number stays a gap.

A claim belongs to the branch name it was made on. An entry carried by a branch built on top of
that one, or renamed from it, is refused until the first branch is merged; do not renumber it.
