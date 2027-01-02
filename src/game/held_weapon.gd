class_name HeldWeapon
extends Node3D
## A weapon in a fighter's hand and the pale trail that covers what its strike can reach. It hangs
## under the fighter, whose front is -Z.

## Degrees to the right of the front: held, and low.
const HELD: float = 40.0
const LOW: float = 35.0
## Seconds after the strike at which the sweep is over and the trail is gone.
const SWEEP: float = 0.1
const TRAIL_GONE: float = 0.26
## Metres from the fighter's middle to the weapon's near end.
const HAND: float = 0.35
const THICKNESS: float = 0.15
## How far up a weapon made in Content Studio the hand is, as a share of its length from its foot.
const HELD_AT: float = 0.12
## The trail begins this far out, lies this high, and is this opaque while it sweeps.
const TRAIL_FROM: float = 1.1
const TRAIL_HEIGHT: float = 0.9
const TRAIL_ALPHA: float = 0.55
const _STEPS: int = 16

var blade: MeshInstance3D
var trail: MeshInstance3D
## The hand the blade is held in, or null while it hangs beside the fighter's plain shape.
var grip: Node3D
## The weapon Content Studio made, shown in the hand in place of the blade, or null.
var model: Node3D

var _blade_mesh: BoxMesh = BoxMesh.new()
var _trail_mesh: ImmediateMesh = ImmediateMesh.new()
var _trail_material: StandardMaterial3D = StandardMaterial3D.new()
## The trail's degrees to either side, and how far out it goes, in metres.
var _half_arc: float
var _reach: float
## The model's skin, and the white laid over it for a moment.
var _model_skin: Array[MeshInstance3D] = []
var _white: StandardMaterial3D
## How solid the model was last shown, so that it is not set again.
var _solid: float = 1.0


func _init(blade_color: Color, half_arc: float, reach: float) -> void:
	_half_arc = half_arc
	_reach = reach
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = blade_color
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


## The weapon Content Studio has chosen for the listed mesh [param listed], lying along -Z at its
## listed length with the hand's place at the origin: it is made standing, its foot the end that
## is held. Null while none is chosen, and null with a warning when the choice cannot be shown.
static func model_of(
	listed: StringName,
	studio_folder: String = StudioProject.folder(),
	list_folder: String = MeshList.FOLDER
) -> Node3D:
	var length: float = MeshList.height_of(listed, list_folder)
	if length <= 0.0:
		push_warning("HeldWeapon: %s is not on the mesh list" % listed)
		return null
	var choice: Dictionary = StudioModel.choice(studio_folder, listed)
	if choice.is_empty():
		return null
	var scene: PackedScene = null
	if choice.has("path") and ResourceLoader.exists(choice["path"]):
		scene = load(choice["path"]) as PackedScene
	var root: Node = scene.instantiate() if scene != null else null
	var made: Node3D = root as Node3D
	var bounds: AABB = StudioModel.bounds(made) if made != null else AABB()
	if bounds.size.y <= 0.0:
		if root != null:
			root.free()
		push_warning("HeldWeapon: %s cannot be shown" % choice.get("path", choice.get("error")))
		return null
	var held: Vector3 = bounds.get_center()
	held.y = bounds.position.y + bounds.size.y * HELD_AT
	var holder: Node3D = Node3D.new()
	holder.name = "Model"
	# What points up in the model points along -Z in the hand.
	holder.basis = Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * length / bounds.size.y)
	holder.position = -(holder.basis * held)
	holder.add_child(made)
	return holder


## Puts the weapon in [param hand], whose -Z is the way a blade points. From then on the hand says
## where it is, and a pose only how long the plain blade is. With [param made], a weapon from
## [method model_of], that is shown and the plain blade is hidden.
func hold_in(hand: Node3D, made: Node3D = null) -> void:
	grip = hand
	blade.get_parent().remove_child(blade)
	grip.add_child(blade)
	_reach_out(_blade_mesh.size.z)
	model = made
	if model == null:
		return
	grip.add_child(model)
	blade.visible = false
	_model_skin.assign(model.find_children("*", "MeshInstance3D", true, false))


## Shows the model [param alpha] solid, and without a shadow when it is not whole.
func fade(alpha: float) -> void:
	if alpha == _solid:
		return
	_solid = alpha
	for skin: MeshInstance3D in _model_skin:
		skin.transparency = 1.0 - alpha
		skin.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if alpha >= 1.0
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)


## Lays white over the model, or takes it off.
func _whiten(white: bool) -> void:
	if _model_skin.is_empty() or (_model_skin[0].material_overlay != null) == white:
		return
	if _white == null:
		_white = StandardMaterial3D.new()
		_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for skin: MeshInstance3D in _model_skin:
		skin.material_overlay = _white if white else null


func _pose(degrees: float, length: float, height: float) -> void:
	if grip != null:
		_reach_out(length)
		return
	var turn: Basis = Basis(Vector3.UP, -deg_to_rad(degrees))
	_blade_mesh.size = Vector3(THICKNESS, THICKNESS, length)
	blade.transform = Transform3D(
		turn, turn * Vector3(0.0, 0.0, -(HAND + length / 2.0)) + Vector3.UP * height
	)


## The blade in the hand, [param length] metres out from it.
func _reach_out(length: float) -> void:
	_blade_mesh.size = Vector3(THICKNESS, THICKNESS, length)
	blade.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -length / 2.0))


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
		var degrees: float = _half_arc * (1.0 - 2.0 * share * float(step) / _STEPS)
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(degrees))
		for far: float in [TRAIL_FROM, _reach]:
			_trail_mesh.surface_add_vertex(way * far + Vector3.UP * TRAIL_HEIGHT)
	_trail_mesh.surface_end()
