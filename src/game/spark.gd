class_name Spark
extends Node3D
## The short white spark of a stopped hit: spokes with a dark rim that fly out and fade, turned to
## the camera and never hidden.

const LIFE: float = 0.22
const SPOKES: int = 8
## Metres: how far out a spoke starts and ends, at the first moment and at the last.
const FROM: Vector2 = Vector2(0.12, 0.47)
const TO: Vector2 = Vector2(0.4, 1.0)
## Half the width of the white and of its rim.
const WHITE_HALF: float = 0.03
const RIM_HALF: float = 0.05
const WHITE: Color = Color("e8f4ff")
const RIM: Color = Color("1d4f86")

var _age: float = 0.0
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _rim: StandardMaterial3D = _material(RIM, 0)
var _white: StandardMaterial3D = _material(WHITE, 1)


func _init() -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = _mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _ready() -> void:
	_draw_spokes()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_draw_spokes()


func _draw_spokes() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_basis = camera.global_basis
	var share: float = _age / LIFE
	_mesh.clear_surfaces()
	_add_spokes(share, RIM_HALF, _rim)
	_add_spokes(share, WHITE_HALF, _white)
	_rim.albedo_color.a = 1.0 - share
	_white.albedo_color.a = 1.0 - share


func _add_spokes(share: float, half: float, material: StandardMaterial3D) -> void:
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for spoke: int in SPOKES:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, spoke * TAU / SPOKES + 0.3)
		var across: Vector3 = way.cross(Vector3.BACK) * half
		var near: Vector3 = way * lerpf(FROM.x, FROM.y, share)
		var far: Vector3 = way * lerpf(TO.x, TO.y, share) * (0.7 if spoke % 2 == 0 else 1.0)
		for corner: Vector3 in [near - across, near + across, far + across]:
			_mesh.surface_add_vertex(corner)
		for corner: Vector3 in [near - across, far + across, far - across]:
			_mesh.surface_add_vertex(corner)
	_mesh.surface_end()


static func _material(color: Color, priority: int) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = priority
	return material
