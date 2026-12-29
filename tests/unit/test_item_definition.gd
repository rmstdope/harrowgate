extends GutTest


func test_building_gives_an_item_with_the_defined_values() -> void:
	var item: Item = _definition().build()
	assert_eq(item.id, &"placeholder_thing")
	assert_eq(item.stack_size, 4)


func test_each_build_is_a_new_item() -> void:
	var definition: ItemDefinition = _definition()
	assert_ne(definition.build(), definition.build())


func test_a_definition_that_names_no_stack_size_does_not_stack() -> void:
	assert_eq(ItemDefinition.new().build().stack_size, 1)


func _definition() -> ItemDefinition:
	var definition: ItemDefinition = ItemDefinition.new()
	definition.id = &"placeholder_thing"
	definition.stack_size = 4
	return definition
