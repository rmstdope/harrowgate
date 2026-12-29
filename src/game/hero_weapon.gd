class_name HeroWeapon
extends Node3D
## The weapon in the hero's hand, posed from the swing, and the pale trail that covers what a
## strike can reach. It hangs under the hero, whose front is -Z.

## Degrees to the right of the front: held, drawn back, and swept through to.
const HELD: float = 40.0
const BACK: float = 70.0
const THROUGH: float = -60.0
const LOW: float = 35.0
## Seconds after the strike: the sweep, when the weapon starts back and how long that takes, and
## when the trail is gone.
const SWEEP: float = 0.1
const RETURN_FROM: float = 0.16
const RETURN: float = 0.12
const TRAIL_GONE: float = 0.26
## Metres from the hero's middle to the weapon's near end.
const HAND: float = 0.35
const THICKNESS: float = 0.15
const BLADE_COLOR: Color = Color(0.87, 0.87, 0.67)
## The trail begins this far out, lies this high, and is this opaque while it sweeps.
const TRAIL_FROM: float = 1.1
const TRAIL_HEIGHT: float = 0.9
const TRAIL_ALPHA: float = 0.55
const _STEPS: int = 16

var blade: MeshInstance3D
var trail: MeshInstance3D

var _blade_mesh: BoxMesh = BoxMesh.new()
var _trail_mesh: ImmediateMesh = ImmediateMesh.new()
var _trail_material: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = BLADE_COLOR
	_blade_mesh.material = material
	blade = MeshInstance3D.new()
	blade.mesh = _blade_mesh
	add_child(blade)

	_trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_material.render_priority = -10
	trail = MeshInstance3D.new()
	trail.mesh = _trail_mesh
	trail.material_override = _trail_material
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.visible = false
	add_child(trail)
	_pose(HELD, 1.3, 0.85)


func show_swing(swing: Swing) -> void:
	var since: float = swing.since_strike
	match swing.state:
		Swing.State.FUMBLE:
			_pose(LOW, 1.3, 0.45)
		Swing.State.WINDUP:
			_pose(lerpf(HELD, BACK, swing.windup_share()), 1.5, 1.0)
		Swing.State.RECOVERY when since < RETURN_FROM:
			_pose(lerpf(BACK, THROUGH, minf(since / SWEEP, 1.0)), 1.9, 1.0)
		Swing.State.RECOVERY:
			_pose(lerpf(THROUGH, HELD, minf((since - RETURN_FROM) / RETURN, 1.0)), 1.5, 1.0)
		_:
			_pose(HELD, 1.3, 0.85)
	_show_trail(since)


func _pose(degrees: float, length: float, height: float) -> void:
	var turn: Basis = Basis(Vector3.UP, -deg_to_rad(degrees))
	_blade_mesh.size = Vector3(THICKNESS, THICKNESS, length)
	blade.transform = Transform3D(
		turn, turn * Vector3(0.0, 0.0, -(HAND + length / 2.0)) + Vector3.UP * height
	)


## The sector the weapon has swept so far, from the right side across.
func _show_trail(since: float) -> void:
	trail.visible = since > 0.0 and since < TRAIL_GONE
	if not trail.visible:
		return
	var share: float = minf(since / SWEEP, 1.0)
	var fade: float = clampf((since - SWEEP) / (TRAIL_GONE - SWEEP), 0.0, 1.0)
	_trail_material.albedo_color = Color(1.0, 1.0, 1.0, TRAIL_ALPHA * (1.0 - fade))
	_trail_mesh.clear_surfaces()
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in _STEPS + 1:
		var degrees: float = Reach.HALF_ARC * (1.0 - 2.0 * share * float(step) / _STEPS)
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(degrees))
		for far: float in [TRAIL_FROM, Reach.RANGE]:
			_trail_mesh.surface_add_vertex(way * far + Vector3.UP * TRAIL_HEIGHT)
	_trail_mesh.surface_end()
