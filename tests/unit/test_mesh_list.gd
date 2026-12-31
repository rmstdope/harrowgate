extends GutTest

const GOOD := 'id = &"%s"\ntext = "A thing"\nkind = "prop"\nheight = 1.0\n'

var _dir: String
var _made: int = 0


func before_each() -> void:
	# A new folder each time, as Godot keeps what it has loaded by its path.
	_made += 1
	_dir = "user://mesh_list_%d_%d" % [OS.get_process_id(), _made]
	DirAccess.make_dir_recursive_absolute(_dir)


func after_each() -> void:
	for file: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)


func test_reads_every_entry_in_the_order_of_the_file_names() -> void:
	_write_mesh("b.tres", GOOD % "second")
	_write_mesh("a.tres", GOOD % "first")

	var list: MeshList = MeshList.read(_dir)

	assert_eq(list.problems, PackedStringArray())
	assert_eq(_ids(list), [&"first", &"second"] as Array[StringName])
	assert_eq(list.meshes[0].text, "A thing")
	assert_eq(list.meshes[0].kind, "prop")
	assert_eq(list.meshes[0].height, 1.0)


func test_refuses_an_entry_with_a_missing_field_and_names_its_file() -> void:
	_write_mesh("good.tres", GOOD % "good")
	_write_mesh("no_height.tres", 'id = &"short"\ntext = "A thing"\nkind = "prop"\n')

	var list: MeshList = MeshList.read(_dir)

	assert_eq(_ids(list), [&"good"] as Array[StringName])
	_assert_one_problem(list, ["no_height.tres", "height"])


func test_refuses_a_field_of_the_wrong_type() -> void:
	_write_mesh("worded.tres", 'id = &"x"\ntext = "A thing"\nkind = "prop"\nheight = "tall"\n')

	var list: MeshList = MeshList.read(_dir)

	assert_eq(list.meshes.size(), 0)
	_assert_one_problem(list, ["worded.tres", "height"])


func test_refuses_a_second_entry_with_the_same_id() -> void:
	_write_mesh("a.tres", GOOD % "twin")
	_write_mesh("b.tres", GOOD % "twin")

	var list: MeshList = MeshList.read(_dir)

	assert_eq(list.meshes.size(), 1)
	_assert_one_problem(list, ["b.tres", "a.tres", "twin"])


func test_refuses_a_resource_that_is_no_mesh() -> void:
	_write("other.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\n')

	var list: MeshList = MeshList.read(_dir)

	assert_eq(list.meshes.size(), 0)
	_assert_one_problem(list, ["other.tres", "not a mesh"])


func test_reports_a_folder_with_no_entries() -> void:
	_assert_one_problem(MeshList.read(_dir), ["no meshes"])


func test_reports_a_folder_that_is_not_there() -> void:
	_assert_one_problem(MeshList.read(_dir.path_join("missing")), ["no meshes"])


func test_the_game_s_list_has_no_problems() -> void:
	var list: MeshList = MeshList.read()

	assert_eq(list.problems, PackedStringArray())
	assert_gt(list.meshes.size(), 0)


func _ids(list: MeshList) -> Array[StringName]:
	var ids: Array[StringName] = []
	for mesh: MeshDefinition in list.meshes:
		ids.append(mesh.id)
	return ids


func _assert_one_problem(list: MeshList, words: Array[String]) -> void:
	assert_eq(list.problems.size(), 1, "\n".join(list.problems))
	for word: String in words:
		assert_string_contains("\n".join(list.problems), word)


func _write_mesh(file: String, fields: String) -> void:
	_write(
		file,
		(
			'[gd_resource type="Resource" script_class="MeshDefinition" format=3]\n\n'
			+ '[ext_resource type="Script" path="res://src/game/mesh_definition.gd" id="1"]\n\n'
			+ '[resource]\nscript = ExtResource("1")\n'
			+ fields
		)
	)


func _write(file: String, source: String) -> void:
	FileAccess.open(_dir.path_join(file), FileAccess.WRITE).store_string(source)


func test_the_game_asks_for_a_person_as_tall_as_the_hero() -> void:
	var people: Array = MeshList.read().meshes.filter(
		func(mesh: MeshDefinition) -> bool: return mesh.id == &"placeholder_person"
	)

	assert_eq(people.size(), 1)
	if people.is_empty():
		return
	var person: MeshDefinition = people[0]
	assert_eq(person.kind, "humanoid")
	assert_eq(person.height, Hero.HEIGHT)
	assert_eq(
		person.text, "A person in a plain brown leather jacket, grey trousers and dark boots."
	)
