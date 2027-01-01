extends GutTest
## What Content Studio has chosen for a listed mesh [hg-6rp.3].

var _dir: String
var _made: int = 0


func before_each() -> void:
	_made += 1
	_dir = "user://studio_model_%d_%d" % [OS.get_process_id(), _made]
	DirAccess.make_dir_recursive_absolute(_dir)


func after_each() -> void:
	for file: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)


func test_with_no_manifest_nothing_is_chosen() -> void:
	assert_eq(StudioModel.choice(_dir, &"a_person"), {})


func test_an_entry_gives_the_path_of_its_file_beside_the_manifest() -> void:
	_manifest('{"a-person": {"file": "a-person.glb"}}')

	assert_eq(StudioModel.choice(_dir, &"a_person"), {"path": _dir.path_join("a-person.glb")})


func test_an_id_that_is_not_in_the_manifest_is_not_chosen() -> void:
	_manifest('{"another": {"file": "another.glb"}}')

	assert_eq(StudioModel.choice(_dir, &"a_person"), {})


func test_a_manifest_or_entry_that_cannot_be_used_is_an_error() -> void:
	for text: String in ["{not json", '["a list"]', '{"a-person": {}}', '{"a-person": 3}']:
		_manifest(text)

		assert_true(StudioModel.choice(_dir, &"a_person").has("error"), text)


func _manifest(text: String) -> void:
	var file: FileAccess = FileAccess.open(_dir.path_join("manifest.json"), FileAccess.WRITE)
	file.store_string(text)
