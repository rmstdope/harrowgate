extends GutTest


func test_building_gives_a_weapon_with_the_defined_values() -> void:
	var weapon: Weapon = _definition().build()
	assert_eq(weapon.skill, &"placeholder_swords")
	assert_eq(weapon.damage_count, 2)
	assert_eq(weapon.damage_sides, 6)
	assert_eq(weapon.durability, 9)


func test_each_built_weapon_wears_on_its_own() -> void:
	var definition: WeaponDefinition = _definition()
	var first: Weapon = definition.build()
	var second: Weapon = definition.build()
	first.durability -= 1
	assert_eq(second.durability, 9)
	assert_eq(definition.durability, 9)


func _definition() -> WeaponDefinition:
	var definition: WeaponDefinition = WeaponDefinition.new()
	definition.skill = &"placeholder_swords"
	definition.damage_count = 2
	definition.damage_sides = 6
	definition.durability = 9
	return definition


func test_the_placeholder_hero_weapon_is_1d8_with_durability_12() -> void:
	var weapon: Weapon = _load_and_build("res://data/weapons/placeholder_hero_weapon.tres")
	assert_eq(weapon.skill, &"weapon")
	assert_eq(weapon.damage_count, 1)
	assert_eq(weapon.damage_sides, 8)
	assert_eq(weapon.durability, 12)


func test_the_placeholder_humanoid_weapon_is_1d6() -> void:
	var weapon: Weapon = _load_and_build("res://data/weapons/placeholder_humanoid_weapon.tres")
	assert_eq(weapon.skill, &"weapon")
	assert_eq(weapon.damage_count, 1)
	assert_eq(weapon.damage_sides, 6)
	assert_eq(weapon.durability, 1)


func _load_and_build(path: String) -> Weapon:
	var definition: WeaponDefinition = load(path)
	return definition.build()
