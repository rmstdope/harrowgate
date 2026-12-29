# Harrowgate

Harrowgate (working title) is a real-time action RPG in the manner of Diablo 2, built on
tabletop-style rules with small, flat numbers. It is at the prototype stage.

The design, rules, tech stack, asset pipeline and every decision behind them are in
[`docs/`](docs/README.md).

## Layout

| Path          | What it holds                                                    |
| ------------- | ---------------------------------------------------------------- |
| `docs/`       | All documentation                                                |
| `src/rules/`  | The rules core: plain classes with no scene nodes, seeded random |
| `src/game/`   | Scenes and their scripts                                         |
| `tests/unit/` | Unit tests, run with GUT                                         |
| `addons/gut/` | GUT 9.7.1, the unit test framework (MIT)                         |
| `tools/`      | Scripts for development                                          |

## Develop

Needs Godot 4.7 on the `PATH` as `godot`, and [uv](https://docs.astral.sh/uv/).

```sh
sh tools/play.sh    # walk the hero around: W A S D or the left stick
sh tools/check.sh   # formatting, linting and unit tests, as CI runs them
```

To format the code: `uvx --from gdtoolkit==4.8.0 gdformat src tests`.

## Licence

All rights reserved. See [`LICENSE`](LICENSE).
