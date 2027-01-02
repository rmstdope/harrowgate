class_name StudioProject
extends RefCounted
## The paths content-studio.json names for Content Studio's meshes. The Python tools have their
## own reader, tools/studio/studio_project.py.

const FILE := "res://content-studio.json"

static var _current: StudioProject

## Where the studio writes its chosen meshes, as a res:// path.
var mesh_folder: String = ""
## The studio's list of what is chosen, as a res:// path.
var mesh_manifest: String = ""
## What is wrong with the file, and nothing when it names both.
var problem: String = ""


static func read(path: String = FILE) -> StudioProject:
	var project: StudioProject = StudioProject.new()
	# Not JSON.parse_string, which reports bad text as an engine error.
	var json: JSON = JSON.new()
	var said: Variant = null
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		said = (json.data as Dictionary).get("meshes")
	var clips: Variant = (said as Dictionary).get("clips") if said is Dictionary else null
	var manifest: Variant = (said as Dictionary).get("manifest") if said is Dictionary else null
	if clips is String and manifest is String and clips != "" and manifest != "":
		project.mesh_folder = "res://" + (clips as String).trim_suffix("/")
		project.mesh_manifest = "res://" + (manifest as String)
	else:
		project.problem = "%s: cannot read meshes.clips and meshes.manifest" % path
	return project


## The project's mesh folder.
static func folder() -> String:
	return _project().mesh_folder


## The manifest of the meshes in [param studio_folder], as the game's own file has it.
static func manifest_in(studio_folder: String) -> String:
	return _project().manifest_of(studio_folder)


## The manifest of the meshes in [param studio_folder]: the one this file names for its mesh
## folder, and manifest.json in any other.
func manifest_of(studio_folder: String) -> String:
	if studio_folder == mesh_folder:
		return mesh_manifest
	return studio_folder.path_join("manifest.json")


## The game's own file, read once.
static func _project() -> StudioProject:
	if _current == null:
		_current = read()
		if _current.problem != "":
			push_error(_current.problem)
	return _current
