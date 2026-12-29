class_name ImprovementCheck
extends RefCounted
## One improvement check at a full rest, as the rest reports it.

## Whose skill was checked.
var combatant: Combatant
var skill: StringName
## What the d20 showed.
var face: int
## Whether the skill went up by 1.
var rose: bool


func _init(
	checked_combatant: Combatant, checked_skill: StringName, rolled_face: int, did_rise: bool
) -> void:
	combatant = checked_combatant
	skill = checked_skill
	face = rolled_face
	rose = did_rise
