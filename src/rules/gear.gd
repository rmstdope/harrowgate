class_name Gear
extends RefCounted
## A weapon or a shield: what parrying wears down and a rest repairs.

var durability: int

var _starting_durability: int


func _init(starting_durability: int) -> void:
	durability = starting_durability
	_starting_durability = starting_durability


## Back to the durability it started with.
func repair() -> void:
	durability = _starting_durability
