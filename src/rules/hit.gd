class_name Hit
extends RefCounted
## A hit that has landed but not yet hurt. It takes its hit points when it is applied, unless a
## defence stopped it first.

var target: Combatant
## The damage rolled, before armour.
var damage: int
var can_be_defended: bool
## The hit points the target lost. Zero until the hit is applied, and for a stopped hit.
var damage_taken: int = 0

## Set once the hit has been applied or stopped, after which it takes nothing more.
var _settled: bool = false
var _defence_rolled: bool = false


func _init(hit_target: Combatant, rolled_damage: int, defendable: bool) -> void:
	target = hit_target
	damage = rolled_damage
	can_be_defended = defendable


## A hit takes one parry or dodge at most, and only before it has been applied.
func is_open_to_defence() -> bool:
	return can_be_defended and not _defence_rolled and not _settled


func note_defence() -> void:
	_defence_rolled = true


func stop() -> void:
	_settled = true


## Gives the target the damage, less armour, and returns the hit points lost. Only the first call
## does anything, and none does once the hit is stopped.
func apply() -> int:
	if not _settled:
		_settled = true
		damage_taken = target.take_damage(damage)
	return damage_taken
