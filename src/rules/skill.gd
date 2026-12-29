class_name Skill
extends RefCounted
## One skill as one combatant holds it: the attribute it is based on and how good the combatant is.

var attribute: Combatant.Attribute
var value: int


func _init(based_on: Combatant.Attribute, skill_value: int) -> void:
	attribute = based_on
	value = skill_value
