# Grey-box combat arena

The first of the two experiments in D51: capsules on a floor, no art. It is closed [D81]: its
findings are at the end of this file, and what it left open is in `../open-questions.md`. Its
code is not kept code, but it stays playable.

## Running it

```sh
godot --headless --import
godot --path . res://prototypes/combat_arena/arena.tscn
```

The import is needed once after a pull. Add `--` and then `--seed=7` to fix the dice, and
`--shot=/some/file.png` to save a picture and quit (`--shot-after=300` sets after how many
frames).

| Action | Mouse and keyboard | Gamepad                    |
| ------ | ------------------ | -------------------------- |
| Move   | W A S D            | Left stick                 |
| Aim    | Mouse cursor       | Right stick, with soft lock-on |
| Attack | Left mouse button  | X, or the right trigger    |
| Parry (hold) | Right mouse button | Left shoulder button |
| Dodge  | Space              | A                          |
| Exert (hold) | Shift        | Left trigger               |
| Start over | R              | Start                      |

Holding attack keeps attacking.

## Where things are

Everything is in `prototypes/combat_arena/`. The scene is built in code, so there is nothing to
open in the editor.

| File                 | What it holds                                                     |
| -------------------- | ----------------------------------------------------------------- |
| `tuning.gd`          | Speeds, timings, reach, the pack and the camera                   |
| `arena.gd`           | The floor, camera, pack of dummies and the on-screen text         |
| `party_member.gd`    | What every party member does: attack, parry, dodge, dying         |
| `hero.gd`            | The player's input: movement, aiming and the buttons              |
| `companion.gd`       | The companion's own decisions                                     |
| `enemy.gd`           | The humanoid and the monster: chase, attack, take hits and die    |
| `arena_input.gd`     | The input actions for both kinds of input                         |
| `tests/`             | Smoke tests, run by `tools/check.sh`                              |

Hit points, armour, skills, attributes and damage dice are not in that folder. The hero,
companion, humanoid and monster are built from the definitions in `data/combatants/`, and their
weapons from `data/weapons/` [D73].

## What it has so far

- Direct movement relative to the camera, with either input [D33].
- A fixed, distant camera that follows the hero [D14].
- The main attack: a wind-up, a roll against the weapon skill for the nearest enemy in reach, and
  a recovery. A miss, a hit, a critical [D62] and a fumble with its long recovery [D63] are shown
  as text over the target or the hero, and the roll is shown at the top of the screen.
- A pack of enemies, which walk up to the hero and attack, and which returns when all are dead
  [D17, D43]. The arena starts with three humanoids and one monster. Each press of start over
  brings the next pack in turn: four humanoids, eight humanoids, then the first again.
  - A humanoid stops, winds up (it turns pale) and strikes along the way it was facing. If the
    hero is still in reach, it rolls against its weapon skill.
  - A monster stops and shows a red area on the floor that fills up. When it is full, whoever
    stands in it is hit, with no roll. The damage is rolled for each member hit.
- Hit points and armour for the party [D64].
- A companion that decides for itself [D41]: it saves a dying ally first, fights the nearest
  enemy second, and otherwise stays near the hero. It does not parry or dodge.
- Dying [D20, D65]. At zero hit points a party member lies down, dying, and makes a death roll
  against constitution every four seconds. A 1 counts as two successes and a 20 as two failures.
  Three successes bring the member back at 1 hit point; three failures kill.
  - An ally saves a dying member by standing within 1.6 metres for 2.5 seconds without being
    hit. A hit on the ally starts the save over. The text over the dying member shows the count
    and the save's progress.
  - When the hero is dead, the whole party is restored and the pack starts over. This stands in
    for the return to the last rest point.

- Parry [D82]. The parry is up for as long as its button is held, and the hero turns cyan. Every
  hit that arrives meanwhile is rolled against the weapon skill; a failed roll means the hit
  lands. While it is up the hero moves at half speed and cannot attack. The monster's area attack
  can no longer be parried, since the prototype shares the rules core [D92].
  - A parry that stops a hit costs one weapon durability; at zero the parry drops and cannot be
    raised.
- Dodge [D18]. Pressing it opens a window of 0.3 seconds, and the hero turns green. A hit that
  arrives in the window is rolled against the evade skill. After the window the hero is spent
  (dark) for a moment and can neither attack nor defend. A dodge can be made out of a parry.
  - A dodge also hops two metres, the way the hero is moving or else backwards. The hop can
    carry the hero out of a monster's area, in which case nothing is rolled.
  - A critical hit cannot be parried or dodged [D62].
  - A parry or dodge can cut short the recovery of an attack, but not of a fumble.

- Conditions and exert [D30, D66]. While exert is held, "Exerting" shows over the hero, and a
  failed attack, parry or dodge roll is re-rolled once. Each re-roll gives the hero a condition
  they do not have yet, which counts from the next roll [D68]. A member with a condition rolls
  the worse of two dice on that attribute's rolls: strength for attacks and parries, agility for
  dodges. Death rolls ignore conditions [D68]. Conditions are listed at the top of the screen
  and go when the party is restored.
- Soft lock-on for the gamepad [D33]. With the right stick at rest, the hero faces the nearest
  enemy within 5 metres and within a wide arc of the way the hero moves or faces. With the stick
  held, only an enemy within a narrow arc of the stick is locked on to. A yellow disc marks the
  enemy. The mouse has no lock-on.

## Choices made here that the rules do not settle

These were needed to build the prototype and are for the navigator to confirm or change:

- A dodge moves the hero. The rules say only that a dodge is rolled against the evade skill.
- Every hit that arrives in one dodge window gets its own roll.
- The parry stops hits from every side, not only from the front.
- The hero moves at half speed while parrying.
- Enemies leave the dying alone, so a dying member takes no more damage. What damage does to
  the dying is not decided.
- A dead companion stays dead until the party is restored.
- If everyone is dying, the death rolls go on; nothing starts over until the hero is dead.
- The condition an exerted re-roll gives is picked by a die from those the member does not
  have.
- Which attribute each skill is based on: weapon skill on strength, evade on agility.
- Death rolls cannot be exerted. The companion never exerts [D41].

## What it does not have yet

Everything planned for the prototype is in, and every roll is made by the rules core in
`src/rules/`. Not part of this prototype:

- Companion orders and stances [D41], abilities and spells, and rests are not part of this
  prototype.

## Findings

- The timed parry, with a window of 0.3 seconds, was extremely hard to hit (the navigator, with
  a controller). It became a held parry that costs durability only when it stops a hit [D82].
- Otherwise the prototype is good enough to build on (the navigator, after playing with mouse
  and keyboard and with a controller). Its numbers are the slice's starting values [D81].
