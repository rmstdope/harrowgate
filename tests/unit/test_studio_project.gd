extends GutTest

var _path: String


func before_each() -> void:
	_path = "user://studio_project_%d.json" % OS.get_process_id()


func after_each() -> void:
	DirAccess.remove_absolute(_path)


func test_it_reads_the_mesh_folder_and_manifest() -> void:
	_write('{"meshes": {"clips": "assets/made/", "manifest": "assets/chosen.json"}}')

	var project: StudioProject = StudioProject.read(_path)

	assert_eq(project.mesh_folder, "res://assets/made")
	assert_eq(project.mesh_manifest, "res://assets/chosen.json")
	assert_eq(project.problem, "")


func test_a_file_that_does_not_name_them_is_a_problem() -> void:
	for text: String in ["{ nonsense", "[]", "{}", '{"meshes": {"clips": "", "manifest": "m"}}']:
		_write(text)

		var project: StudioProject = StudioProject.read(_path)

		assert_string_contains(project.problem, _path)
		assert_eq(project.mesh_folder, "", text)


func test_the_project_s_folder_has_the_project_s_manifest() -> void:
	var project: StudioProject = StudioProject.read()

	assert_eq(StudioProject.folder(), project.mesh_folder)
	assert_eq(StudioProject.manifest_in(project.mesh_folder), project.mesh_manifest)


func test_another_folder_holds_a_manifest_of_its_own() -> void:
	assert_eq(StudioProject.manifest_in("res://tests/x"), "res://tests/x/manifest.json")


func test_the_manifest_of_the_mesh_folder_may_have_any_name() -> void:
	_write('{"meshes": {"clips": "assets/made", "manifest": "assets/made/chosen.json"}}')

	var project: StudioProject = StudioProject.read(_path)

	assert_eq(project.manifest_of("res://assets/made"), "res://assets/made/chosen.json")
	assert_eq(project.manifest_of("res://tests/x"), "res://tests/x/manifest.json")


func _write(text: String) -> void:
	FileAccess.open(_path, FileAccess.WRITE).store_string(text)
