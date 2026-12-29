extends GutTest
## Every definition under data/ loads and builds something playable. Godot drops a misspelt
## property without a word, leaving its default, so building alone would not catch a broken entry.


func test_every_definition_under_data_builds() -> void:
	var paths: PackedStringArray = _resources_under("res://data")
	assert_gt(paths.size(), 0)
	for path: String in paths:
		var definition: Resource = load(path)
		if definition is WeaponDefinition:
			_check_weapon((definition as WeaponDefinition).build(), path)
		elif definition is ShieldDefinition:
			assert_gt((definition as ShieldDefinition).build().durability, 0, path)
		elif definition is CombatantDefinition:
			_check_combatant(definition as CombatantDefinition, path)
		else:
			fail_test("%s is not a definition this test knows" % path)


func _check_weapon(weapon: Weapon, path: String) -> void:
	assert_ne(weapon.skill, &"", path)
	assert_gt(weapon.damage_count, 0, path)
	assert_gt(weapon.damage_sides, 0, path)
	assert_gt(weapon.durability, 0, path)


func _check_combatant(definition: CombatantDefinition, path: String) -> void:
	var combatant: Combatant = definition.build()
	assert_gt(combatant.max_hit_points, 0, path)
	assert_gte(combatant.armour, 0, path)
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		assert_gt(combatant.attributes[attribute], 0, path)
	for skill: StringName in combatant.skills:
		assert_gt(combatant.skill_value(skill), 0, "%s: %s" % [path, skill])
	var dice: Array[int] = [definition.damage_count, definition.damage_sides]
	if combatant.weapon == null:
		assert_true(dice[0] > 0 and dice[1] > 0, "%s: no weapon and no damage dice" % path)
		return
	assert_eq(dice, [0, 0], "%s: both a weapon and damage dice" % path)
	_check_weapon(combatant.weapon, path)
	assert_has(combatant.skills, combatant.weapon.skill, path)
	if combatant.shield != null:
		assert_gt(combatant.shield.durability, 0, path)


func _resources_under(folder: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			paths.append(folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		paths.append_array(_resources_under(folder.path_join(child)))
	return paths
