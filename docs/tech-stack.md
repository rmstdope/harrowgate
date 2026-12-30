# Tech stack

Reasons are in `decisions.md` (numbers in brackets).

| Area      | Choice                                                         |
| --------- | -------------------------------------------------------------- |
| Engine    | Godot 4.7 [D12]                                                |
| Language  | Statically typed GDScript [D13]                                |
| Platforms | Windows (Steam, primary), macOS (required), Linux/Steam Deck [D7] |
| Input     | Mouse and keyboard, and gamepad, as equals [D7]                |

## Architecture

- Rules core. Plain classes with no dependency on scene nodes. All randomness comes from a seeded
  generator passed in. Covered by headless unit tests [D13].
- Presentation. Godot scenes that read the rules core's state and send it commands.
- The split keeps the simulation deterministic so that co-op can be added later [D4].

## Content as data

Skills, items, enemies, abilities, spells, events and routes are Godot text resource files,
validated by automated tests [D37].

## Repository and checks [D38, D55]

- One public GitHub repository for code, docs and generated assets. All rights reserved; no
  open-source licence. Public or private is revisited at the end of the slice.
- `tools/blender/` is GPL with its own licence file.
- Git LFS for binary assets.
- GDScript linting and formatting with gdtoolkit; unit tests with GUT, run headlessly on every
  push [D52].
- Agents work on branches; `main` changes only through pull requests that pass the checks.

## Layout and tools

| Path                       | What it holds                                              |
| -------------------------- | ---------------------------------------------------------- |
| `src/rules/`               | The rules core                                             |
| `data/`                    | Game content as Godot text resources [D73]                 |
| `tests/unit/`              | GUT unit tests; files are named `test_*.gd`                |
| `addons/gut/`              | GUT 9.7.1, vendored (MIT)                                  |
| `src/game/`                | Scenes and their scripts                                   |
| `tools/check.sh`           | Runs formatting, linting, the asset lock check and unit tests |
| `tools/play.sh`            | Imports the project, then starts the game                  |
| `tools/assets/`            | The asset pipeline's Python scripts, its batch command and the asset lock check; see `asset-pipeline.md` |
| `tools/blender/`           | The asset pipeline's headless Blender scripts              |
| `assets/lock.json`         | What every file under `assets/` was made from [D24]        |
| `prototypes/combat_arena/` | The grey-box combat prototype [D51]; see `prototypes/combat-arena.md` |
| `prototypes/asset_trial/`  | The asset trial's animation scene [D51]; see `prototypes/asset-pipeline-trial.md` |
| `.github/workflows/ci.yml` | Runs `tools/check.sh` on pull requests and pushes to `main` |

Planned path, not yet created: `audio/` (Content Studio's output).

- `tools/check.sh` also formats, lints and tests `prototypes/`, so a prototype breaks the build
  when the rules core changes under it.
- The project's main scene is `src/game/location.tscn`: one plain room the hero walks around,
  seen by the following camera in `src/game/follow_camera.gd`.
- The combat arena builds its combatants from `data/combatants/`; its timings, reach, speeds and
  camera are in its `tuning.gd` [D73].
- The window stretches the 2D layer (`canvas_items`, `expand`), so text scales with the window.
- gdtoolkit is pinned to 4.8.0 and run through `uvx`; there is no 4.7 release of it.
- CI downloads the Godot 4.7.2 Linux build and caches it.
- `Dice` in `src/rules/dice.gd` is the rules core's only source of randomness and is created
  from a seed.
- GDScript warnings for untyped declarations are errors in `project.godot`.
- Git LFS holds the binary files under `assets/` and `audio/`; `.gitattributes` lists the kinds.
  The push hook in `.beads/hooks/pre-push` uploads them, since the hooks folder is beads'. A new
  clone needs `git lfs install` once on the machine. `.lfsconfig` turns off the check for file
  locks, which are not used.

## Agent fleet: Cerebro

Development is done by a fleet of coding agents run by Cerebro (`../cerebro`,
github.com/rmstdope/cerebro), mounted as a submodule at `.cerebro/cerebro`. Work is tracked as
beads with the prefix `hg`.

| File                    | What it declares                                              |
| ----------------------- | ------------------------------------------------------------- |
| `.cerebro/project.conf` | The gate (`sh tools/check.sh`), which paths a player can see  |
| `.cerebro/roster.conf`  | The agents: orchestrator, architect, QA, UX, producers, verifier |
| `.cerebro/agents.conf`  | The tool and model each role runs on                          |
| `CLAUDE.md`             | The instructions every agent reads                            |

What goes to the fleet and what does not:

- Fleet: code that is kept and can be specified and tested, starting with the rules core.
- Direct sessions: experiments whose output is an answer, such as the grey-box combat prototype's
  feel tuning and the asset pipeline trial.

The verifier plays each merged change herself, as `.claude/skills/verify-harrowgate` says, and
records a pass without the navigator when nothing needs a person [D89]. `tools/verify/` is what she
plays with: it starts the game in the background, sends it real key events, and sends mouse and
gamepad input from inside it. It works on macOS only and is no part of the game.

## Content Studio integration [D59]

- A headless Godot script writes Content Studio's lists from the game's data files.
- A Godot module reads the studio's manifests and scene mixes at runtime.

## Saving and text

- Automatic saves only, one per playthrough [D46].
- All player-facing text is externalised; English first, Swedish second [D56].

## Open

Repository layout, save format, Git LFS quota on the free plan, the layout of `tools/`.
