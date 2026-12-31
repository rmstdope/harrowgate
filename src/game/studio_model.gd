class_name StudioModel
extends RefCounted
## Reads what Content Studio has chosen for a listed mesh, and measures a model it wrote.


## What the manifest in [param studio_folder] holds for the listed mesh [param id]: nothing when
## none is chosen, `path` of the chosen file, or `error` saying what is wrong.
static func choice(studio_folder: String, id: StringName) -> Dictionary:
	var path: String = studio_folder.path_join("manifest.json")
	if not FileAccess.file_exists(path):
		return {}
	# Not JSON.parse_string, which reports bad text as an engine error.
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {"error": "%s cannot be read" % path}
	var manifest: Dictionary = json.data
	var studio_id: String = MeshDefinition.studio_id(id)
	if not manifest.has(studio_id):
		return {}
	var entry: Variant = manifest[studio_id]
	var file: Variant = (entry as Dictionary).get("file") if entry is Dictionary else null
	if not (file is String and file != ""):
		return {"error": "%s: the entry %s names no file" % [path, studio_id]}
	return {"path": studio_folder.path_join(file as String).simplify_path()}


## What the meshes of [param root] take up, in the space it will be put into. Empty with no mesh.
## Measured corner by corner: the box around a turned mesh's own box is larger than the mesh.
static func bounds(root: Node) -> AABB:
	var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		found.append(root)
	var all: AABB = AABB()
	var first: bool = true
	for instance: MeshInstance3D in found:
		if instance.mesh == null:
			continue
		var placed: Transform3D = Transform3D.IDENTITY
		var node: Node = instance
		while node != root.get_parent():
			if node is Node3D:
				placed = (node as Node3D).transform * placed
			node = node.get_parent()
		for corner: Vector3 in instance.mesh.get_faces():
			if first:
				all = AABB(placed * corner, Vector3.ZERO)
				first = false
			else:
				all = all.expand(placed * corner)
	return all
