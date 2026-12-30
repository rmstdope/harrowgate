# Rules

How the tabletop-style rules work in real time. Reasons are in `decisions.md` (numbers in
brackets). All names here are working names; nothing is copied from the tabletop books [D1].

## Core roll

Roll a d20 equal to or under the skill value to succeed. 1 is a critical success, 20 a fumble.

## Attacks

- Player and companion attacks roll against the weapon skill. A miss is shown as a glance, block
  or dodge by the target [D16].
- Humanoid enemies roll against their skill in the same way [D17].
- Monsters and bosses do not roll. Their attacks are telegraphed and always hit unless the target
  moves out of the way, dodges or parries [D17]. A monster's cannot be parried [D92].
- A critical attack rolls its damage dice twice and adds them, and cannot be parried or dodged
  [D62].
- A humanoid enemy draws back before it strikes. A critical on it then stops the blow and leaves
  it reeling; any other hit does not [D84].
- A monster's telegraphed attack is stopped in the same way, by a critical only, and hurts no
  other enemy that stands in it [D87].
- A fumbled attack holds the attacker in a long recovery. Nothing is dropped or broken [D63].

## Defence

The parry is held: it is up for as long as its button is held, every hit that arrives meanwhile
from the front half, 90 degrees to either side of the way the character faces, is rolled against,
and the character cannot attack until the button is released [D82, D88]. A hit from behind lands
as if there were no parry, and so does a monster's telegraphed attack from any side [D92].

The dodge is a button with a timing window, followed by a short recovery [D18]. For either defence,
a failed roll means the hit lands.

| Defence | Rolls against | Cost                                              |
| ------- | ------------- | ------------------------------------------------- |
| Parry   | Weapon skill  | Weapon or shield durability, when it stops a hit  |
| Dodge   | Evade skill   | None beyond the recovery                          |

A hit takes one parry or dodge at most, since a failed one lets the hit land [D18]. A parry that
stops the hit costs one point of durability, from the shield, or from the weapon when there is no
shield or the shield is at zero; a parry that fails costs nothing [D82]. With nothing left to pay
there is no parry [D67].

Each armour has a flat value, taken off the damage of every hit. A hit can be reduced to zero
[D64].

## Numbers

Hit points stay at roughly 10 to 18. Weapon damage is tabletop-scale dice. Enemies die in one to
three blows [D19].

## Dying

At zero hit points a party member is dying and makes death rolls on a timer until three succeed
or three fail [D20]. A death roll is against constitution; a 1 counts as two successes and a 20
as two failures [D65].

An ally saves a dying character by staying next to them for a few seconds without being hit. The
character returns at 1 hit point. The save has no roll [D65].

A party wipe returns the party to the last rest point [D20].

## Advancement

No levels. At a full rest, each skill rolled at least once since the last full rest gets one d20
roll; a roll above the skill's value raises it by 1, to 18 at most [D72]. Heroic abilities are
earned from quest milestones and trainers [D21].

## Attributes and skills

Six attributes on a 3 to 18 scale: strength, constitution, agility, intelligence, willpower,
charisma. Each skill's base chance comes from one attribute. About twenty general skills plus
weapon skills; non-combat skills are used in world-map events, dialogue, locks, traps and
secrets [D26]. The skill list is still to be drafted.

## Heroes

Origin (one innate ability) plus profession (starting skills, gear, one heroic ability). No class
lock afterwards [D27].

## Willpower and rest

Willpower points pay for heroic abilities and spells. A character has as many as their willpower
attribute [D69]. They come back only by resting [D28].

| Rest      | Where                          | Restores                                                                  | Cost       |
| --------- | ------------------------------ | ------------------------------------------------------------------------- | ---------- |
| Breather  | Anywhere out of combat         | 1d6 willpower points [D70]                                                | Seconds    |
| Camp rest | Marked safe spots, on the road | All hit points and willpower points; repairs one item [D71, D80]          | One supply |
| Full rest | Town                           | The same; heals every condition; improves skills; repairs gear [D71, D78] | To be set  |

The party takes a breather together, and each living member rolls their own 1d6. It can be taken
once; a camp rest or a full rest makes it available again [D70].
A camp rest brings a dying member back to full hit points. A dead member stays dead.
A full rest repairs every weapon and shield the party holds or carries to the durability it
started with, at no cost [D78]. A camp rest repairs one weapon or shield of the player's choice to
the durability it started with, with no crafting skill; a dead member's gear can be chosen, and a
choice the party does not have is refused, with no rest taken [D80].

## Magic

A spell rolls against its school's skill and costs willpower even on a failure. A fumble causes a
random mishap from a table [D29], for now two placeholders: the spell's own damage to the caster,
less armour, or a new condition [D77]. Three schools.
A casting has a level from 1 to 3, at 2 willpower points a level: 2, 4 or 6. Each level above the
first adds one damage die, and a critical doubles the added dice too [D76].
Each spell says whether its hit can be parried or dodged [D74].
A caster with too few willpower points cannot cast, and a re-roll from exerting costs no more
willpower. A critical casting rolls its damage dice twice and adds them, costs no willpower and
cannot be parried or dodged [D75].

## Conditions and exerting

Six conditions, one per attribute, lasting until rested off. A character with a condition rolls
two d20 for any skill based on that attribute, and the worse result counts [D66]. A death roll is
not a skill roll, so no condition touches it [D68].
Enemy effects such as fear and poison apply these same conditions. While the exert button is
held, failed attack, parry, dodge and spell rolls are re-rolled automatically, and each re-roll
gives the character a condition [D30]. A fumble is a failed roll. A roll is re-rolled once, and
the condition it costs counts from the next roll [D68]. A character with all six cannot exert.

## Gear

- Mundane gear: type, material, condition, plus a quality and up to two properties from a small
  pool. Magical items are hand-designed [D31].
- Weapons and shields have durability, worn by parrying, repaired by a full rest in town [D78],
  or one at a time by a camp rest [D80].
- A character has as many item slots as their strength [D32]. Items of one kind that stack share
  a slot, up to the item's stack size; a weapon or shield takes a slot of its own. The weapon and
  shield held count like any other item. An item that does not fit is refused, and taking an item
  out frees its room [D79].

## Open

The skill list, the three schools, the mishaps, the condition names, the property pool, all numeric
tuning.
