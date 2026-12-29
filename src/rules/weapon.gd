class_name Weapon
extends Item
## A weapon as one combatant holds it. Its durability wears, so two combatants never share one.

## The skill that attacks and parries with this weapon roll against.
var skill: StringName
var damage_count: int
var damage_sides: int
var durability: int

var _starting_durability: int


func _init(
	weapon_skill: StringName, dice_count: int, dice_sides: int, starting_durability: int
) -> void:
	super()
	skill = weapon_skill
	damage_count = dice_count
	damage_sides = dice_sides
	durability = starting_durability
	_starting_durability = starting_durability


## Back to the durability the weapon started with.
func repair() -> void:
	durability = _starting_durability
