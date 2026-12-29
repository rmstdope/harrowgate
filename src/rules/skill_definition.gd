class_name SkillDefinition
extends Resource
## One skill as content describes it, under its name in a [CombatantDefinition].

## The attribute the skill is based on.
@export var attribute: Combatant.Attribute
@export var value: int


func build() -> Skill:
	return Skill.new(attribute, value)
