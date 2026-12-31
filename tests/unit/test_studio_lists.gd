extends GutTest

const StudioListsScript := preload("res://tools/studio/studio_lists.gd")
const STYLE := (
	"Reference render of a hand-painted 3D game model, matte clay-like surfaces, chunky "
	+ "simplified forms, large simple shapes, lineless, soft ambient light, no cast shadow."
)

var _path: String
var _made: int = 0


func before_each() -> void:
	_made += 1
	_path = "user://studio_lists_%d_%d.json" % [OS.get_process_id(), _made]


func after_each() -> void:
	DirAccess.remove_absolute(_path)


func test_an_item_names_the_mesh_as_the_studio_spells_ids() -> void:
	var item: Dictionary = StudioListsScript.mesh_items([_mesh(&"oak_iron_chest", "A chest")])[0]

	assert_eq(item.keys(), ["id", "text", "kind", "height"])
	assert_eq(item["id"], "oak-iron-chest")
	assert_eq(item["kind"], "prop")
	assert_eq(item["height"], 0.6)


func test_an_item_s_words_are_followed_by_the_style_words() -> void:
	for words: String in ["A chest", "A chest.", "A chest.  \n", "A chest!", "A chest?"]:
		var item: Dictionary = StudioListsScript.mesh_items([_mesh(&"chest", words)])[0]

		assert_eq(item["text"], "A chest. " + STYLE, words)


func test_writes_the_list() -> void:
	var list: MeshList = MeshList.new()
	list.meshes = [_mesh(&"a_chest", "A chest"), _mesh(&"barrel", "A barrel")]

	assert_eq(StudioListsScript.write_meshes(list, _path), PackedStringArray())

	var written: Array = JSON.parse_string(FileAccess.get_file_as_string(_path))
	assert_eq(written.size(), 2)
	assert_eq(written[0]["id"], "a-chest")
	assert_eq(written[1]["id"], "barrel")
	assert_true(FileAccess.get_file_as_string(_path).ends_with("]\n"))


func test_a_list_with_a_fault_leaves_the_old_file() -> void:
	FileAccess.open(_path, FileAccess.WRITE).store_string("old")
	var list: MeshList = MeshList.new()
	list.meshes = [_mesh(&"chest", "A chest")]
	list.problems = PackedStringArray(["x.tres: text is empty"])

	assert_eq(StudioListsScript.write_meshes(list, _path), list.problems)

	assert_eq(FileAccess.get_file_as_string(_path), "old")


func test_reports_a_file_that_cannot_be_written() -> void:
	var list: MeshList = MeshList.new()
	list.meshes = [_mesh(&"chest", "A chest")]

	var problems: PackedStringArray = StudioListsScript.write_meshes(
		list, _path.path_join("no_such_folder/meshes.json")
	)

	assert_eq(problems.size(), 1)


func test_the_project_file_names_the_studio_s_paths() -> void:
	var project: Dictionary = _project()

	assert_eq(project["version"], 2.0)
	assert_eq(project["refresh"]["shared"], "sh tools/studio/refresh.sh")
	assert_true(FileAccess.file_exists("res://tools/studio/refresh.sh"))
	assert_eq(project["meshes"]["from"]["shared"], "studio-lists/meshes.json")
	assert_eq(project["meshes"]["clips"], "assets/studio/meshes")
	assert_eq(project["meshes"]["manifest"], "assets/studio/meshes/manifest.json")


func test_the_committed_mesh_list_is_what_the_game_s_data_gives() -> void:
	var path: String = "res://" + str(_project()["meshes"]["from"]["shared"])

	assert_eq(
		FileAccess.get_file_as_string(path),
		StudioListsScript.text_of(StudioListsScript.mesh_items(MeshList.read().meshes)),
		"stale: run sh tools/studio/refresh.sh"
	)


func _project() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://content-studio.json"))


func _mesh(id: StringName, text: String) -> MeshDefinition:
	var mesh: MeshDefinition = MeshDefinition.new()
	mesh.id = id
	mesh.text = text
	mesh.kind = "prop"
	mesh.height = 0.6
	return mesh
