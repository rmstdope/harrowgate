class_name PersonFigure
extends Node3D
## A rigged humanoid from Content Studio, standing on the ground at its listed height, facing -Z
## as the other figures do, and moved by the shared animations.

## The shared movements [D15].
const LIBRARY := "res://assets/animation/ual1_standard.glb"
const STAND: StringName = &"Idle"
const WALK: StringName = &"Walk"
## The bones the game relies on, by the names the bone map gives them.
const BONES: PackedStringArray = ["Hips", "LeftFoot", "RightFoot"]
## Seconds one movement fades into the other.
const BLEND: float = 0.2
## How often the walk is looked at to measure the ground it covers.
const SAMPLES: int = 40

var player: AnimationPlayer

var _skeleton: Skeleton3D
## Metres a second the walk covers as it was made, on this body.
var _stride: float = 0.0
## The model's holder, the height it was put at for the rest pose, and the skeleton in the
## figure's space with it there.
var _holder: Node3D
var _rest_height: float = 0.0
var _to_figure: Transform3D
## The skin of the feet: for each point, what moves it, as bone, weight and the place from it.
var _soles: Array[Array] = []


## The figure of the scene at [param path], or null when it cannot be shown or cannot move.
static func create(path: String, height: float) -> PersonFigure:
	var clips: AnimationLibrary = _clips()
	if clips == null or not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var model: Node3D = scene.instantiate() as Node3D
	if model == null:
		return null
	var skeleton: Skeleton3D = model.find_child("GeneralSkeleton", true, false) as Skeleton3D
	var bounds: AABB = StudioModel.bounds(model)
	if skeleton == null or not _has_bones(skeleton) or bounds.size.y <= 0.0:
		model.free()
		return null
	var figure: PersonFigure = PersonFigure.new()
	figure._skeleton = skeleton
	figure._hold(model, bounds, height)
	figure.player = AnimationPlayer.new()
	figure.player.add_animation_library(&"", clips)
	model.add_child(figure.player)
	return figure


func _ready() -> void:
	_stride = _measure_stride()
	_to_figure = global_transform.affine_inverse() * _skeleton.global_transform
	_soles = _sole_points()
	# The movements are made for another body, and point the toes into the floor or leave the
	# shoes above it.
	player.mixer_applied.connect(_stand_on_the_floor)
	stand()


func stand() -> void:
	player.play(STAND, BLEND)


## Walks, the legs going as fast as the ground passes at [param speed], in metres a second.
func walk(speed: float) -> void:
	player.play(WALK, BLEND, speed / _stride if _stride > 0.0 else 1.0)


static func _clips() -> AnimationLibrary:
	if not ResourceLoader.exists(LIBRARY):
		return null
	var scene: PackedScene = load(LIBRARY) as PackedScene
	if scene == null:
		return null
	var root: Node = scene.instantiate()
	var players: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	var clips: AnimationLibrary = null
	if not players.is_empty():
		clips = (players[0] as AnimationPlayer).get_animation_library(&"")
	root.free()
	if clips == null or not clips.has_animation(STAND) or not clips.has_animation(WALK):
		return null
	return clips


static func _has_bones(skeleton: Skeleton3D) -> bool:
	for bone: String in BONES:
		if skeleton.find_bone(bone) < 0:
			return false
	return true


## The model, its middle over the figure's place, its lowest point on the ground, turned round: a
## humanoid is made facing +Z.
func _hold(model: Node3D, bounds: AABB, height: float) -> void:
	var scaled: float = height / bounds.size.y
	var foot: Vector3 = bounds.get_center()
	foot.y = bounds.position.y
	var holder: Node3D = Node3D.new()
	_holder = holder
	holder.name = "Model"
	holder.basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * scaled)
	holder.position = -(holder.basis * foot)
	holder.add_child(model)
	add_child(holder)
	_rest_height = holder.position.y


## The ground speed of the walk: how fast the lower foot goes back under the body.
func _measure_stride() -> float:
	var feet: PackedInt32Array = [_skeleton.find_bone("LeftFoot"), _skeleton.find_bone("RightFoot")]
	var to_figure: Transform3D = global_transform.affine_inverse() * _skeleton.global_transform
	player.play(WALK)
	var length: float = player.current_animation_length
	var spots: Array[PackedVector3Array] = []
	for sample: int in SAMPLES + 1:
		player.seek(length * sample / SAMPLES, true)
		var here: PackedVector3Array = []
		for foot: int in feet:
			here.append(to_figure * _skeleton.get_bone_global_pose(foot).origin)
		spots.append(here)
	player.stop()
	# The middle one of the speeds, as the steps where the weight changes feet are far off.
	var speeds: Array[float] = []
	for sample: int in SAMPLES:
		var left: float = spots[sample][0].y + spots[sample + 1][0].y
		var right: float = spots[sample][1].y + spots[sample + 1][1].y
		var planted: int = 0 if left < right else 1
		# The figure faces -Z, so the ground goes by towards +Z.
		var back: float = spots[sample + 1][planted].z - spots[sample][planted].z
		if back > 0.0:
			speeds.append(back * SAMPLES / length)
	speeds.sort()
	return speeds[speeds.size() / 2] if not speeds.is_empty() else 0.0


## Puts the lowest point of the soles, as posed now, on the ground.
func _stand_on_the_floor() -> void:
	var lowest: float = INF
	for point: Array in _soles:
		var at: Vector3 = Vector3.ZERO
		for influence: Array in point:
			var bone: int = influence[0]
			var weight: float = influence[1]
			var from_bone: Vector3 = influence[2]
			at += weight * (_skeleton.get_bone_global_pose(bone) * from_bone)
		lowest = minf(lowest, (_to_figure * at).y)
	if is_finite(lowest):
		_holder.position.y = _rest_height - lowest


## The points of the skin no higher than twice the ankle at rest: the boots, whatever moves them.
func _sole_points() -> Array[Array]:
	var ankle: float = _skeleton.get_bone_global_rest(_skeleton.find_bone("LeftFoot")).origin.y
	var soles: Array[Array] = []
	for body: MeshInstance3D in _holder.find_children("*", "MeshInstance3D", true, false):
		var skin: Skin = body.skin
		if skin == null:
			continue
		for surface: int in body.mesh.get_surface_count():
			var arrays: Array = body.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = binds.size() / points.size()
			for point: int in points.size():
				var moved_by: Array[Array] = []
				var at_rest: float = 0.0
				for influence: int in range(point * per, point * per + per):
					var weight: float = weights[influence]
					if weight <= 0.0:
						continue
					var bind: int = binds[influence]
					var bone: int = skin.get_bind_bone(bind)
					if bone < 0:
						bone = _skeleton.find_bone(skin.get_bind_name(bind))
					var from_bone: Vector3 = skin.get_bind_pose(bind) * points[point]
					at_rest += weight * (_skeleton.get_bone_global_rest(bone) * from_bone).y
					moved_by.append([bone, weight, from_bone])
				if at_rest < ankle * 2.0:
					soles.append(moved_by)
	return soles
