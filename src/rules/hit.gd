class_name Hit
extends RefCounted
## A hit that has landed but not yet hurt. It is applied unless a defence stops it, so a defence
## stops it by never applying it.

var target: Combatant
## The damage rolled, before armour.
var damage: int
var can_be_defended: bool
## The hit points the target lost. Zero until the hit is applied.
var damage_taken: int = 0

var _applied: bool = false


func _init(hit_target: Combatant, rolled_damage: int, defendable: bool) -> void:
	target = hit_target
	damage = rolled_damage
	can_be_defended = defendable


## Gives the target the damage, less armour, and returns the hit points lost. Only the first call
## does anything.
func apply() -> int:
	if not _applied:
		_applied = true
		damage_taken = target.take_damage(damage)
	return damage_taken
