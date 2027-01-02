extends GutTest
## The meshes chosen in Content Studio, as they are committed: each opens and stands as its
## listed object.


func test_the_barrel_has_a_chosen_model() -> void:
	var prop: Prop = autofree(Prop.new(&"placeholder_barrel"))

	assert_not_null(prop.get_node_or_null("Model"), "a model stands, not a cube")
	assert_null(prop.get_node_or_null("Mesh"), "and no cube beside it")


func test_every_chosen_mesh_is_listed_and_stands_on_the_floor_at_its_height() -> void:
	var listed: Dictionary[String, MeshDefinition] = {}
	for mesh: MeshDefinition in MeshList.read().meshes:
		listed[MeshDefinition.studio_id(mesh.id)] = mesh
	var path: String = StudioProject.manifest_in(StudioProject.folder())
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))

	for studio_id: String in manifest:
		assert_true(listed.has(studio_id), "%s is on the list" % studio_id)
		if not listed.has(studio_id):
			continue
		var prop: Prop = autofree(Prop.new(listed[studio_id].id))
		var model: Node3D = prop.get_node_or_null("Model") as Node3D
		assert_not_null(model, "%s opens as a model" % studio_id)
		if model == null:
			continue
		var bounds: AABB = _bounds(model)
		assert_almost_eq(bounds.size.y, listed[studio_id].height, 0.001, "%s height" % studio_id)
		assert_almost_eq(bounds.position.y, 0.0, 0.001, "%s stands on the floor" % studio_id)


func test_every_chosen_humanoid_can_be_shown_and_can_move() -> void:
	var path: String = StudioProject.manifest_in(StudioProject.folder())
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var people: int = 0

	for studio_id: String in manifest:
		var entry: Dictionary = manifest[studio_id]
		if entry["kind"] != "humanoid":
			continue
		people += 1
		var figure: PersonFigure = PersonFigure.create(
			StudioProject.folder().path_join(entry["file"]), entry["height"]
		)
		assert_not_null(figure, "%s: is its bone map committed?" % studio_id)
		if figure != null:
			figure.free()
	pass_test("%d chosen humanoids" % people)


## What the meshes under [param model] take up, in the space of the prop that holds it.
func _bounds(model: Node3D) -> AABB:
	var bounds: AABB = AABB()
	var first: bool = true
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var placed: Transform3D = instance.transform
		var node: Node = instance.get_parent()
		while node != model.get_parent():
			if node is Node3D:
				placed = (node as Node3D).transform * placed
			node = node.get_parent()
		for corner: Vector3 in instance.mesh.get_faces():
			if first:
				bounds = AABB(placed * corner, Vector3.ZERO)
				first = false
			else:
				bounds = bounds.expand(placed * corner)
	return bounds
