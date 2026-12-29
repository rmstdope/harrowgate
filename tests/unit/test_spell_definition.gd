extends GutTest

const SCHOOL: StringName = &"placeholder_school"


func test_building_gives_a_spell_with_the_defined_values() -> void:
	var spell: Spell = _definition().build()
	assert_eq(spell.skill, SCHOOL)
	assert_eq(spell.willpower_cost_per_level, 3)
	assert_eq(spell.damage_count, 2)
	assert_eq(spell.damage_sides, 4)
	assert_false(spell.can_be_defended)


func test_a_spell_may_be_one_that_can_be_defended() -> void:
	var definition: SpellDefinition = _definition()
	definition.can_be_defended = true
	assert_true(definition.build().can_be_defended)


func test_the_placeholder_spell() -> void:
	var definition: SpellDefinition = load("res://data/spells/placeholder_spell.tres")
	var spell: Spell = definition.build()
	assert_eq(spell.skill, SCHOOL)
	assert_eq(spell.willpower_cost_per_level, 2)
	assert_eq([spell.damage_count, spell.damage_sides], [1, 6])
	assert_true(spell.can_be_defended)


func _definition() -> SpellDefinition:
	var definition: SpellDefinition = SpellDefinition.new()
	definition.skill = SCHOOL
	definition.willpower_cost_per_level = 3
	definition.damage_count = 2
	definition.damage_sides = 4
	definition.can_be_defended = false
	return definition
