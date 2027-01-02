class_name PersonFigure
extends Node3D
## A rigged humanoid from Content Studio, standing on the ground at its listed height, facing -Z
## as the other figures do, and moved by the shared animations.

## The shared movements [D15].
const LIBRARY := "res://assets/animation/ual1_standard.glb"
const STAND: StringName = &"Idle"
const WALK: StringName = &"Walk"
## The bones the game relies on, by the names the bone map gives them.
const BONES: PackedStringArray = ["Hips", "LeftFoot", "RightFoot", "RightHand"]
## The shared movement of a blow, the seconds into it at which the weapon is raised and at which
## it is down in front.
const BLOW: StringName = &"Sword_Attack"
const RAISED: float = 0.33
const DOWN: float = 0.5
## The bones a blow or a guard moves: the arms, and the body above the hips. The legs go on
## standing or walking.
const ARMS: PackedStringArray = [
	"Spine",
	"Chest",
	"UpperChest",
	"Neck",
	"Head",
	"LeftShoulder",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightShoulder",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
]
## Seconds the arms take into a blow or a guard, and out of it.
const ARMS_BLEND: float = 0.08
## Seconds one movement fades into the other.
const BLEND: float = 0.2
## How often the walk is looked at to measure the ground it covers.
const SAMPLES: int = 40
## Degrees from straight down, and the turns about it at each, in which the outside of a boot is
## looked for.
const TIPS: Array[float] = [10.0, 20.0, 30.0, 45.0, 60.0, 80.0]
const TURNS: int = 16
## Metres a second from which it is shown walking, and under which a walker is shown standing:
## apart, so that one going slowly along a wall does not change at every tick.
const WALKING_FROM: float = 0.3
const STANDING_UNDER: float = 0.15
## Writes how near the figure is at each pixel and colours nothing. Laid down before a faded
## figure is coloured, it leaves only the nearest surface to show, so that a far arm or a leg
## does not show through the body. Both sides, as the meshes are made double sided.
const DEPTH_SHADER: String = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;
void fragment() {
	ALPHA = 0.0;
}
"""

var player: AnimationPlayer
## What a weapon is held in: at the right hand, its -Z the way a blade points, and not scaled with
## the model.
var grip: Node3D
## The shared movement the arms are held in, or none, and the seconds into it.
var arms: StringName = &""
var arms_at: float = 0.0
## The posture laid over the movement it is in, or null.
var pose: BodyPose
## The parry is held up, in the guard across the body.
var guarding: bool = false
## How far the arms have gone into the guard, from 0 to 1, and the metres between the wrists there.
var guard_share: float = 0.0
var hands_apart: float = 0.0

var _skeleton: Skeleton3D
var _posing: PosedBody
## Metres a second the walk covers as it was made, on this body.
var _stride: float = 0.0
## The model's holder, the height it was put at for the rest pose, and the skeleton in the
## figure's space with it there.
var _holder: Node3D
var _rest_height: float = 0.0
var _to_figure: Transform3D
## The outside of the skin of the boots, the left one's points and the right one's: for each
## point, what moves it, as bone, weight and the place from it.
var _soles: Array[Array] = [[], []]
var _ankles: PackedInt32Array = []
## Its skin, the colour laid over it, and whether it is shown walking.
var _bodies: Array[MeshInstance3D] = []
var _wash: StandardMaterial3D
var _depth: ShaderMaterial
var _walking: bool = false
## How far the feet are free for a posture's step, from 0 while it walks to 1.
var _stepping: float = 1.0
## What it was last washed with and how solid it was last shown, so that neither is set again.
var _tinted: Color = Color(Color.WHITE, 0.0)
var _solid: float = 1.0
## How far the arms have gone into [member arms], from 0 to 1, and the movement they are in or
## are leaving.
var _arms_share: float = 0.0
var _arms_clip: StringName = &""
## The movement the arms were in when they were asked into another, the seconds into it, and how
## far they have gone over, from 0 to 1.
var _arms_were: StringName = &""
var _arms_were_at: float = 0.0
var _arms_over: float = 1.0
## For each shared movement the arms have been in, what moves them: the track of each bone.
var _arm_tracks: Dictionary[StringName, Dictionary] = {}
## The duck and slide: how far down it is, from 0 to 1, the level way it goes in the figure's
## space, and which leg reaches that way.
var _slide: SlidePose
var _writes: BoneWrites
## The guard and the rock of a stopped blow: how far, which way in the figure's space, and the turn
## about the up axis.
var _parry: ParryPose
var _rocked: float = 0.0
var _rock_away: Vector3 = Vector3.ZERO
var _rock_turn: float = 0.0
var _slide_depth: float = 0.0
var _slide_way: Vector3 = Vector3.FORWARD
var _slide_right: bool = false
## The fall under way, or null; the level way it goes in the figure's space, and its seconds.
var _fall: LimpPose
var _fall_way: Vector3 = Vector3.BACK
var _fallen_for: float = 0.0
## The outside of the whole skin, as [member _soles] has the boots'.
var _outline: Array[Array] = []
## What a hit turns the trunk and the head by.
var _jolt: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


## The person Content Studio has chosen for the listed mesh [param listed], at its listed height.
## Null while none is chosen, and null with a warning when the choice cannot be shown.
static func chosen(
	listed: StringName,
	studio_folder: String = StudioProject.folder(),
	list_folder: String = MeshList.FOLDER
) -> PersonFigure:
	var height: float = MeshList.height_of(listed, list_folder)
	if height <= 0.0:
		push_warning("PersonFigure: %s is not on the mesh list" % listed)
		return null
	var choice: Dictionary = StudioModel.choice(studio_folder, listed)
	if choice.is_empty():
		return null
	if choice.has("error"):
		push_warning("PersonFigure: %s" % choice["error"])
		return null
	var figure: PersonFigure = create(choice["path"], height)
	if figure == null:
		push_warning("PersonFigure: %s cannot be shown as a person who moves" % choice["path"])
	return figure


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
	figure._add_grip()
	return figure


func _ready() -> void:
	_stride = _measure_stride()
	_to_figure = global_transform.affine_inverse() * _skeleton.global_transform
	_ankles = [_skeleton.find_bone("LeftFoot"), _skeleton.find_bone("RightFoot")]
	_find_soles()
	_writes = BoneWrites.new(_skeleton)
	_slide = SlidePose.new(_skeleton, _writes)
	_parry = ParryPose.new(_skeleton, _writes)
	hands_apart = _parry.hands_apart(_to_figure)
	_posing = PosedBody.new(_skeleton, _to_figure, _writes)
	# The movements are made for another body, and point the toes into the floor or leave the
	# shoes above it.
	player.mixer_applied.connect(_posed)
	var hand: Node3D = grip.get_parent()
	grip.scale = Vector3.ONE / (global_basis.inverse() * hand.global_basis).get_scale().x
	stand()


func _process(delta: float) -> void:
	_stepping = move_toward(_stepping, 0.0 if _walking else 1.0, delta / BLEND)
	var towards: float = 0.0 if arms == &"" else 1.0
	_arms_share = move_toward(_arms_share, towards, delta / ARMS_BLEND)
	_arms_over = move_toward(_arms_over, 1.0, delta / ARMS_BLEND)
	guard_share = move_toward(guard_share, 1.0 if guarding else 0.0, delta / ARMS_BLEND)


## How many points of the skin of the left boot (0) or the right (1) are looked at every frame.
func sole_points(side: int) -> int:
	return _soles[side].size()


func stand() -> void:
	player.play(STAND, BLEND)


## Walks, the legs going as fast as the ground passes at [param speed], in metres a second.
func walk(speed: float) -> void:
	player.play(WALK, BLEND, speed / _stride if _stride > 0.0 else 1.0)


## The arms drawn back for a blow, [param share] of the way, from 0 to 1.
func draw(share: float) -> void:
	_hold_arms(BLOW, RAISED * clampf(share, 0.0, 1.0))


## The arms [param since] seconds after the strike: down in front when the sweep is over.
func strike(since: float) -> void:
	_hold_arms(BLOW, lerpf(RAISED, DOWN, clampf(since / HeldWeapon.SWEEP, 0.0, 1.0)))


## The weapon across the body in both hands: the parry.
func guard() -> void:
	arms = &""
	guarding = true


## Rocks the upper body [param amount] of the way, from 0 to 1, swayed [param away] (level, in the
## figure's space, as long as it is swayed) and turned [param turn] radians about the up axis.
func rock(amount: float, away: Vector3, turn: float) -> void:
	_rocked = amount
	_rock_away = away
	_rock_turn = turn


## The arms go back to standing or walking.
func free_arms() -> void:
	arms = &""
	guarding = false


## Ducks and slides along [param way], level and in the figure's space, [param depth] of the way
## down, from 0 to 1. None ends it. The leg on the side of the way leads, and goes on leading
## while the slide lasts, however the figure is turned.
func slide(way: Vector3, depth: float) -> void:
	if _slide_depth <= 0.0 and depth > 0.0:
		_slide_right = way.x > 0.1
	_slide_way = way
	_slide_depth = clampf(depth, 0.0, 1.0)


## The upper body and the head turned by a hit, each an axis times its radians in the figure's
## space [Jolt].
func jolt(trunk: Vector3, head: Vector3) -> void:
	_jolt = [trunk, head]


## Goes limp from the posture it is in, [param away], level and in the figure's space. It goes on
## from there with [method fall_at], and lies until [method stand_up].
func fall(away: Vector3) -> void:
	if _fall != null:
		return
	_fall = LimpPose.new(_skeleton)
	_fall_way = away
	_fallen_for = 0.0


## [param seconds] after the blow that beat it.
func fall_at(seconds: float) -> void:
	_fallen_for = seconds


## Stands again, with nothing left of the fall.
func stand_up() -> void:
	if _fall == null:
		return
	_fall = null
	_skeleton.reset_bone_poses()


## Walks or stands, by the ground it covers: [param speed] in metres a second.
func show_speed(speed: float) -> void:
	var walking: bool = speed >= (STANDING_UNDER if _walking else WALKING_FROM)
	if walking:
		walk(speed)
	elif _walking:
		stand()
	_walking = walking


## Its skin as posed now, standing still: a skeleton of its own with no movements and nothing in
## the hand, to be placed at [method skeleton_transform]. The caller's to free.
func still() -> Skeleton3D:
	var copy: Skeleton3D = Skeleton3D.new()
	for bone: int in _skeleton.get_bone_count():
		copy.add_bone(_skeleton.get_bone_name(bone))
	for bone: int in _skeleton.get_bone_count():
		copy.set_bone_parent(bone, _skeleton.get_bone_parent(bone))
		copy.set_bone_rest(bone, _skeleton.get_bone_rest(bone))
		copy.set_bone_pose(bone, _skeleton.get_bone_pose(bone))
	var from_skeleton: Transform3D = _skeleton.global_transform.affine_inverse()
	for body: MeshInstance3D in _bodies:
		var skin: MeshInstance3D = MeshInstance3D.new()
		skin.mesh = body.mesh
		skin.skin = body.skin
		skin.transform = from_skeleton * body.global_transform
		skin.skeleton = NodePath("..")
		copy.add_child(skin)
	return copy


## Where its skeleton is in the world.
func skeleton_transform() -> Transform3D:
	return _skeleton.global_transform


## Lays [param color] over the whole figure, as far as its alpha says. None takes it off.
func tint(color: Color) -> void:
	if color == _tinted:
		return
	_tinted = color
	if color.a > 0.0:
		if _wash == null:
			_wash = StandardMaterial3D.new()
			_wash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_wash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wash.albedo_color = color
	_lay_over()


## Shows it [param alpha] solid, and without a shadow when it is not whole.
func fade(alpha: float) -> void:
	if alpha == _solid:
		return
	_solid = alpha
	for skin: MeshInstance3D in _bodies:
		skin.transparency = 1.0 - alpha
		skin.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if alpha >= 1.0
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
	_lay_over()


## What lies over the skin: the wash, and under it the depth while it is not whole.
func _lay_over() -> void:
	var over: Material = _wash if _tinted.a > 0.0 else null
	if _solid < 1.0:
		if _depth == null:
			var shader: Shader = Shader.new()
			shader.code = DEPTH_SHADER
			_depth = ShaderMaterial.new()
			_depth.shader = shader
			# Drawn before everything seen through at priority 0, not only this figure's skin, so one
			# of those standing behind is hidden where the figure covers it: for the length of a fade.
			_depth.render_priority = -1
		_depth.next_pass = over
		over = _depth
	for skin: MeshInstance3D in _bodies:
		skin.material_overlay = over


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
	if clips == null:
		return null
	for needed: StringName in [STAND, WALK, BLOW]:
		if not clips.has_animation(needed):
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
	_bodies.assign(holder.find_children("*", "MeshInstance3D", true, false))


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


func _hold_arms(clip: StringName, at: float) -> void:
	# From one movement straight into another, they go over from where they were.
	if clip != _arms_clip and _arms_share > 0.0:
		_arms_were = _arms_clip
		_arms_were_at = arms_at
		_arms_over = 0.0
	guarding = false
	arms = clip
	arms_at = at
	_arms_clip = clip


## The hand a weapon is held in, its -Z along the closed hand's +X, where a blade points.
func _add_grip() -> void:
	var hand: BoneAttachment3D = BoneAttachment3D.new()
	hand.name = "Hand"
	_skeleton.add_child(hand)
	hand.bone_name = "RightHand"
	grip = Node3D.new()
	grip.name = "Grip"
	grip.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	hand.add_child(grip)


## The movement has been laid on the skeleton: what was written over the last one goes back, then
## the arms, the parry, the slide or the posture, and the feet.
func _posed() -> void:
	_writes.put_back()
	_move_arms()
	var jolted: Callable = _posing.jolt.bind(_jolt[0], _jolt[1])
	var parrying: bool = guard_share > 0.0 or _rocked > 0.0
	if parrying:
		_parry.apply(_to_figure, guard_share, _rocked, _rock_away, _rock_turn, jolted)
	if _slide_depth > 0.0:
		_slide.apply(_to_figure, _slide_way, _slide_right, _slide_depth)
	_posing.lay(pose, _stepping)
	if not parrying:
		jolted.call()
	if _fall != null:
		_fall.apply(_to_figure, _fall_way, _fallen_for, Topple.FALL)
		_lie_on_the_floor()
	else:
		_stand_on_the_floor()


## Puts the lowest point of the whole body on the ground.
func _lie_on_the_floor() -> void:
	if not is_visible_in_tree():
		return
	var lowest: float = _lowest_of(_outline).y
	if is_finite(lowest):
		_holder.position.y = _rest_height - lowest


## Turns the bones of the arms towards where [member _arms_clip] has them, as far as the arms
## have gone into it. The movement laid on the skeleton is what they are turned from.
func _move_arms() -> void:
	if _arms_share <= 0.0:
		return
	var clip: Animation = player.get_animation(_arms_clip)
	var tracks: Dictionary[int, int] = _tracks_of(_arms_clip, clip)
	var going_over: bool = _arms_over < 1.0
	var was: Animation = player.get_animation(_arms_were) if going_over else null
	var was_tracks: Dictionary[int, int] = {}
	if going_over:
		was_tracks = _tracks_of(_arms_were, was)
	for bone: int in tracks:
		var to: Quaternion = clip.rotation_track_interpolate(tracks[bone], arms_at)
		if was_tracks.has(bone):
			var before: Quaternion = was.rotation_track_interpolate(was_tracks[bone], _arms_were_at)
			to = before.slerp(to, _arms_over)
		var from: Quaternion = _skeleton.get_bone_pose_rotation(bone)
		_skeleton.set_bone_pose_rotation(bone, from.slerp(to, _arms_share))


func _tracks_of(title: StringName, clip: Animation) -> Dictionary[int, int]:
	if _arm_tracks.has(title):
		return _arm_tracks[title]
	var found: Dictionary[int, int] = {}
	for track: int in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path: NodePath = clip.track_get_path(track)
		if path.get_subname_count() == 0 or not path.get_subname(0) in ARMS:
			continue
		var bone: int = _skeleton.find_bone(path.get_subname(0))
		if bone >= 0:
			found[bone] = track
	_arm_tracks[title] = found
	return found


## Puts the sole of the planted foot, the one with the lower ankle, on the ground, and tips the
## other one up where it would go through it.
func _stand_on_the_floor() -> void:
	# Nobody sees where the feet of one that is gone are.
	if not is_visible_in_tree():
		return
	var left: float = _skeleton.get_bone_global_pose(_ankles[0]).origin.y
	var right: float = _skeleton.get_bone_global_pose(_ankles[1]).origin.y
	var planted: int = 0 if left < right else 1
	var lowest: float = _lowest(planted).y
	if not is_finite(lowest):
		return
	_holder.position.y = _rest_height - lowest
	# Twice, as tipping it can make another point the lowest.
	for turn: int in 2:
		_tip_up(1 - planted, lowest)


## Turns the foot of [param side] about its ankle until its lowest point is no lower than
## [param floor_at], in the figure's space.
func _tip_up(side: int, floor_at: float) -> void:
	var low: Vector3 = _lowest(side)
	var depth: float = floor_at - low.y
	if not depth > 0.0:
		return
	var ankle: Transform3D = _skeleton.get_bone_global_pose(_ankles[side])
	var out: Vector3 = low - _to_figure * ankle.origin
	var level: Vector3 = Vector3(out.x, 0.0, out.z)
	if level.is_zero_approx():
		return
	var reach: float = out.length()
	var angle: float = asin(clampf((out.y + depth) / reach, -1.0, 1.0)) - asin(out.y / reach)
	var axis: Vector3 = level.cross(Vector3.UP).normalized()
	var turned: Basis = Basis((_to_figure.basis.inverse() * axis).normalized(), angle) * ankle.basis
	var parent: int = _skeleton.get_bone_parent(_ankles[side])
	var local: Basis = _skeleton.get_bone_global_pose(parent).basis.inverse() * turned
	_skeleton.set_bone_pose_rotation(_ankles[side], local.get_rotation_quaternion())


## The lowest point of the boot of [param side], in the figure's space with the model at its rest
## height, as posed now.
func _lowest(side: int) -> Vector3:
	return _lowest_of(_soles[side])


func _lowest_of(points: Array) -> Vector3:
	var lowest: Vector3 = Vector3(0.0, INF, 0.0)
	for point: Array in points:
		var at: Vector3 = Vector3.ZERO
		for influence: Array in point:
			var bone: int = influence[0]
			var weight: float = influence[1]
			var from_bone: Vector3 = influence[2]
			at += weight * (_skeleton.get_bone_global_pose(bone) * from_bone)
		at = _to_figure * at
		if at.y < lowest.y:
			lowest = at
	return lowest


## Keeps the points of the skin that can be the lowest of a boot, and those that can be the lowest
## of a body that lies. The boots are the points no higher than twice the ankle at rest, whatever
## moves them, each on the side that moves it most. It is not exact, as they are looked for in the
## rest pose and in a few directions: a lower point left out has been seen to change the floor by a
## few millimetres.
func _find_soles() -> void:
	var ankle: float = _skeleton.get_bone_global_rest(_ankles[0]).origin.y
	var boots: Outside = Outside.new(_downward())
	var whole: Outside = Outside.new(_all_round())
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
				var at_rest: Vector3 = Vector3.ZERO
				var most: float = 0.0
				var mover: int = 0
				for influence: int in range(point * per, point * per + per):
					var weight: float = weights[influence]
					if weight <= 0.0:
						continue
					var bind: int = binds[influence]
					var bone: int = skin.get_bind_bone(bind)
					if bone < 0:
						bone = _skeleton.find_bone(skin.get_bind_name(bind))
					var from_bone: Vector3 = skin.get_bind_pose(bind) * points[point]
					at_rest += weight * (_skeleton.get_bone_global_rest(bone) * from_bone)
					moved_by.append([bone, weight, from_bone])
					if weight > most:
						most = weight
						mover = bone
				whole.look(mover, at_rest, moved_by)
				if at_rest.y < ankle * 2.0:
					boots.look(mover, at_rest, moved_by)
	var kept: Dictionary[int, Array] = boots.points()
	for mover: int in kept:
		_soles[1 if _skeleton.get_bone_name(mover).begins_with("Right") else 0].append_array(
			kept[mover]
		)
	for found: Array in whole.points().values():
		_outline.append_array(found)


## Straight down, and the directions tipped from it all round.
static func _downward() -> PackedVector3Array:
	var ways: PackedVector3Array = [Vector3.DOWN]
	for tip: float in TIPS:
		var tipped: Vector3 = Vector3.DOWN.rotated(Vector3.RIGHT, deg_to_rad(tip))
		for turn: int in TURNS:
			ways.append(tipped.rotated(Vector3.UP, TAU * turn / TURNS))
	return ways


## The directions to the faces, edges and corners of a cube.
static func _all_round() -> PackedVector3Array:
	var ways: PackedVector3Array = []
	for x: int in [-1, 0, 1]:
		for y: int in [-1, 0, 1]:
			for z: int in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					ways.append(Vector3(x, y, z).normalized())
	return ways


## The furthest out of the points each bone moves most, in each of a set of directions: by bone, as
## one bone bends against another.
class Outside:
	var _ways: PackedVector3Array
	var _furthest: Dictionary[int, PackedFloat32Array] = {}
	var _found: Dictionary[int, Array] = {}

	func _init(ways: PackedVector3Array) -> void:
		_ways = ways

	## Takes the point [param moved_by] that is at [param at_rest], moved most by [param mover].
	func look(mover: int, at_rest: Vector3, moved_by: Array[Array]) -> void:
		if not _furthest.has(mover):
			var none: PackedFloat32Array = []
			none.resize(_ways.size())
			none.fill(-INF)
			_furthest[mover] = none
			var empty: Array = []
			empty.resize(_ways.size())
			_found[mover] = empty
		for way: int in _ways.size():
			var out: float = at_rest.dot(_ways[way])
			if out > _furthest[mover][way]:
				_furthest[mover][way] = out
				_found[mover][way] = moved_by

	## The points found, by the bone that moves them most, each once.
	func points() -> Dictionary[int, Array]:
		var kept: Dictionary[int, Array] = {}
		for mover: int in _found:
			var these: Array = []
			for point: Variant in _found[mover]:
				# The same point is often the furthest in several directions.
				if (
					point != null
					and not these.any(func(other: Array) -> bool: return is_same(other, point))
				):
					these.append(point)
			kept[mover] = these
		return kept
