class_name Item
extends RefCounted
## One thing a character can carry [D79]. A stack of several is several items with one id.

## Items with the same id stack together.
var id: StringName
## How many items with this id go in one slot. 1 does not stack.
var stack_size: int


func _init(item_id: StringName = &"", items_per_slot: int = 1) -> void:
	assert(items_per_slot > 0, "A slot holds at least one of an item.")
	id = item_id
	stack_size = items_per_slot
