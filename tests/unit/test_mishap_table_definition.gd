extends GutTest


func test_building_gives_a_table_with_the_defined_entries() -> void:
	var definition: MishapTableDefinition = MishapTableDefinition.new()
	definition.entries = [Mishap.Kind.CONDITION]
	assert_eq(definition.build().entries, [Mishap.Kind.CONDITION])


func test_the_placeholder_mishaps() -> void:
	var definition: MishapTableDefinition = load("res://data/mishaps/placeholder_mishaps.tres")
	assert_eq(definition.build().entries, [Mishap.Kind.SPELL_DAMAGE, Mishap.Kind.CONDITION])
