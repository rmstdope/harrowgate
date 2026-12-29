class_name Spell
extends RefCounted
## A spell as the rules core casts it. Nothing about it changes by being cast.

## The school skill a casting rolls against.
var skill: StringName
## Paid once for each level of a casting.
var willpower_cost_per_level: int
var damage_count: int
var damage_sides: int
## Whether the target may parry or dodge the hit.
var can_be_defended: bool


func _init(
	school_skill: StringName,
	cost_per_level: int,
	dice_count: int,
	dice_sides: int,
	defendable: bool
) -> void:
	skill = school_skill
	willpower_cost_per_level = cost_per_level
	damage_count = dice_count
	damage_sides = dice_sides
	can_be_defended = defendable
