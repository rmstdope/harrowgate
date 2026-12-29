class_name CombatantDefinition
extends Resource
## A hero, companion, enemy or monster as content describes it [D73]. Each build is a new
## combatant with its own weapon and shield.

@export var max_hit_points: int
## Taken off the damage of every hit.
@export var armour: int

@export_group("Attributes")
@export var strength: int
@export var constitution: int
@export var agility: int
@export var intelligence: int
@export var willpower: int
@export var charisma: int

@export_group("Skills and gear")
## By the skill's name.
@export var skills: Dictionary[StringName, SkillDefinition] = {}
## Null for a monster, whose attack lands without a roll.
@export var weapon: WeaponDefinition
## Null when no shield is carried.
@export var shield: ShieldDefinition

## The damage dice of a monster's telegraphed attack. Both are 0 when there is a weapon.
@export_group("Telegraphed attack")
@export var damage_count: int
@export var damage_sides: int


func build() -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {
		Combatant.Attribute.STRENGTH: strength,
		Combatant.Attribute.CONSTITUTION: constitution,
		Combatant.Attribute.AGILITY: agility,
		Combatant.Attribute.INTELLIGENCE: intelligence,
		Combatant.Attribute.WILLPOWER: willpower,
		Combatant.Attribute.CHARISMA: charisma,
	}
	var built_skills: Dictionary[StringName, Skill] = {}
	for skill: StringName in skills:
		built_skills[skill] = skills[skill].build()
	return Combatant.new(
		max_hit_points,
		armour,
		attributes,
		built_skills,
		weapon.build() if weapon != null else null,
		shield.build() if shield != null else null
	)
