class_name Combatant
extends RefCounted
## One fighter: a hero, a companion, an enemy or a monster.

enum Attribute { STRENGTH, CONSTITUTION, AGILITY, INTELLIGENCE, WILLPOWER, CHARISMA }

## The skill a dodge rolls against.
const EVADE: StringName = &"evade"
## How many death rolls must succeed to live, or fail to die.
const DEATH_ROLLS_NEEDED: int = 3

var max_hit_points: int
var hit_points: int
## Spent on spells and heroic abilities. Only resting brings them back.
var willpower_points: int
## Death rolls counted since the combatant fell; both are 0 again once it is back up.
var death_successes: int
var death_failures: int
## Taken off the damage of every hit.
var armour: int
var attributes: Dictionary[Attribute, int]
var skills: Dictionary[StringName, Skill]
## What the combatant carries, the weapon and shield held included.
var inventory: Inventory
## The one held, kept in the inventory.
var weapon: Weapon:
	get:
		return inventory.weapon
	set(value):
		inventory.weapon = value
## Null when no shield is carried.
var shield: Shield:
	get:
		return inventory.shield
	set(value):
		inventory.shield = value

## The attributes whose condition the combatant has.
var _conditions: Dictionary[Attribute, bool] = {}
## The skills rolled since the last full rest, in the order first rolled.
var _rolled_skills: Dictionary[StringName, bool] = {}


## Starts at full hit points and willpower points. The two tables are copied.
func _init(
	starting_hit_points: int,
	armour_value: int,
	attribute_values: Dictionary[Attribute, int],
	skill_values: Dictionary[StringName, Skill],
	held_weapon: Weapon,
	held_shield: Shield = null
) -> void:
	assert(attribute_values.size() == Attribute.size(), "All six attributes need a value.")
	max_hit_points = starting_hit_points
	hit_points = starting_hit_points
	armour = armour_value
	attributes = attribute_values.duplicate()
	willpower_points = attributes[Attribute.WILLPOWER]
	skills = skill_values.duplicate()
	inventory = Inventory.new(attributes[Attribute.STRENGTH], held_weapon, held_shield)


func skill_value(skill: StringName) -> int:
	return _skill(skill).value


func skill_attribute(skill: StringName) -> Attribute:
	return _skill(skill).attribute


## Remembers that [param skill] was rolled, for the next improvement check.
func note_skill_rolled(skill: StringName) -> void:
	_rolled_skills[skill] = true


## One d20 for each skill rolled since the last call: a roll above the skill's value raises it by
## 1, never past [constant Skill.HIGHEST_VALUE]. Conditions do not touch it. For the full rest to
## call.
func check_for_improvement(dice: Dice) -> Array[ImprovementCheck]:
	var checks: Array[ImprovementCheck] = []
	for skill: StringName in _rolled_skills:
		var held: Skill = _skill(skill)
		var face: int = dice.roll(20)
		var rose: bool = face > held.value and held.value < Skill.HIGHEST_VALUE
		if rose:
			# A new Skill: the old one may be shared with another combatant's table.
			skills[skill] = Skill.new(held.attribute, held.value + 1)
		checks.append(ImprovementCheck.new(self, skill, face, rose))
	_rolled_skills.clear()
	return checks


## A condition is named by the attribute whose skills it worsens.
func has_condition(attribute: Attribute) -> bool:
	return _conditions.has(attribute)


func gain_condition(attribute: Attribute) -> void:
	assert(not has_condition(attribute), "The combatant already has that condition.")
	_conditions[attribute] = true


func heal_conditions() -> void:
	_conditions.clear()


## Exerting costs a condition, so one with all of them has nothing left to pay with.
func can_exert() -> bool:
	return _conditions.size() < Attribute.size()


## Takes one hit of [param damage], less armour, and returns the hit points lost.
func take_damage(damage: int) -> int:
	var lost: int = clampi(damage - armour, 0, hit_points)
	hit_points -= lost
	return lost


## Takes [param points] from the willpower points. A combatant with fewer keeps what it has, and
## the answer is false.
func spend_willpower(points: int) -> bool:
	assert(points >= 0, "A spend cannot give willpower points back.")
	if points > willpower_points:
		return false
	willpower_points -= points
	return true


## Gives back [param points] willpower points, never above the willpower attribute.
func restore_willpower(points: int) -> void:
	assert(points >= 0, "Restoring cannot take willpower points away.")
	willpower_points = mini(willpower_points + points, attributes[Attribute.WILLPOWER])


## Back to full hit points and willpower points, which also ends dying. Conditions stay. The
## dead are beyond it.
func recover_fully() -> void:
	assert(not is_dead(), "The dead do not recover.")
	if is_dying():
		_revive()
	hit_points = max_hit_points
	willpower_points = attributes[Attribute.WILLPOWER]


func is_dying() -> bool:
	return hit_points == 0 and not is_dead()


func is_dead() -> bool:
	return death_failures == DEATH_ROLLS_NEEDED


## One death roll, against constitution. A critical counts two successes and a fumble two
## failures. When to roll is the caller's to decide.
func death_roll(dice: Dice) -> SkillCheck.Outcome:
	assert(is_dying(), "Only a dying combatant makes death rolls.")
	var outcome: SkillCheck.Outcome = SkillCheck.roll(attributes[Attribute.CONSTITUTION], dice)
	match outcome:
		SkillCheck.Outcome.CRITICAL:
			death_successes += 2
		SkillCheck.Outcome.SUCCESS:
			death_successes += 1
		SkillCheck.Outcome.FAILURE:
			death_failures += 1
		SkillCheck.Outcome.FUMBLE:
			death_failures += 2
	death_failures = mini(death_failures, DEATH_ROLLS_NEEDED)
	if death_successes >= DEATH_ROLLS_NEEDED:
		_revive()
	return outcome


## Ends dying without a roll. Whether an ally earned the save is the caller's to judge.
func save_by_ally() -> void:
	assert(is_dying(), "Only a dying combatant can be saved.")
	_revive()


func _skill(skill: StringName) -> Skill:
	assert(skills.has(skill), "No value for the skill %s." % skill)
	return skills[skill]


func _revive() -> void:
	hit_points = 1
	death_successes = 0
	death_failures = 0
