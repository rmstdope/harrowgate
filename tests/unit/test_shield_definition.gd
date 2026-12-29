extends GutTest


func test_building_gives_a_shield_with_the_defined_durability() -> void:
	assert_eq(_definition().build().durability, 15)


func test_each_built_shield_wears_on_its_own() -> void:
	var definition: ShieldDefinition = _definition()
	var first: Shield = definition.build()
	var second: Shield = definition.build()
	first.durability -= 1
	assert_eq(second.durability, 15)
	assert_eq(definition.durability, 15)


func _definition() -> ShieldDefinition:
	var definition: ShieldDefinition = ShieldDefinition.new()
	definition.durability = 15
	return definition
