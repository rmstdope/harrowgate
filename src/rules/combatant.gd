class_name Combatant
extends RefCounted
## One fighter: a hero, a companion, an enemy or a monster.

enum Attribute { STRENGTH, CONSTITUTION, AGILITY, INTELLIGENCE, WILLPOWER, CHARISMA }

## The skill a dodge rolls against.
const EVADE: StringName = &"evade"

var max_hit_points: int
var hit_points: int
## Taken off the damage of every hit.
var armour: int
var attributes: Dictionary[Attribute, int]
var skills: Dictionary[StringName, int]
var weapon: Weapon
## Null when no shield is carried.
var shield: Shield


## Starts at full hit points. The two tables are copied.
func _init(
	starting_hit_points: int,
	armour_value: int,
	attribute_values: Dictionary[Attribute, int],
	skill_values: Dictionary[StringName, int],
	held_weapon: Weapon,
	held_shield: Shield = null
) -> void:
	assert(attribute_values.size() == Attribute.size(), "All six attributes need a value.")
	max_hit_points = starting_hit_points
	hit_points = starting_hit_points
	armour = armour_value
	attributes = attribute_values.duplicate()
	skills = skill_values.duplicate()
	weapon = held_weapon
	shield = held_shield


func skill_value(skill: StringName) -> int:
	assert(skills.has(skill), "No value for the skill %s." % skill)
	return skills[skill]


## Takes one hit of [param damage], less armour, and returns the hit points lost.
func take_damage(damage: int) -> int:
	var lost: int = clampi(damage - armour, 0, hit_points)
	hit_points -= lost
	return lost


func is_dying() -> bool:
	return hit_points == 0
