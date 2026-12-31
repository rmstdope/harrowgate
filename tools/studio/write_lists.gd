extends SceneTree
## Content Studio's refresh command [D59]: writes the studio's lists from the game's data, to the
## paths content-studio.json names. Run it through tools/studio/refresh.sh.

const PROJECT := "res://content-studio.json"


func _init() -> void:
	quit(_run())


func _run() -> int:
	var project: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROJECT))
	if project == null:
		printerr("%s: cannot be read" % PROJECT)
		return 1
	var path: String = "res://" + str(project["meshes"]["from"]["shared"])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var list: MeshList = MeshList.read()
	var problems: PackedStringArray = StudioLists.write_meshes(list, path)
	for problem: String in problems:
		printerr(problem)
	if not problems.is_empty():
		return 1
	print("Wrote %d meshes to %s" % [list.meshes.size(), path])
	return 0
