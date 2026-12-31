extends GutTest
## A listed prop [hg-5ls.3]: a grey cube until Content Studio has a chosen mesh for it, then that
## mesh, and a pink cube when something is wrong.

const GREY := Color("#8c8c8c")
const PINK := Color("#ff2ad4")
const SLACK: float = 0.001

var _dir: String
var _made: int = 0


func before_each() -> void:
	# A new folder each time, as Godot keeps what it has loaded by its path.
	_made += 1
	_dir = "user://prop_%d_%d" % [OS.get_process_id(), _made]
	DirAccess.make_dir_recursive_absolute(_dir.path_join("list"))
	_write(
		"list/barrel.tres",
		(
			'[gd_resource type="Resource" script_class="MeshDefinition" format=3]\n\n'
			+ '[ext_resource type="Script" path="res://src/game/mesh_definition.gd" id="1"]\n\n'
			+ '[resource]\nscript = ExtResource("1")\n'
			+ 'id = &"a_barrel"\ntext = "A barrel"\nkind = "prop"\nheight = 0.9\n'
		)
	)


func after_each() -> void:
	for folder: String in [_dir.path_join("list"), _dir]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)


func test_with_no_manifest_a_grey_cube_of_the_listed_height_stands() -> void:
	var prop: Prop = _prop()

	_assert_cube(prop, 0.9, GREY)


func test_a_manifest_without_the_id_leaves_the_grey_cube() -> void:
	_manifest({"another": {"file": "another.scn", "kind": "prop", "height": 1.0}})

	_assert_cube(_prop(), 0.9, GREY)


func test_a_chosen_model_stands_in_the_cube_s_place() -> void:
	# Twice the listed height, off centre and sunk, with the mesh under a moved node.
	_save_model("a-barrel.scn", Vector3(1.0, 1.8, 0.6), Vector3(3.0, -2.0, 1.0))
	_choose("a-barrel.scn")

	var prop: Prop = _prop()

	assert_null(prop.get_node_or_null("Mesh"), "no cube")
	var bounds: AABB = _bounds(prop.get_node("Model"))
	assert_almost_eq(bounds.size, Vector3(0.5, 0.9, 0.3), Vector3.ONE * SLACK)
	assert_almost_eq(bounds.position, Vector3(-0.25, 0.0, -0.15), Vector3.ONE * SLACK)
	assert_almost_eq(prop.size, bounds.size, Vector3.ONE * SLACK)
	assert_almost_eq(prop.footprint, Vector2(0.5, 0.3), Vector2.ONE * SLACK)
	_assert_solid(prop, bounds.size)


func test_a_turned_model_is_measured_as_it_stands() -> void:
	# A ball is as tall however it is turned, though the box around its own box is not.
	var root: Node3D = Node3D.new()
	root.rotation_degrees = Vector3(0.0, 0.0, 30.0)
	root.scale = Vector3.ONE * 3.0
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = SphereMesh.new()
	instance.rotation_degrees = Vector3(0.0, 0.0, 15.0)
	root.add_child(instance)
	instance.owner = root
	_save(root, "a-barrel.scn")
	_choose("a-barrel.scn")

	var prop: Prop = _prop()

	assert_almost_eq(prop.size, Vector3.ONE * 0.9, Vector3.ONE * 0.02)


func test_a_model_file_that_is_not_there_is_a_pink_cube() -> void:
	_choose("a-barrel.scn")

	_assert_cube(_prop(), 0.9, PINK)


func test_a_file_that_is_no_scene_is_a_pink_cube() -> void:
	_write("a-barrel.tres", '[gd_resource type="Resource" format=3]\n\n[resource]\n')
	_choose("a-barrel.tres")

	_assert_cube(_prop(), 0.9, PINK)


func test_a_model_with_no_mesh_is_a_pink_cube() -> void:
	var empty: Node3D = Node3D.new()
	_save(empty, "a-barrel.scn")
	_choose("a-barrel.scn")

	_assert_cube(_prop(), 0.9, PINK)


func test_a_manifest_that_cannot_be_read_is_a_pink_cube() -> void:
	for text: String in ["{ not json", "[1, 2]", ""]:
		_write("manifest.json", text)

		_assert_cube(_prop(), 0.9, PINK)


func test_an_entry_that_names_no_file_is_a_pink_cube() -> void:
	for entry: Variant in ["a-barrel.scn", {"kind": "prop"}, {"file": 3}, {"file": ""}]:
		_manifest({"a-barrel": entry})

		_assert_cube(_prop(), 0.9, PINK)


func test_an_object_not_on_the_list_is_a_pink_cube_one_metre_tall() -> void:
	var prop: Prop = add_child_autofree(Prop.new(&"a_crate", _dir, _dir.path_join("list")))

	_assert_cube(prop, 1.0, PINK)


func _prop() -> Prop:
	return add_child_autofree(Prop.new(&"a_barrel", _dir, _dir.path_join("list")))


func _assert_cube(prop: Prop, side: float, color: Color) -> void:
	assert_null(prop.get_node_or_null("Model"), "no model")
	var instance: MeshInstance3D = prop.get_node("Mesh")
	var cube: BoxMesh = instance.mesh
	assert_eq(cube.size, Vector3.ONE * side)
	assert_eq((cube.material as StandardMaterial3D).albedo_color, color)
	assert_almost_eq(instance.position, Vector3(0.0, side / 2.0, 0.0), Vector3.ONE * SLACK)
	assert_eq(prop.size, Vector3.ONE * side)
	assert_eq(prop.footprint, Vector2.ONE * side)
	_assert_solid(prop, Vector3.ONE * side)


func _assert_solid(prop: Prop, size: Vector3) -> void:
	var shapes: Array[Node] = prop.find_children("*", "CollisionShape3D", false, false)
	assert_eq(shapes.size(), 1)
	var collision: CollisionShape3D = shapes[0]
	assert_almost_eq((collision.shape as BoxShape3D).size, size, Vector3.ONE * SLACK)
	assert_almost_eq(collision.position, Vector3(0.0, size.y / 2.0, 0.0), Vector3.ONE * SLACK)


## What the meshes under [param model] take up, as the prop sees it.
func _bounds(model: Node3D) -> AABB:
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	assert_eq(meshes.size(), 1)
	var mesh: MeshInstance3D = meshes[0]
	var prop: Node3D = model.get_parent()
	return prop.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()


## A model as a chosen GLB comes in: a root with the mesh below it.
func _save_model(file: String, size: Vector3, at: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.position = Vector3(1.0, 1.0, 1.0)
	var instance: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.position = at
	root.add_child(instance)
	instance.owner = root
	_save(root, file)


func _save(root: Node3D, file: String) -> void:
	var scene: PackedScene = PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, _dir.path_join(file))
	root.free()


func _choose(file: String) -> void:
	_manifest({"a-barrel": {"file": file, "kind": "prop", "height": 0.9}})


func _manifest(entries: Dictionary) -> void:
	_write("manifest.json", JSON.stringify(entries))


func _write(file: String, source: String) -> void:
	FileAccess.open(_dir.path_join(file), FileAccess.WRITE).store_string(source)
