class_name LockMark
extends Node3D
## The yellow ring lying flat on the floor round the locked target's foot.

## Metres from the middle to the ring.
const RADIUS: float = 0.9
const WIDTH: float = 0.09
const EDGE: float = 0.035
const YELLOW: Color = Color(1.0, 0.85, 0.2)
const DARK: Color = Color(0.0, 0.0, 0.0, 0.45)
## A torus is as tall as it is wide: pressed down to lie flat.
const FLATNESS: float = 0.1

## Metres from the middle to the ring, as it is now.
var radius: float = RADIUS


func _init() -> void:
	_add_ring(WIDTH + EDGE * 2.0, DARK, 0.02)
	_add_ring(WIDTH, YELLOW, 0.03)


## Gives the ring [param metres] from its middle, to fit whom it goes round.
func fit(metres: float) -> void:
	if metres == radius:
		return
	for ring: MeshInstance3D in get_children():
		var mesh: TorusMesh = ring.mesh
		var half: float = (mesh.outer_radius - mesh.inner_radius) / 2.0
		mesh.inner_radius = metres - half
		mesh.outer_radius = metres + half
	radius = metres


func _add_ring(width: float, color: Color, height: float) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = RADIUS - width / 2.0
	mesh.outer_radius = RADIUS + width / 2.0
	mesh.material = material
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = mesh
	ring.scale.y = FLATNESS
	ring.position.y = height
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
