class_name SpellDefinition
extends Resource
## A spell as content describes it [D73].

## The school skill a casting rolls against.
@export var skill: StringName
## Paid once for each level of a casting.
@export var willpower_cost_per_level: int
@export var damage_count: int
@export var damage_sides: int
## Whether the target may parry or dodge the hit [D74]. A file that leaves it out says no.
@export var can_be_defended: bool


func build() -> Spell:
	return Spell.new(skill, willpower_cost_per_level, damage_count, damage_sides, can_be_defended)
