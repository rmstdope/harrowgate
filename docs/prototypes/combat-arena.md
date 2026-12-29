# Grey-box combat arena

The first of the two experiments in D51: capsules on a floor, no art. Its output is answers to
the questions under "Answered by the grey-box combat prototype" in `../open-questions.md`, not
code to keep. Findings are written at the end of this file as they come.

## Running it

```sh
godot --path .
```

Add `-- --seed=7` to fix the dice, and `-- --shot=/some/file.png` to save a picture and quit
(`--shot-after=300` sets after how many frames).

| Action | Mouse and keyboard | Gamepad                    |
| ------ | ------------------ | -------------------------- |
| Move   | W A S D            | Left stick                 |
| Aim    | Mouse cursor       | Right stick; else the way you move |
| Attack | Left mouse button  | X, or the right trigger    |
| Parry  | Right mouse button | Left shoulder button       |
| Dodge  | Space              | A                          |

Holding attack keeps attacking.

## Where things are

Everything is in `prototypes/combat_arena/`. The scene is built in code, so there is nothing to
open in the editor.

| File                 | What it holds                                                     |
| -------------------- | ----------------------------------------------------------------- |
| `tuning.gd`          | Every number under test: speeds, timings, reach, camera, stats    |
| `arena.gd`           | The floor, camera, pack of dummies and the on-screen text         |
| `hero.gd`            | Movement, aiming, the attack, and parry and dodge                 |
| `enemy.gd`           | The humanoid and the monster: chase, attack, take hits and die    |
| `arena_input.gd`     | The input actions for both kinds of input                         |
| `stand_in_rules.gd`  | A stand-in for the rules core, until epic `hg-gpq` delivers it    |
| `tests/`             | Smoke tests, run by `tools/check.sh`                              |

## What it has so far

- Direct movement relative to the camera, with either input [D33].
- A fixed, distant camera that follows the hero [D14].
- The main attack: a wind-up, a roll against the weapon skill for the nearest enemy in reach, and
  a recovery. A miss, a hit, a critical [D62] and a fumble with its long recovery [D63] are shown
  as text over the target or the hero, and the roll is shown at the top of the screen.
- A pack of three humanoids and one monster, which walk up to the hero and attack, and which
  returns when all are dead [D17, D43].
  - A humanoid stops, winds up (it turns pale) and strikes along the way it was facing. If the
    hero is still in reach, it rolls against its weapon skill.
  - A monster stops and shows a red area on the floor that fills up. When it is full, whoever
    stands in it is hit, with no roll.
- Hero hit points and armour [D64]. At zero the hero is put back at the start with full hit
  points and the pack starts over. This stands in for dying.

- Parry and dodge [D18]. Pressing either opens a window of 0.3 seconds; the hero turns cyan for
  a parry and green for a dodge. A hit that arrives while the window is open is rolled against:
  weapon skill for a parry, evade skill for a dodge. A failed roll means the hit lands. After the
  window the hero is spent (dark) for a moment and can neither attack nor defend.
  - Each rolled parry costs one weapon durability; at zero the hero cannot parry.
  - A dodge also hops two metres, the way the hero is moving or else backwards. The hop can
    carry the hero out of a monster's area, in which case nothing is rolled.
  - A critical hit cannot be parried or dodged [D62].
  - A parry or dodge can cut short the recovery of an attack, but not of a fumble.

## Choices made here that the rules do not settle

These were needed to build the prototype and are for the navigator to confirm or change:

- A dodge moves the hero. The rules say only that a dodge is rolled against the evade skill.
- Every hit that arrives in one window gets its own roll, and each rolled parry costs
  durability.
- Pressing parry with nothing to parry costs time but no durability.

## What it does not have yet

In the order planned:

1. Dying, death rolls on a timer and the save [D20, D65]. This needs a companion.
2. Conditions and the exert button [D30, D66].
3. Soft lock-on for the gamepad [D33].

## Findings

None yet.
