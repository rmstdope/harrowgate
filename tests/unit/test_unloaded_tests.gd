extends GutTest
## The test gate's check for test files that GUT left out. It runs a second GUT on broken
## fixtures, so it also fails if GUT or Godot change the words the check looks for.

const HEALTHY := "extends GutTest\n\n\nfunc test_x() -> void:\n\tpass_test('ran')\n"
const UNKNOWN_CLASS := "extends GutTest\n\n\nfunc test_x() -> void:\n\tNoSuchClass.roll()\n"
const BROKEN_HELPER := "extends RefCounted\n\n\nfunc f() -> void:\n\tNoSuchClass.roll()\n"
const NOT_A_TEST := "extends RefCounted\n"

var _dir: String = "user://unloaded_tests_%d" % OS.get_process_id()


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(_dir)


func after_each() -> void:
	for file: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)


func test_names_nothing_when_every_test_file_runs() -> void:
	_write("test_healthy.gd", HEALTHY)

	var result: Dictionary = _check()

	assert_eq(result.status, 0)
	assert_eq(result.named, [] as Array[String])


func test_names_each_test_file_that_did_not_load_or_run() -> void:
	_write("test_healthy.gd", HEALTHY)
	_write("test_unknown_class.gd", UNKNOWN_CLASS)
	_write("test_not_a_test.gd", NOT_A_TEST)
	# GUT runs this one even though Godot reports that it failed to load.
	_write("helper.gd", BROKEN_HELPER)
	_write(
		"test_broken_preload.gd",
		(
			"extends GutTest\n\nconst Helper := preload('helper.gd')\n"
			+ HEALTHY.trim_prefix("extends GutTest\n")
		)
	)

	var result: Dictionary = _check()

	assert_eq(result.status, 1)
	for file: String in ["test_unknown_class.gd", "test_not_a_test.gd", "test_broken_preload.gd"]:
		assert_has(result.named, _dir.path_join(file))
	assert_does_not_have(result.named, _dir.path_join("test_healthy.gd"))


func test_names_a_test_directory_that_is_not_there() -> void:
	_write("test_healthy.gd", HEALTHY)
	var missing: String = _dir.path_join("missing")

	var result: Dictionary = _check("," + missing)

	assert_eq(result.status, 1)
	assert_eq(result.named, [missing] as Array[String])


func _write(file: String, source: String) -> void:
	FileAccess.open(_dir.path_join(file), FileAccess.WRITE).store_string(source)


## Runs GUT on the fixtures and the check on its log.
func _check(more_dirs: String = "") -> Dictionary:
	var log_lines: Array = []
	(
		OS
		. execute(
			OS.get_executable_path(),
			[
				"--headless",
				"--path",
				ProjectSettings.globalize_path("res://"),
				"-s",
				"addons/gut/gut_cmdln.gd",
				"-gconfig=",
				"-gdir=" + _dir + more_dirs,
				"-gexit",
			],
			log_lines,
			true
		)
	)
	_write("gut.log", "".join(log_lines))

	var output: Array = []
	var status: int = (
		OS
		. execute(
			"sh",
			[
				ProjectSettings.globalize_path("res://tools/unloaded_tests.sh"),
				ProjectSettings.globalize_path(_dir.path_join("gut.log")),
			],
			output
		)
	)
	var named: Array[String] = []
	named.assign("".join(output).split("\n", false))
	return {"status": status, "named": named}
