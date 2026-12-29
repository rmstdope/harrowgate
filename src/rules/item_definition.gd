class_name ItemDefinition
extends Resource
## An item as content describes it [D73]. Each build is one new item.

## Items with the same id stack together.
@export var id: StringName
## How many of it go in one slot. 1 does not stack.
@export var stack_size: int = 1


func build() -> Item:
	return Item.new(id, stack_size)
