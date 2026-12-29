# Game design

Current state of the design. Reasons and history are in `decisions.md`; the numbers in brackets
refer to entries there. Rules detail is in `rules.md`.

## Summary

A real-time action RPG in the manner of Diablo 2, built on tabletop-style rules with small, flat
numbers [D2, D19]. Single-player first, co-op for 2 to 4 later [D4]. PC on Steam and macOS, with
mouse and keyboard and gamepad as equals [D7].

## Structure

Two modes [D3]:

- World map. A node graph of points of interest (POIs) joined by routes. Travel costs time and
  supplies and can trigger events: ambush, weather, a find, a camp scene [D11].
- Location. Inside a POI (town, dungeon and so on) play is 3D with a fixed, distant isometric
  camera [D14].

The game grows by adding regions and adventures as new nodes. It is not an open world and not a
live service.

## Party

The player controls one hero directly. Up to three AI companions follow simple orders. In co-op,
human players take companion slots [D10].

## What makes it different from Diablo

- Hit points and damage stay small for the whole game; enemies fall in one to three blows [D19].
- No character level. Skills improve through use; abilities are earned [D21].
- Attacks can miss; the parry is held and the dodge is timed, both backed by skill rolls
  [D16, D18, D74].
- Monsters do not roll: their attacks are telegraphed and must be avoided [D17].
- Attrition and journeys matter: supplies, rests and the road between POIs [D11].

## Vertical slice [D8]

One hero and one companion, one town, one dungeon zone, a handful of enemy types, one boss, two
world-map nodes and one route. 20 to 30 minutes of play.

## Controls

Direct movement with WASD or left stick. Attacks aim at the mouse cursor or by right stick with
soft lock-on [D33]. Parry, dodge and exert are dedicated buttons [D18, D30].

## Loot

Sparse and meaningful: enemies drop what they carry, plus coin, supplies and materials. Magical
items are hand-designed prizes [D31].

## Levels

Dungeons are assembled from hand-arranged room modules; towns and story locations are fixed
[D34].

## Setting and tone

An original low-fantasy world drawing on Nordic folklore: grounded, dangerous, with dry humour
and strangeness. Not grimdark [D35]. Henrik is the author of all names, lore and dialogue [D36].
The setting document is still to be written.

## Companions

Each has a stance (aggressive, defensive, support). Three quick orders: attack my target, fall
back to me, use your ability. They revive the hero when they can and do not exert unless told to
[D41].

## Actions

Main attack, second attack, parry, dodge, exert, four ability or spell slots, a consumable,
interact. Slotted abilities are changed at rests [D42].

## Encounters

Packs of three to eight enemies with distinct roles; swarms only of weak creatures [D43]. Most
enemies are humanoid-shaped; other body types are added one at a time [D54].

## Journey

One supplies counter and a day counter. No torch management [D44].

## Economy

One coin currency, merchants whose prices respond to bartering, crafting limited to repair,
potions and improving an item's condition [D45].

## Saving and difficulty

Automatic saves only [D46]. One difficulty with penalty-free assist options [D47].

## Adventures

Content comes as adventures: self-contained bundles of POIs, events, quests and a conclusion,
linked by a light overarching thread [D48].

## Voice and language

A narrator in the role of a game master, and voiced named characters. English first, Swedish
second [D56].

## Name and release

Harrowgate is the working title [D39]. Direction: a free demo from the slice, then Early Access
with the first region and adventure, growing towards 1.0 [D50].

## Next steps [D51]

Two experiments in parallel before the slice: a grey-box combat prototype and an asset pipeline
trial.

## Open

See `open-questions.md`.
