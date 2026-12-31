class_name MeshList
extends RefCounted
## The meshes the game wants [D59]: one MeshDefinition to a file in data/meshes/. A bad entry is
## left out and said why.

const FOLDER := "res://data/meshes"

## The good entries, in the order of their file names.
var meshes: Array[MeshDefinition] = []
## One line for each fault. Empty when the whole list is good.
var problems: PackedStringArray = []


static func read(folder: String = FOLDER) -> MeshList:
	var list: MeshList = MeshList.new()
	var taken: Dictionary[StringName, String] = {}
	# Not DirAccess: an exported game holds its resources under other file names.
	var files: PackedStringArray = ResourceLoader.list_directory(folder)
	files.sort()
	for file: String in files:
		if file.ends_with("/"):
			continue
		var path: String = folder.path_join(file)
		var mesh: MeshDefinition = load(path) as MeshDefinition
		if mesh == null:
			list.problems.append("%s: not a mesh definition" % path)
			continue
		var found: PackedStringArray = mesh.problems()
		if found.is_empty() and taken.has(mesh.id):
			found.append("the id %s is already %s's" % [mesh.id, taken[mesh.id]])
		for problem: String in found:
			list.problems.append("%s: %s" % [path, problem])
		if found.is_empty():
			taken[mesh.id] = path
			list.meshes.append(mesh)
	if list.meshes.is_empty() and list.problems.is_empty():
		list.problems.append("%s: no meshes" % folder)
	return list


## The listed height of the mesh [param id], or 0 when the list holds no such mesh.
static func height_of(id: StringName, folder: String = FOLDER) -> float:
	for mesh: MeshDefinition in read(folder).meshes:
		if mesh.id == id:
			return mesh.height
	return 0.0
