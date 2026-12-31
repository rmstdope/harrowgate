extends GutTest
## Every definition under data/ loads and builds something playable, or is a good mesh entry.
## Godot drops a misspelt property without a word, leaving its default, so building alone would
## not catch a broken entry: the names written in each file are checked too. A misspelt skill name
## is not caught.


func test_every_definition_under_data_builds() -> void:
	var paths: PackedStringArray = _resources_under("res://data")
	assert_gt(paths.size(), 0)
	var known: PackedStringArray = _definition_properties()
	for path: String in paths:
		_check_property_names(path, known)
		var definition: Resource = load(path)
		if definition is WeaponDefinition:
			_check_weapon((definition as WeaponDefinition).build(), path)
		elif definition is ShieldDefinition:
			assert_gt((definition as ShieldDefinition).build().durability, 0, path)
		elif definition is ItemDefinition:
			_check_item((definition as ItemDefinition).build(), path)
		elif definition is CombatantDefinition:
			_check_combatant(definition as CombatantDefinition, path)
		elif definition is SpellDefinition:
			_check_spell((definition as SpellDefinition).build(), path)
		elif definition is MishapTableDefinition:
			var table: MishapTable = (definition as MishapTableDefinition).build()
			_check_mishaps(table, path)
		elif definition is MeshDefinition:
			assert_eq((definition as MeshDefinition).problems(), PackedStringArray(), path)
		else:
			fail_test("%s is not a definition this test knows" % path)


## Every name a definition file may set.
func _definition_properties() -> PackedStringArray:
	var names: PackedStringArray = []
	for definition: Resource in [
		WeaponDefinition.new(),
		ShieldDefinition.new(),
		ItemDefinition.new(),
		CombatantDefinition.new(),
		SkillDefinition.new(),
		SpellDefinition.new(),
		MishapTableDefinition.new(),
		MeshDefinition.new(),
	]:
		for property: Dictionary in definition.get_property_list():
			names.append(property["name"])
	return names


func _check_property_names(path: String, known: PackedStringArray) -> void:
	var assignment: RegEx = RegEx.create_from_string("(?m)^(\\w+) = ")
	for found: RegExMatch in assignment.search_all(FileAccess.get_file_as_string(path)):
		var property: String = found.get_string(1)
		assert_true(known.has(property), "%s: unknown property %s" % [path, property])


func _check_weapon(weapon: Weapon, path: String) -> void:
	assert_ne(weapon.skill, &"", path)
	assert_gt(weapon.damage_count, 0, path)
	assert_gt(weapon.damage_sides, 0, path)
	assert_gt(weapon.durability, 0, path)


func _check_item(item: Item, path: String) -> void:
	assert_ne(item.id, &"", path)
	assert_gt(item.stack_size, 0, path)


func _check_spell(spell: Spell, path: String) -> void:
	assert_ne(spell.skill, &"", path)
	assert_eq(spell.willpower_cost_per_level, 2, "%s: a level costs 2 [D76]" % path)
	assert_gt(spell.damage_count, 0, path)
	assert_gt(spell.damage_sides, 0, path)


## A table needs an entry other than a condition, for a caster who has all of them.
func _check_mishaps(table: MishapTable, path: String) -> void:
	for kind: Mishap.Kind in table.entries:
		assert_has(Mishap.Kind.values(), kind, path)
	assert_true(
		table.entries.any(func(kind: Mishap.Kind) -> bool: return kind != Mishap.Kind.CONDITION),
		path
	)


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
