# Instructions

Harrowgate (working title) is a real-time action RPG in the manner of Diablo 2, built on
tabletop-style rules with small, flat numbers. It is a Godot 4.7 project written in statically
typed GDScript.

Read `docs/README.md` first. `docs/` is the source of truth for the design: the area files say
what is true now, and `docs/decisions.md` says why. Use the words in `docs/GLOSSARY.md`.

## The project

Players control one hero, with AI companions, through locations seen from a fixed isometric
camera, and travel between them on a world map. Combat is real-time, and every attack, parry,
dodge and spell is resolved by the rules core with a d20 roll against a skill.

The targets are PC on Steam (Windows first, Linux and Steam Deck) and macOS. Mouse and keyboard
and gamepad are equals: nothing may work with only one of them.

The game is at the prototype stage. "Working" means `sh tools/check.sh` passes and, once a
playable scene exists, that a player can play it from start to finish with either input.

## Layout

| Path          | What it holds                                                               |
| ------------- | --------------------------------------------------------------------------- |
| `src/rules/`  | The rules core: plain classes, no scene nodes, all randomness from a `Dice` |
| `src/game/`   | Presentation: scenes and their scripts, which read and command the rules core |
| `data/`       | Game content as Godot text resources                                        |
| `assets/`     | Generated art                                                               |
| `audio/`      | Generated audio, written by Content Studio                                  |
| `content-studio/` | Content Studio's own files; `content-studio.json` names its paths       |
| `studio-lists/`   | What the game asks Content Studio to make, written by `tools/studio/`   |
| `tests/unit/` | GUT unit tests, files named `test_*.gd`                                     |
| `tools/`      | Development scripts                                                         |
| `prototypes/` | Experiments whose output is an answer, not kept code. See `docs/prototypes/` |
| `addons/gut/` | GUT, vendored. Do not edit it.                                              |
| `docs/`       | All documentation                                                           |

## Rules that are easy to break

- The rules core never depends on a scene node, the scene tree, time or global state. Anything
  random comes from a `Dice` that was passed in. This is what makes it testable and what will let
  co-op be added.
- Every declaration is typed. Untyped declarations are errors in `project.godot`.
- Nothing is taken from the tabletop game Dragonbane: no names, text, tables or stat blocks, and
  the game is never described by reference to it. See D1 in `docs/decisions.md`.
- Names, lore and dialogue are written by the navigator. Do not invent shipped names or text;
  use an obvious placeholder and say so in the pull request.
- An asset is added only with a record of the model, licence, prompt and seed it was made from,
  and only from a model that `docs/asset-pipeline.md` allows.
- A change to a decision is a new entry in `docs/decisions.md`, followed by an update to the area
  file it affects. History is not edited.
- A new decision's number is never picked by reading the file. On your branch, run
  `python3 tools/decisions/number.py claim` and use the number it prints; the checks refuse any
  other. If a merge then conflicts in `docs/decisions.md`, keep both entries.

## Producer review

Nothing merges red. Before delivery, a producer obtains and addresses one independent, full review
of the complete diff and bead. If its changes are substantial enough to make another review useful,
the producer chooses the right follow-up scope and obtains it; minor, self-contained answers need
not create a review loop. Unresolved findings, a red or missing check, or a reviewer that cannot
produce a usable result go to a person. Whether the navigator also takes part in the plan, the
review or the merge is `navigator_gates` in `.cerebro/project.conf`; absent means none.

## Work tracking

Planned work is tracked in beads (`bd`), prefix `hg`; `skills/beads-workflow` carries the
commands. GitHub issues are the inbox for outside requests and bug reports only. Every bead is
created unranked and ranked later with the navigator; a bead is planned in one session and
implemented in another.

The board syncs through the Dolt remote on `origin`, not through git. A fresh clone runs
`git submodule update --init --recursive` once, then `bd bootstrap` once; after that it is
`bd dolt pull` and `bd dolt push`.

## Development practices

- Work is delivered in small increments that stand on their own.
- Code is written test-first. For a bug, first write the test that reproduces it.
- Prefer the simple design; say so when you decline a more general one.
- Run `sh tools/check.sh` before opening a pull request. It is what CI runs.
- Format with `uvx --from gdtoolkit==4.8.0 gdformat src tests`.
- Changes reach `main` only through a pull request whose checks pass.
- Ask the navigator when a requirement is ambiguous. What a player sees or hears is the
  navigator's decision; how it is built is yours.
