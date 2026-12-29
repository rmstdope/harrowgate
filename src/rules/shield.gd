class_name Shield
extends Item
## A shield as one combatant holds it. Its durability wears, so two combatants never share one.

var durability: int

var _starting_durability: int


func _init(starting_durability: int) -> void:
	super()
	durability = starting_durability
	_starting_durability = starting_durability


## Back to the durability the shield started with.
func repair() -> void:
	durability = _starting_durability
