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
| `tests/unit/`              | GUT unit tests; files are named `test_*.gd`                |
| `addons/gut/`              | GUT 9.7.1, vendored (MIT)                                  |
| `tools/check.sh`           | Runs formatting, linting and unit tests                    |
| `.github/workflows/ci.yml` | Runs `tools/check.sh` on pull requests and pushes to `main` |

- gdtoolkit is pinned to 4.8.0 and run through `uvx`; there is no 4.7 release of it.
- CI downloads the Godot 4.7.2 Linux build and caches it.
- `Dice` in `src/rules/dice.gd` is the rules core's only source of randomness and is created
  from a seed.
- GDScript warnings for untyped declarations are errors in `project.godot`.
- Git LFS is not set up yet: it is not installed on the development machine, and no binary
  assets exist so far.

## Content Studio integration [D59]

- A headless Godot script writes Content Studio's lists from the game's data files.
- A Godot module reads the studio's manifests and scene mixes at runtime.

## Saving and text

- Automatic saves only, one per playthrough [D46].
- All player-facing text is externalised; English first, Swedish second [D56].

## Open

Repository layout, save format, Git LFS quota on the free plan, the layout of `tools/`.
