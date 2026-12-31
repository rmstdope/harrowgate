extends GutTest


func test_an_entry_with_every_field_has_no_problems() -> void:
	assert_eq(_definition().problems(), PackedStringArray())


func test_the_kinds_are_those_the_batch_command_takes() -> void:
	var command: String = FileAccess.get_file_as_string("res://tools/assets/make_mesh.py")
	var table: RegEx = RegEx.create_from_string("(?m)^KINDS = \\{(.*)\\}")
	var taken: PackedStringArray = []
	for found: RegExMatch in RegEx.create_from_string('"(\\w+)"').search_all(
		table.search(command).get_string(1)
	):
		taken.append(found.get_string(1))
	assert_eq(MeshDefinition.KINDS, taken)


func test_every_kind_is_accepted() -> void:
	for kind: String in MeshDefinition.KINDS:
		var definition: MeshDefinition = _definition()
		definition.kind = kind
		assert_eq(definition.problems(), PackedStringArray(), kind)


func test_an_entry_that_sets_nothing_is_refused_for_each_field() -> void:
	var problems: PackedStringArray = MeshDefinition.new().problems()
	assert_eq(problems.size(), 4)
	for field: String in ["id", "text", "kind", "height"]:
		assert_string_contains("\n".join(problems), field)


func test_an_id_that_cannot_name_an_asset_is_refused() -> void:
	for id: StringName in [
		&"", &"Crate", &"a crate", &"props/crate", &"crate\n", &"a-crate", &"a__crate", &"_a", &"a_"
	]:
		var definition: MeshDefinition = _definition()
		definition.id = id
		_assert_refused(definition, "id")


func test_words_that_are_only_spaces_are_refused() -> void:
	var definition: MeshDefinition = _definition()
	definition.text = "  \n"
	_assert_refused(definition, "text")


func test_words_that_are_only_punctuation_are_refused() -> void:
	var definition: MeshDefinition = _definition()
	definition.text = " . "
	_assert_refused(definition, "text")


func test_an_unknown_kind_is_refused() -> void:
	var definition: MeshDefinition = _definition()
	definition.kind = "building"
	_assert_refused(definition, "kind")


func test_a_height_that_is_not_a_length_is_refused() -> void:
	for height: float in [0.0, -1.0, INF, NAN]:
		var definition: MeshDefinition = _definition()
		definition.height = height
		_assert_refused(definition, "height")


func _assert_refused(definition: MeshDefinition, field: String) -> void:
	var problems: PackedStringArray = definition.problems()
	assert_eq(problems.size(), 1, field)
	assert_string_contains("\n".join(problems), field)


func _definition() -> MeshDefinition:
	var definition: MeshDefinition = MeshDefinition.new()
	definition.id = &"placeholder_thing_2"
	definition.text = "A thing"
	definition.kind = "prop"
	definition.height = 0.5
	return definition


func test_the_studio_spells_an_id_with_hyphens() -> void:
	assert_eq(MeshDefinition.studio_id(&"oak_iron_chest"), "oak-iron-chest")
