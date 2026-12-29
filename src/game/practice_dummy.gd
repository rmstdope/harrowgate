class_name PracticeDummy
extends Enemy
## A stand-in for an enemy: a straw-coloured body on a wooden post with a crossbar. It does
## nothing.

const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const POST_COLOR: Color = Color(0.67, 0.48, 0.29)
const CROSSBAR_COLOR: Color = Color(0.73, 0.53, 0.33)
const STRAW_COLOR: Color = Color(0.81, 0.67, 0.39)


func _init(built_from: CombatantDefinition) -> void:
	super(built_from)
	_add_box(Vector3(0.28, HEIGHT, 0.28), HEIGHT / 2.0, POST_COLOR)
	_add_box(Vector3(1.3, 0.22, 0.22), 1.25, CROSSBAR_COLOR)
	_add_box(Vector3(0.62, 0.8, 0.5), 1.1, STRAW_COLOR)
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)


func _add_box(size: Vector3, height: float, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position.y = height
	body.add_child(instance)
