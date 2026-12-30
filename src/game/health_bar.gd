class_name HealthBar
extends Node3D
## The bar over a hurt enemy: the red share of its health left, on a dark ground with a thin
## black edge, always turned to the camera and never hidden.

## Metres.
const WIDTH: float = 1.3
const HEIGHT: float = 0.17
const EDGE: float = 0.04
const EDGE_COLOR: Color = Color(0.0, 0.0, 0.0)
const GROUND_COLOR: Color = Color(0.29, 0.1, 0.09)
const FILL_COLOR: Color = Color(0.85, 0.22, 0.17)

## The share of health shown, from 0 to 1.
var share: float = 1.0
## The red part.
var fill: QuadMesh


func _init() -> void:
	_add_quad(Vector2(WIDTH + EDGE * 2.0, HEIGHT + EDGE * 2.0), EDGE_COLOR, -6)
	_add_quad(Vector2(WIDTH, HEIGHT), GROUND_COLOR, -5)
	fill = _add_quad(Vector2(WIDTH, HEIGHT), FILL_COLOR, -4)


## The red keeps to the left end.
func show_share(left: float) -> void:
	share = clampf(left, 0.0, 1.0)
	fill.size.x = WIDTH * share
	fill.center_offset.x = -WIDTH * (1.0 - share) / 2.0


func _add_quad(size: Vector2, color: Color, priority: int) -> QuadMesh:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.no_depth_test = true
	# The three lie in one plane: drawn in this order, which holds only among the see-through.
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = priority
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = size
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return mesh
