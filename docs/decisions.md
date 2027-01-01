# Decision log

Each entry is a settled decision with its reason. Newest last. A decision is changed by adding a
new entry that supersedes the old one, not by editing history.

A new entry's number comes from `python3 tools/decisions/number.py claim`, never from reading this
file.

## Round 1: foundations (2026-12-29)

### D1. No Dragonbane licence; mechanics only

The game implements Dragonbane-style mechanics with entirely original names, text, world and art.
Dragonbane and Drakar och Demoner are private design references and never appear in the game or
its marketing. An enquiry to Fria Ligan is optional and the design must not depend on it.

Why: the public licence excludes video games and there is no SRD
(see `research/dragonbane-licence.md`). Mechanics are not protected by copyright; names, text,
tables and art are.

Consequences: no kin, spell, ability or monster names taken from the books; no copied tables or
stat blocks; a lawyer reviews before release.

### D2. Real-time combat, tabletop maths under the hood

Combat is real-time in the Diablo manner. Each attack is resolved with the tabletop maths (d20
roll-under against a skill, damage dice, armour as damage reduction, active defences). How each
rule is translated is decided in later rounds.

### D3. Two-layer structure: world map and isometric locations

The game has two modes:

- World map: the party moves between points of interest (POIs).
- Location: inside a POI (city, dungeon and so on) the game is played in 3D with an isometric
  camera.

The game is built to be expanded with more regions and adventures over time. It is not a seamless
open world and not a live service.

### D4. Single-player first, co-op later

Version 1 is single-player. Co-op for 2 to 4 players, couch or online, is planned for a later
stage; in co-op the players together form a party. No netcode is built now, but the rules
simulation is kept deterministic and separate from presentation so co-op can be added.

### D5. Solo developer with AI agents

One developer (Henrik). Implementation is done largely by coding agents. Music, sound effects and
graphics are generated with local models.

### D6. AI-generated assets, with licences verified

All shipped art and audio come from a generative-AI pipeline; this is the only pipeline the
project can afford. Every model and tool in the pipeline must have licence terms that permit
commercial use of its output, and that must be verified and recorded before the tool is adopted.
Steam's AI-content disclosure will be completed for release.

### D7. Platforms and input

PC on Steam is the primary target. macOS is a required platform because development happens on a
Mac. Mouse and keyboard and gamepad are equally important and both are designed for from the
start.

### D8. First milestone is a vertical slice

One character, one town, one dungeon zone, a handful of enemy types and one boss, playable in 20
to 30 minutes. Its purpose is to test the real-time rules translation before content cost is
sunk. The size of the full game is decided after it.

### D9. Documentation

All documentation is in English, as Markdown in `docs/`: one file per area (game design, rules,
tech stack, asset pipeline), this decision log, and `GLOSSARY.md` for the game's own terms.
Research notes live in `docs/research/`.

## Round 2: structure, engine and core combat (2026-12-29)

### D10. Hero plus AI companions

In single-player the player directly controls one hero, accompanied by up to three AI-controlled
companions who follow simple orders. Companions are the slots human players take over in co-op.
The vertical slice has the hero and one companion.

### D11. World map is a journey, not a menu

The world map is a node graph of POIs joined by routes. Travelling a route costs time and
supplies and can trigger events (ambush, weather, a find, a camp scene). It uses the tabletop's
wilderness ideas: a pathfinding roll, foraging, resting to recover. The slice needs two nodes and
one route.

### D12. Engine: Godot 4.7

Why: MIT-licensed with no royalties, native on macOS, exports to Windows, macOS and Linux/Steam
Deck, and scenes and scripts are text files that coding agents can read, diff and edit.

### D13. Typed GDScript with a node-free rules core

All code is statically typed GDScript. The rules simulation is plain classes that depend on no
scene nodes, take a seeded random number generator, and are covered by headless unit tests. A
Rust rules core is revisited only if GDScript proves limiting.

### D14. Stylised look, distant fixed camera

Stylised, low-detail 3D from a fixed, fairly distant isometric camera. Hand-painted-looking
textures; lighting and fog carry the mood. No realistic rendering.

Why: it hides the flaws of AI-generated meshes and runs well on Steam Deck and Mac.

### D15. Non-AI components are allowed where AI is weak

CC0 or commercially licensed animation libraries, fonts and shaders may be used, with the licence
recorded. Humanoids share one skeleton and one animation set.

### D16. Player attacks roll to hit

Every player attack rolls d20 under the weapon skill. A miss is shown as a glance, block or dodge
by the enemy. A roll of 1 is a critical, 20 a fumble. Attacks are fast so a miss costs a fraction
of a second.

### D17. Humanoid enemies roll; monsters telegraph

Humanoid enemies roll against their skill as heroes do. Monsters and bosses use telegraphed
attacks that always hit unless the player moves away, dodges or parries.

### D18. Parry and dodge are timed buttons backed by skill rolls

Pressing parry or dodge inside the timing window triggers the skill roll (parry against weapon
skill, costing weapon or shield durability; dodge against the evade skill). A failed roll means
the hit lands. A short recovery time replaces the tabletop's cost of giving up an action.

### D19. Small, flat numbers

Heroes have roughly 10 to 18 hit points throughout; weapons do tabletop-scale damage. Enemies die
in one to three blows. Difficulty comes from enemy numbers, behaviour and attrition, not from
damage sponges.

### D20. Dying, not dead

At zero hit points a party member is dying and makes death rolls on a real-time timer until three
succeed or three fail; an ally can save them. A party wipe returns the party to the last rest
point. No permanent death by default; an optional permadeath mode may come later.

### D21. No character levels

Skills improve through use, checked at each rest. Heroic abilities come from quest milestones and
trainers. The rest screen must make improvement rolls feel like an event.

### D22. Model licence allow-list

A model is adopted only if its weights and every component of its pipeline are MIT, Apache 2.0
or CC0. One recorded exception: sound effects may use Stable Audio under the Stability AI
Community License (registration required; ends above USD 1M total annual revenue, to be
renegotiated if reached). CC0 sound packs cover the rest. See `research/ai-asset-licences.md`.

### D23. Rigging route: open

Open rigging models need an NVIDIA GPU. Whether agents driving Blender locally can do the job
instead is being researched (`research/blender-agent-rigging.md`). Not yet decided.

### D24. Asset provenance manifest

Every shipped asset has a manifest entry: model and version, licence, prompt, seed and any human
edits. The manifest lives in the repository and an automatic check stops any asset without an
entry from shipping.

### D25. Weak copyright in generated assets is accepted

Raw generated assets may be freely copyable. The game is protected through its code,
human-written text, trademarks in the name and logo, and selection and arrangement. The world's
names and writing are therefore written by a human, not generated.

## Round 3: character rules, loot, world and tooling (2026-12-29)

### D26. Six attributes, broad skill list

Six attributes (strength, constitution, agility, intelligence, willpower, charisma; 3 to 18) set
base chances for about twenty general skills plus weapon skills. Non-combat skills are kept and
used in world-map events, dialogue, locks, traps and secrets. The list uses our own names.

### D27. Classless heroes: origin plus profession

A hero is built from an origin (an original people, giving one innate ability) and a profession
(starting skills, gear and one heroic ability). There is no class lock: any hero can later learn
any skill or ability. The slice ships a pre-built hero and companion; character creation comes
later.

### D28. Willpower and three kinds of rest

Willpower points fuel heroic abilities and spells and do not regenerate passively.

- Breather: seconds long, once per fight-free moment, restores a little willpower.
- Camp rest: restores hit points and willpower, consumes supplies, only at marked safe spots in a
  location or on the road.
- Full rest: in town; restores everything, heals conditions, triggers skill improvement.

Why: attrition between rests gives the small numbers their tension and ties locations to the
journey.

### D29. Risky magic

A spell needs a skill roll in its school and costs willpower whether or not it succeeds. Extra
willpower buys a stronger casting. A fumble causes a random mishap. Three original schools; one
in the slice.

### D30. Six conditions and the exert button

Six conditions, one per attribute, are the main debuff system; each worsens that attribute's
rolls until rested off. Enemy effects apply the same conditions. Pushing a roll is the exert
button: while it is held, failed attack, parry, dodge and spell rolls are re-rolled
automatically, each re-roll costing a condition.

### D31. Sparse, meaningful loot

Mundane gear is defined by type, material and condition. A modest random layer adds quality and
at most two properties from a small pool (a skill bonus, a larger damage die, lighter, sturdier).
Hand-designed magical items with unique effects are the prizes. Enemies mostly drop what they
visibly carry, plus coin, supplies and crafting materials. No numeric affix treadmill.

### D32. Durability and slot-based carrying

Weapons and shields have durability, worn down by parrying and repaired in town or by a crafting
skill in camp. Carrying capacity is a number of slots based on strength; there is no inventory
grid.

### D33. Direct movement

Movement is direct (WASD or left stick). Attacks aim at the mouse cursor, or by right stick with
soft lock-on. Click-to-move may be added as an option later.

### D34. Modular levels

Dungeons are assembled procedurally from hand-arranged room modules built from a shared kit of
generated pieces. Towns and story locations are fixed. The slice's dungeon is built by hand from
the kit before any generator is written.

### D35. Tone and setting

An original low-fantasy world: grounded and dangerous, with room for dry humour and strangeness
(odd peoples, folk-tale monsters, ruins of an older age), drawing on Nordic folklore. Not
grimdark.

### D36. Henrik is the author

Henrik writes the world's names, lore and dialogue. Agents may draft and edit under his
direction; he revises and approves every shipped line. A setting document in `docs/` is the
source agents write from.

### D37. Content is data

Skills, items, enemies, abilities, spells, events and routes are data files in Godot's text
resource format, validated by automated tests. Adding content does not require code.

### D38. Public repository with automated gates

The repository is on GitHub and public to start with. Binary assets and generation sources
(prompts, seeds, raw outputs) are in Git LFS. GDScript linting and formatting are enforced and
unit tests run headlessly on every push. Agents work on branches; changes reach `main` only
through pull requests that pass the checks.

## Round 4: play details, project shape and first steps (2026-12-29)

Decision numbers follow the question numbers of the session. D40 and D49 are recorded in round 5.

### D39. Harrowgate is the working title

A trademark check is needed before the name is used publicly (Harrogate is a real English town).

### D41. Companion stances and orders

Each companion has a stance (aggressive, defensive, support) and acts on its own. The player has
three quick orders: attack my target, fall back to me, use your ability. Companions revive the
hero automatically when they can, and never exert unless told to.

### D42. Fixed action layout

Main attack, off-hand or second attack, parry, dodge, exert, four ability or spell slots, a
consumable, interact. Abilities beyond four are swapped in at rests.

### D43. Small encounters

Fights are packs of roughly three to eight enemies with distinct roles. Larger numbers are for
weak swarm creatures only.

### D44. Supplies and days

The party has one abstract supplies counter, spent on travel and camp rests and restored by
buying or foraging. A day counter advances with travel and rests and can drive events and
deadlines. There is no torch or darkness management; darkness is an authored feature of specific
locations.

### D45. Simple economy, limited crafting

One coin currency. Town merchants' prices respond to the bartering skill. Crafting is limited to
repair, brewing potions and improving an item's condition; no new gear from recipes.

### D46. Automatic saving only

The game saves at rests, on entering or leaving a location and on quitting. One save per
playthrough; no manual save-and-reload.

Why: free reloading would undo risky magic, exerted rolls and fumbles.

### D47. One difficulty plus assist options

One tuned difficulty. Assist options (wider parry and dodge windows, slower death timer, more
supplies) can be switched on without penalty.

### D48. Content is organised as adventures

An adventure is a self-contained bundle of POIs, events, quests and a conclusion. A light
overarching thread links them. The game expands by adding adventures and regions. The slice is
the first half of the first adventure.

### D50. Release direction

A free Steam demo built from the slice, then Early Access with the first region and adventure,
growing by adventures towards 1.0. A direction, not a schedule; dates wait until after the slice.

### D51. Two experiments before the slice

Run in parallel:

- A grey-box combat prototype (capsules, no art) to test whether D16 to D20 and D30 feel good in
  real time.
- An asset pipeline trial taking one humanoid, one monster and one prop from prompt to an
  animated, manifest-recorded asset in Godot. It includes the five-mesh rigging test specified in
  `research/blender-agent-rigging.md`.

### D52. GUT and gdtoolkit

Unit tests use GUT; linting and formatting use gdtoolkit.

### D53. Rigging by headless Blender scripts (settles D23)

Rigging is done locally by versioned Blender Python scripts run headlessly, written by agents.
No cloud GPU. The official Blender MCP server is installed only as a debugging aid. Humanoids get
one template skeleton with Godot's standard humanoid bone names, so that all share one animation
library through Godot's retargeting. A rented GPU with an ML rigging model is the fallback if the
pass rate in the trial is poor. Nothing here has been run yet.

### D54. The bestiary follows the rigs

Most enemies are humanoid-shaped and share the one skeleton. Other body types (quadruped, spider,
serpent, winged) are added one at a time, each costing a template skeleton and an animation set.
Skeleton-free creatures are animated by shaders. The slice uses humanoids plus one other body
type for the boss.

## Round 5: content pipeline with Content Studio (2026-12-29)

Content Studio is Henrik's own tool (`../content-studio`, github.com/rmstdope/content-studio).
It makes narration, music, images, sound effects and scene mixes, and writes them into the game
repository.

### D40 / D55. One public repository (amends D38)

One public GitHub repository holds code, docs and generated assets, with an all-rights-reserved
notice and no open-source licence. Blender scripts live in `tools/blender/` under GPL with their
own licence file. Whether to go private is revisited at the end of the slice, before a Steam
page goes up.

Why: public repositories have free CI and Henrik wants no cost at this stage; Content Studio
writes assets into the game repository, so a separate private asset store would fight the tool;
at prototype stage the exposed assets are placeholders.

### D49 / D56. Narrator and named characters are voiced

A narrator voices world-map events, camp scenes and adventure openings and endings, in the role
of a game master. Named characters have voiced dialogue. Generic townsfolk and combat chatter
are text and non-verbal sounds. The game ships first in English with all text externalised;
Swedish is the first translation, and narration is recorded in both.

### D57. Cloud voices are an exception to D22

Narration uses Fish Audio or ElevenLabs through Content Studio. Conditions: the plan in use
permits commercial use; the plan and its terms are written into `asset-pipeline.md` before any
line is recorded for shipping; prototype recordings stay on free tiers and are re-recorded
later. Provider and plan are chosen once the slice has real lines.

### D58. The 3D pipeline starts in Harrowgate

Image to mesh, clean-up, rigging and import start as scripts in Harrowgate's `tools/`, writing
lock entries in the same shape as Content Studio's. The pipeline moves into Content Studio as a
new kind of content only after the D51 trial has proven it.

### D59. The game feeds the studio

Content Studio's parts are Harrowgate's adventures. A headless Godot script is the studio's
refresh command: it writes the studio's lists (lines, tracks, images, effects, scenes) from the
game's data files. A small Godot module reads the studio's manifests and scene mixes at runtime;
the narration manifest's word timings drive subtitles.

### D60. Uses of 2D images

Content Studio's images are: concept sheets that feed the image-to-mesh step (one per character,
creature and prop, in a fixed pose and view), item and ability icons, character portraits, the
world map, event illustrations and Steam store art. Every mesh therefore has a recorded source
image, and the look is set in one place.

## Round 6: combat rules for the prototype (2026-12-29)

All numbers and lengths here are starting values for the grey-box prototype to tune [D51].

### D62. A critical attack doubles the dice and cannot be defended

On a rolled 1, an attack's damage dice are rolled twice and added, and the target cannot parry
or dodge it.

Why: a critical must be felt at once in real time, and both effects can be shown without a
number on screen.

### D63. An attack fumble is a long recovery

On a rolled 20, the attacker is held in a recovery much longer than a normal one. Nothing is
dropped or broken and there is no table of mishaps.

Why: one in twenty attacks fumbles, and attacks are fast, so a fumble must cost time and
nothing that the player has to go and fix.

### D64. Armour is a flat value

Each armour has one value, taken off the damage of every hit. A hit can be reduced to zero.

Why: flat reduction keeps the numbers small [D19] and makes armour matter most against many weak
blows, which is what packs of enemies deal [D43].

### D65. Death rolls are against constitution; an ally saves by standing guard

A death roll is a d20 against constitution. A 1 counts as two successes and a 20 as two
failures. An ally saves a dying character by staying next to them for a few seconds without
being hit; the character returns at 1 hit point. The save itself has no roll.

Why: the roll keeps dying tense, and a save that asks for position and time, not a roll, gives
the rest of the party something to do about it.

### D66. A condition makes rolls take the worse of two dice

A character with a condition rolls two d20 for any skill based on that condition's attribute,
and the worse result counts. More than one condition on the same roll changes nothing further.

Why: it needs no arithmetic on screen and keeps skill values readable. Whether it feels right
is a question for the prototype.

### D67. A parry wears the shield first, and a broken shield is passed over

A parry costs one point of durability, from the shield. A shield at zero is ignored: the weapon
parries and pays. A parry is refused only when neither has durability left.

Why: a broken shield should not take away the parry of a sound weapon.

### D68. Death rolls ignore conditions, and an exerted re-roll is not burdened by its own cost

A death roll is not a skill roll, so no condition makes it take the worse of two dice. The
condition a re-roll from exerting costs counts from the next roll, not on the re-roll.

Why: D66 speaks of skills, and a death roll rolls the attribute itself. A cost that burdened the
re-roll it paid for would make exerting worthless whenever it named the roll's own attribute.

## Round 7: willpower, rests and content as data (2026-12-29)

### D69. A character has as many willpower points as their willpower attribute

Why: one number to learn, and it makes the attribute matter to every character who spends
willpower, not only to casters.

### D70. A breather restores 1d6 willpower points, once between longer rests

A breather can be taken once. A camp rest or a full rest makes it available again.

Why: it is a small, uncertain top-up that cannot be repeated to refill the pool.

### D71. What a camp rest and a full rest restore

A camp rest restores all hit points and willpower points and costs one supply. Conditions stay.
A full rest restores the same, heals every condition and makes the improvement checks [D72].
Repairing durability is not part of a rest's rules yet.

Why: it follows the table in D28 and keeps conditions as the cost that only a town removes.

### D72. The improvement check

At a full rest, each skill rolled at least once since the last full rest gets one d20 roll. A
roll above the skill's value raises it by 1. A skill does not rise above 18.

Why: use is what improves a skill [D21], and a roll above the value makes a weak skill grow
fast and a strong one slowly, with no points to hand out.

### D73. Weapons and enemies are defined as data

Weapons and enemies are Godot text resources in `data/`, and a builder turns one into a
combatant. The first entries are placeholders taken from the combat prototype.

Why: content can then be added and tuned without touching code, and the numbers the prototype
finds have one place to live.

### D74. Each spell says whether it can be defended

A spell's definition says whether its hit can be parried or dodged. A thrown bolt of fire can;
an area spell such as a whirlwind cannot. Spells are Godot text resources in `data/`, as in D73.

Why: whether a spell can be avoided by a defence depends on what it does, so one rule for all
spells would be wrong for some of them.

## Round 8: casting (2026-12-29)

### D75. A casting's cost and its critical

A casting takes the spell's willpower cost whether or not the roll succeeds [D29]. A caster with
too few willpower points cannot cast: nothing is rolled or spent. A re-roll from exerting costs no
more willpower. The hit can be parried or dodged only if the spell says so [D74].

When the roll that counts is a critical, the damage dice are rolled twice and added, the casting
costs no willpower and the target cannot defend, whatever the spell says. There is no extra
action. The caster must still have the willpower to begin the casting.

Why: a critical should pay off for a caster as it does for an attack [D62], and the saved
willpower is a reward that needs no new action or timing.

### D76. A stronger casting has a level

A casting has a level from 1 to 3 [D29]. Each level costs 2 willpower points, so 2, 4 or 6 in
all, and each level above the first adds one damage die. Level 1 rolls the spell's own dice.

The whole cost is taken whether or not the roll succeeds, except on a critical, which costs
nothing at any level. A critical doubles all the dice, the added ones included. A casting the
caster cannot pay for in full is refused: nothing is rolled or spent. An exerted re-roll is part
of the same casting and costs no more [D75].

Why: a stronger casting is one choice with a known price, and one die a level keeps the damage in
the small numbers [D19].

### D77. The placeholder mishaps

A fumbled casting causes one mishap [D29], picked by a die from a table defined as data in `data/`,
and the casting reports which. Only the roll that counts can cause one. Until the navigator writes
the real mishaps, the table has two, equally likely: the caster takes the spell's own damage dice,
not those a higher casting level adds, less armour, with no parry or dodge; and the caster gains a
condition they do not have, picked by a die. A caster with all six conditions cannot get the
second, so the die picks among the mishaps that can happen.

Why: the two entries give a fumble a cost using only what the rules core already has, and a fumble
always picks a mishap that can happen.

## Round 8: findings from the combat prototype (2026-12-29)

### D82. A parry is held, and costs durability only when it stops a hit

This entry was first recorded as D74, a number that a decision about spells had already
taken. It is D82 since 2026-12-29; D74 means the spell decision only.

The parry is up for as long as its button is held, and every hit that arrives meanwhile is
rolled against. While it is up the character cannot attack; the button must be released first.
A parry costs a point of durability only when it stops the hit. A dodge stays a timed button.
This changes D18 and D67 for the parry: it has no timing window and no recovery, and a failed
parry costs nothing.

Why: in the combat prototype a timed parry was extremely hard to hit. Holding it trades the
attack for the defence, which is a choice the player can make without fast reflexes, and paying
only for a hit that was stopped keeps the hold from wearing gear down for nothing.

## Round 9: repair (2026-12-29)

### D78. A full rest repairs every weapon and shield

A full rest repairs every weapon and shield the party holds or carries to the durability it
started with, at no cost. A dead member's gear is repaired with the rest. This settles what D71
left open for the full rest; repair in camp [D32] is still not part of the camp rest.

Why: durability only wears down by the held parry [D82], so a party needs a sure way to get it
back, and a rest in town is where the other costs of a fight are already removed.

## Round 10: carrying items (2026-12-29)

### D79. An item takes a slot, and like items stack

A character has as many item slots as their strength [D32]. An item's definition says how many of
it stack in one slot; items of the same kind share a slot up to that number. A weapon or a shield
takes one slot each and does not stack. The weapon and shield a character holds count against the
slots like any other item. An item that does not fit is refused and nothing changes, and an item
taken out frees its room. Items are Godot text resources in `data/`, as in D73; the first two are
placeholders.

Why: one count of slots is easy to read and to plan around, and counting what is in the hands
means carrying a shield is a choice with a price.

## Round 11: repair in camp (2026-12-29)

### D80. A camp rest repairs one weapon or shield

A camp rest repairs one weapon or shield of the player's choice to the durability it started
with. It needs no crafting skill for now, which changes D32. With none chosen nothing is
repaired. A dead member's gear can be chosen. A choice the party does not hold or carry
is refused, and the rest is not taken.

Why: the road needs some way to mend what a parry wears, and one item a rest keeps the choice
meaningful while repairing everything stays a reason to go to town [D78].

## Round 12: closing the combat prototype (2026-12-29)

### D81. The combat prototype's numbers are the slice's starting values

This entry was first recorded as D75, a number that a decision about castings had already
taken. It is D81 since 2026-12-29; D75 means the casting decision only.

The grey-box combat prototype is closed: the navigator played it with mouse and keyboard and
with a controller and found it good enough to build on. The values in
`prototypes/combat_arena/tuning.gd` (attack timings, the dodge window and recovery, the
death-roll timer, the save time, the fumble recovery, the camera, the soft lock-on) are what the
slice starts from. They are tuned again once there is real art and animation.

Why: capsules can show that the rules work in real time, which they did. They cannot show how a
timing feels behind an animation, so tuning them further now would be wasted.

## Round 13: the asset pipeline trial (2026-12-30)

### D83. DINOv3 is an allowed exception to the model licence list

TRELLIS.2 reads the concept image through Meta's DINOv3, which is under the DINOv3 License and
not MIT, Apache 2.0 or CC0. It is allowed as a second recorded exception to D22, for that use.
The licence was read in full on 2026-12-30 in its version of 19 August 2025; the reading is in
`research/ai-asset-licences.md`. It is read again if Meta changes it.

Why: it permits commercial use and claims nothing over what is made with the model, and the
game never distributes the model. What it adds over the allowed licences (Meta may change or
end it, an indemnity, no transfer) bears on the model and not on meshes already made, and the
encoder can be replaced if the terms turn worse.

## Round 14: the first enemy that strikes back (2026-12-30)

### D84. A critical stops a humanoid enemy's warned blow

A humanoid enemy draws back before it strikes [D17]. An ordinary hit on it then does not stop the
blow. A critical does: the blow never comes, and the enemy reels, is pushed back and does nothing
for a moment (0.9 seconds to start with). A blow that lands in the very moment of the critical
still counts. At any other time a critical only does what it did before [D62].

Why: if any hit stopped a blow, holding attack would be the best defence; a blow that nothing can
stop was recommended and not chosen. Monsters' telegraphed attacks are not covered by this.

## Round 15: closing the asset pipeline trial (2026-12-30)

### D85. The asset pipeline trial is closed, and its pipeline is the slice's starting one

The asset pipeline trial is closed. Every step from prompt to an animated, locked asset in Godot
ran on the development machine for one humanoid; the monster and the prop went as far as
clean-up and the lock. The steps as they were run are what the slice starts from;
they are written in `asset-pipeline.md`. This changes the details of D53:

- A generated mesh is first made into one closed surface, then reduced and given a baked colour
  texture. The weights are computed on that mesh itself, with no separate proxy.
- Joints are found from the mesh's shape. Pose estimation is not used.
- The shared animation library is the Quaternius Universal Animation Library (CC0), starting
  with its free tier.
- The pipeline stays in Harrowgate's `tools/` [D58]. It is not yet proven enough to move into
  Content Studio.

The five-mesh rigging test that D51 asked for was not run: one humanoid was rigged, and no
other body type. The rigging pass rate is therefore not known, and the rented-GPU fallback in
D53 stays. The test is made on the slice's first real characters instead.

Why: the trial's question was whether the chain works at all on this machine with allowed
licences, and it does. How often it works, and how it looks in the game's own style, can only
be learnt on characters that are meant to be kept, and trial art would be made twice.

### D86. The Blender scripts are under GPL version 3 or later

The scripts in `tools/blender/` are licensed under the GNU General Public License, version 3 or
later. D55 said GPL without a version. The licence text is `tools/blender/LICENSE`, and each
script names the licence in its first lines.

Why: it is the licence Blender itself is distributed under, so scripts written against its
Python interface are compatible with it whatever a later Blender version does.

## Round 16: the first monster (2026-12-30)

### D87. A critical stops a monster's warned blow too

A monster's telegraphed attack [D17] is stopped as a humanoid enemy's drawn-back blow is [D84]:
only a critical does it. The mark goes, and the monster reels, is pushed back and does nothing for
a moment (1.3 seconds to start with). Any other hit does its damage and the attack goes on. A blow
that lands in the very moment of the critical still counts. D84 had left monsters out.

The blow also hurts only the hero: another enemy standing in the marked area is not touched.

Why: a blow that nothing stops would make a critical feel weaker against a monster, and one that
any hit stops would make standing still and striking the best defence. A blow that also hurt
other enemies would let a clever player leave the fight to the monster.

## Round 17: the first defences (2026-12-30)

### D88. The parry covers the front half

A held parry is rolled only against a hit from the front half: 90 degrees to either side of the
way the character faces when the blow lands. A hit from behind is not rolled against, costs no
durability and lands as if there were no parry. This narrows D82, which said every arriving hit is
rolled against. A dodge covers every side.

Why: a parry that covered every side would be stronger, with no need to turn, and one that covered
only straight ahead would be the hardest to use.

## Round 18: who says a change works (2026-12-30)

### D89. The verifier records a pass herself when nothing needs a person

The verifier plays each merged change in the running game. When every agreed check passed and
nothing needs a person, she records the pass without asking the navigator. Fails, checks she could
not make, proposed follow-ups, and how something sounds, feels, looks as art or reads as text stay
the navigator's. Real key events are sent to the game in the background; mouse and gamepad input is
sent from inside it, because neither reaches a background window.

*Why:* the navigator's time goes to what only a person can judge, and finished work is still
looked at.

## Round 19: proving the 3D pipeline (2026-12-30)

### D90. The 3D pipeline is proven in Harrowgate before it moves to Content Studio

The pipeline is proven first, in Harrowgate's `tools/`, and its move into Content Studio [D58]
starts only after that. It counts as proven when:

- at least nine of twelve humanoids (a plain, a robed, a bulky and a slight one, three seeds
  each) are rigged and animated with no manual step, and the navigator accepts how they look in
  the scene; below that the rented-GPU fallback [D53] is tried first;
- at least four of five different props come out usable on the first or second seed;
- the navigator has approved a way to get the look in D14 from the image model, and it is
  written in `asset-pipeline.md`;
- all of it was made by the batch command, none by hand-run steps.

When it moves, the scripts move with it into the studio and Harrowgate keeps the lock check. In
the studio a mesh's concept image is a stage inside the mesh with its own take, not an image the
game lists. The record of the proving is `prototypes/asset-pipeline-proving.md`.

Why: D85 closed the trial on one humanoid. Building the studio's part around a pipeline that
may still change shape, or may need a rented GPU, would mean building it twice.

## Round 20: the mesh's colour (2026-12-30)

### D91. A generated mesh's colour is matched to its picture

The pipeline D85 made the starting one gets a step: straight after the mesh step, the
brightness of the mesh's colour is moved onto the brightness of the concept picture it was made
from. A point keeps its hue, with one exception: where scaling its colours alike would take
one of them past full, the point is paled towards grey just enough to fit, so its brightness
holds and its hue weakens (about 5% of the first figure's surface). It runs for every asset,
and the lock entry records it.

Why: the mesh model paints some subjects about ten times too dark, with the detail kept, and
nothing can be judged on a black figure. The picture is what was looked at and approved, so
the picture is what the mesh is held to. What was tried and what the step cannot do are in
`prototypes/asset-pipeline-proving.md`. Whether the picture's ink outlines should count is a
question of the look and waits for the style step [D90].

## Round 21: the marked blow (2026-12-30)

### D92. A monster's telegraphed attack cannot be parried

A monster's telegraphed attack can be dodged or walked away from. A held parry does nothing against
it: no parry is rolled and nothing wears. This replaces "or parries" in D17 for monsters. Whether a
boss's telegraphed attack can be parried is decided when there is a boss.

Why: the mark on the ground is a threat the player has to move away from.

## Round 22: what the proving has settled so far (2026-12-30)

### D93. The concept picture is described as a 3D render, for now

A concept picture is asked for in these words, after the words for the subject:

> Reference render of a hand-painted 3D game model, matte clay-like surfaces, chunky simplified
> forms, large simple shapes, lineless, soft ambient light, no cast shadow.

This is the working wording. The navigator keeps it for now and may come back to it; it is not
yet the approval of the look that D90 asks for, so that condition stays open.

Why: the trial's pictures came out as inked cartoons with outlines, whatever the prompt said.
This wording removes the outlines, and its simple painted shapes survive the mesh step, the
clean-up and the rig. It was judged on one barrel and one guard. Two faults remain: a pale
ground shadow passes the cut-out and becomes a slab under the feet, and the guard's arms came
out straight, not halfway down as asked.

### D94. A mesh has a 512-pixel texture, and a humanoid or a creature 6,000 triangles

A finished mesh's colour texture is 512 pixels square, for every kind of asset. A humanoid or a
creature has 6,000 triangles, made by the clean-up and not by reducing a finished mesh. A prop's
count is not decided and stays at the trial's 3,000. This replaces the trial's 1,024 pixels and
12,000 triangles, which nothing had made a budget.

Why: from the game's camera a humanoid is 76 pixels tall. Nothing in a 1,024 texture is seen,
and Godot already draws a 12,000-triangle figure as 6,000 from there. The measurements are step
8 of `prototypes/asset-pipeline-proving.md`. Nothing was measured on a Steam Deck. Two things
there are not settled: the dark specks that the lighter copies Godot makes of a mesh can show,
and whether Godot reduces a 6,000-triangle mesh further.

### D95. Part of the darkness D91 mends is the Mac port's, not the model's

D91's step stays as it is. Its reason is corrected: the mesh model run as its authors publish
it paints the styled guard's picture about three times as light as the Mac port does (twice in
red, four times in blue), so the port causes part of the darkness. The model itself gets hues
wrong, which D91's step does not correct. On that guard a quarter of the surface was paled,
against about 5% on the first, so "a point keeps its hue" holds less well there.

Why: D91 blamed the model alone, on what was known that morning. The comparison is under step 6
of `prototypes/asset-pipeline-proving.md`. It was made on the styled guard; how the darkness of
the first guard divides is not known. The port's fault was not looked for further.

## Round 23: the mesh's colours from its picture (2026-12-30)

### D96. A generated mesh takes its colours from its picture

This replaces D91's step. Straight after the mesh step, the mesh is lined up with the concept
picture it was made from, and the picture's colours are carried over to its texture: each
colour the mesh model painted is replaced by the colour the picture shows in its place. A side
the picture never shows gets its colours from like-coloured places that were shown. The
picture's details are not painted onto the mesh. It runs for every asset, and the lock entry
records it. A mesh that does not line up with its picture is refused; D91's matching is not
kept as a second way.

Why: D91's step moves brightness only, and the mesh model gets hues wrong [D95]. The picture is
what was approved, so its colours are the right ones. On the styled guard the surface's median
colour went from a dark brown to within 13 of 255 of the picture's olive and khaki. Painting
the picture straight onto the sides it shows was tried too and declined: it added nothing that
could be seen, and it smears when the line-up is a little off. One way to colour is simpler than
two, and a mesh that does not line up is better looked at than coloured by guess. The
measurements and the limits are under step 6 of `prototypes/asset-pipeline-proving.md`.

## Round 24: the pipeline is proven (2026-12-31)

### D97. The 3D pipeline is proven, and its move into Content Studio starts

The navigator accepts the results of the proving plan, and the pipeline counts as proven [D90].
Its move into Content Studio [D58] starts. This replaces the hold in D85.

- Humanoids: the twelve are accepted as they look in the scene, the ones with faults
  included. Nine rigged with no manual step as the script was, and all twelve after it learnt
  a robe to the ankles. The rented-GPU fallback [D53] was not needed.
- Props: the five are accepted as meeting four of five.
- The look: the wording of D93 is approved as the way to get the look in D14. It is no longer
  "for now".
- Everything was made by the batch command.

Why: the conditions of D90 were the navigator's to judge. The pose sheets and pictures from the
game's camera were what was put before the navigator, who accepted all of it in one answer. The
faults that were accepted are written in
steps 3 to 5 of `prototypes/asset-pipeline-proving.md`: robes that tear in the stress poses,
arms that run into a bulky body, one bad arm, and props none of which is without a fault. Two
tools were changed while proving, the rig for a robe and the solid step for a mesh with no
underside. What is still open is in `open-questions.md` and moves with the pipeline.

### D98. A prop has 1,500 triangles and no normal map

A prop is made with 1,500 triangles, and no asset gets a baked normal map. This settles the
count D94 left open, and the open question of the normal map.

Why: step 8 of `prototypes/asset-pipeline-proving.md` recommends both from what is seen at the
game's camera. It was measured on copies of the trial's chest and barrel reduced after the clean-up; no prop
has been through the pipeline at 1,500. The five props of step 5 were made at 3,000.

### D99. The side of a prop its picture does not show is handled per asset

When the mesh model guesses wrongly at a side the picture does not show, the asset is turned
so that the side faces away from the camera, or made again with another seed. The pipeline
gets no step for it.

Why: at the game's distance the hollow end of the test chests did not show as a fault, and the
camera is fixed [D14]. The navigator was asked what to do about such a side without being given
a recommendation, and answered "go with your recommendations" for everything open at once. This
entry is what the session that ran the proving then recommended, so it was not put to the
navigator by itself. Neither remedy has been tried.

## Round 18: meshes move into Content Studio (2027-01-01)

### D100. Meshes are made only in Content Studio

The move of D58 is done for meshes. The pipeline's scripts that Content Studio took over are
removed from `tools/`: the batch command, the cut-out, the mesh wrapper, the colour and solid
steps, and the Blender scripts for clean-up, views and the humanoid rig. A mesh is made on the
studio's Meshes page. What the game keeps is its own side: the list of meshes it wants, the
refresh command, the bone map written at import, and the asset lock check. The quadruped
experiment (`tools/blender/rig_quadruped.py` and `sheet.py`) did not move and stays, so D55 and
D86 still apply to it.

Why: a prop and a humanoid made in the studio stand in the game, so the scripts here were a
second way to do the same thing, no longer the one kept up, and their description was out of
date. The trial and proving documents name them as they were; git history has the files.

