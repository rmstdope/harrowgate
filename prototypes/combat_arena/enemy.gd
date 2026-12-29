class_name ArenaEnemy
extends StaticBody3D
## A training dummy: it stands still, takes hits and dies.

const RADIUS: float = 0.5
const HEIGHT: float = 1.8

var hit_points: int = ArenaTuning.ENEMY_HIT_POINTS
var armour: int = ArenaTuning.ENEMY_ARMOUR

var _material: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.75, 0.25, 0.22)
	capsule.material = _material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.position.y = HEIGHT / 2.0
	add_child(mesh)

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)

	_label = Label3D.new()
	_label.font_size = 48
	_label.pixel_size = 0.01
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = HEIGHT + 0.4
	add_child(_label)
	_show_hit_points()


func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	hit_points = maxi(hit_points - amount, 0)
	_show_hit_points()
	if hit_points == 0:
		queue_free()
		return
	_material.albedo_color = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_material, "albedo_color", Color(0.75, 0.25, 0.22), 0.2)


func _show_hit_points() -> void:
	_label.text = str(hit_points)
