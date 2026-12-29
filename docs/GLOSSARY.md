# Glossary

The project's own terms. Use these words, with these meanings, in docs and code.

| Term           | Meaning                                                                              |
| -------------- | ------------------------------------------------------------------------------------ |
| Hero           | The party member the player controls directly.                                       |
| Companion      | A party member controlled by AI in single-player, or by another player in co-op.     |
| Party          | The hero and up to three companions.                                                 |
| World map      | The mode in which the party travels a node graph between POIs.                       |
| POI            | Point of interest: a node on the world map that can be entered, such as a town or dungeon. |
| Route          | A connection between two POIs. Travelling it costs time and supplies.                |
| Location       | The 3D isometric mode played inside a POI.                                           |
| Rules core     | The node-free, deterministic code that resolves all game rules.                      |
| Humanoid enemy | An enemy that rolls to hit against a skill, as heroes do.                            |
| Monster        | An enemy whose attacks are telegraphed and hit unless avoided.                       |
| Telegraph      | The visible warning before a monster attack lands.                                   |
| Critical       | A rolled 1. On an attack: double damage dice, and no parry or dodge against it. On a casting: the same, and no willpower cost.      |
| Casting level  | How strong a casting is, 1 to 3: each level costs willpower, and each above the first adds a die.                                   |
| Fumble         | A rolled 20. On an attack: a long recovery.                                          |
| Death roll     | A roll against constitution made by a dying character.                               |
| Dying          | The state at zero hit points, resolved by death rolls.                               |
| Rest point     | Where the party last rested, and where it returns after a wipe.                      |
| Exert          | Holding a button so that failed rolls are re-rolled, each re-roll costing a condition. |
| Condition      | One of six debuffs, one per attribute, lasting until rested off.                     |
| Slot           | Room for one item, or one stack of an item that stacks. A character has as many as their strength. |
| Mishap         | What a fumbled casting does to the caster.                                           |
| Breather       | The shortest rest: seconds long, restores a little willpower.                        |
| Camp rest      | A rest at a marked safe spot or on the road; costs supplies.                         |
| Full rest      | A rest in town; restores everything and triggers skill improvement.                  |
| Supplies       | The party's single counter spent on travel and camp rests.                           |
| Origin         | The people a hero comes from; gives one innate ability.                              |
| Profession     | A hero's starting package of skills, gear and one heroic ability.                    |
| Heroic ability | A special ability paid for with willpower points.                                    |
| Adventure      | A self-contained bundle of POIs, events, quests and a conclusion. A Content Studio part. |
| Content Studio | Henrik's tool that makes narration, music, images, sound effects and scene mixes.    |
| Concept sheet  | A Content Studio image of one character, creature or prop that feeds the mesh step.  |
| Lock           | A provenance record of what a chosen asset was made from (model, seed, inputs).      |
| Manifest       | A Content Studio file the game reads, listing the chosen clips of one kind.          |
| Vertical slice | The first milestone: a 20 to 30 minute playable sample of the whole game.            |
