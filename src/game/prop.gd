class_name Prop
extends StaticBody3D
## A listed prop standing on the ground, solid: the mesh Content Studio has chosen for it, at the
## listed height, a grey cube while none is chosen, and a pink cube when something is wrong. It is
## decided once, so a mesh chosen while the game runs is seen at the next start.

## Where the studio writes its chosen meshes and their manifest (content-studio.json).
const STUDIO_FOLDER := "res://assets/studio/meshes"
const GREY := Color("#8c8c8c")
const PINK := Color("#ff2ad4")
## Metres. The height of an object that is not on the list.
const UNKNOWN_HEIGHT: float = 1.0

var id: StringName
## The box it takes up, in metres. Its foot is at the prop's place.
var size: Vector3
## The ground it covers, as x and z.
var footprint: Vector2:
	get:
		return Vector2(size.x, size.z)


func _init(
	listed: StringName, studio_folder: String = STUDIO_FOLDER, list_folder: String = MeshList.FOLDER
) -> void:
	id = listed
	var height: float = _listed_height(list_folder)
	if height <= 0.0:
		_fail("%s is not on the mesh list" % id, UNKNOWN_HEIGHT)
	else:
		_show_chosen(studio_folder, height)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


## The listed height, or 0 when the list holds no such mesh.
func _listed_height(list_folder: String) -> float:
	for mesh: MeshDefinition in MeshList.read(list_folder).meshes:
		if mesh.id == id:
			return mesh.height
	return 0.0


func _show_chosen(studio_folder: String, height: float) -> void:
	var chosen: Dictionary = StudioModel.choice(studio_folder, id)
	if chosen.is_empty():
		_stand_cube(height, GREY)
	elif chosen.has("error"):
		_fail(chosen["error"], height)
	elif not _stand_model(chosen["path"], height):
		_fail("%s cannot be opened as a model" % chosen["path"], height)


## Stands the model of the scene at [param path], scaled to [param height], with its middle over
## the prop's place and its lowest point on the ground. False when it cannot.
func _stand_model(path: String, height: float) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return false
	var root: Node = scene.instantiate()
	var bounds: AABB = StudioModel.bounds(root)
	if bounds.size.y <= 0.0:
		root.free()
		return false
	var scaled: float = height / bounds.size.y
	var foot: Vector3 = bounds.get_center()
	foot.y = bounds.position.y
	var holder: Node3D = Node3D.new()
	holder.name = "Model"
	holder.scale = Vector3.ONE * scaled
	holder.position = -foot * scaled
	holder.add_child(root)
	add_child(holder)
	size = bounds.size * scaled
	return true


## A pink cube, so that a fault is not mistaken for a mesh not chosen yet.
func _fail(why: String, height: float) -> void:
	push_warning("Prop: " + why)
	_stand_cube(height, PINK)


func _stand_cube(side: float, color: Color) -> void:
	size = Vector3.ONE * side
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	var cube: BoxMesh = BoxMesh.new()
	cube.size = size
	cube.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = cube
	instance.position.y = side / 2.0
	add_child(instance)
