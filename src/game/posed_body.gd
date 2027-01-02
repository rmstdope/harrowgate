class_name PosedBody
extends RefCounted
## Lays a [BodyPose] on a humanoid's skeleton over the movement it is in: the hips sink, the trunk
## and head turn, the legs bend so that the ankles stay where that movement has them, and the arms
## point as the posture says, or reach for the floor. A movement need not move every bone, so what
## was turned is put back before the next frame's posture, and nothing adds up.

## How the lean of the trunk is shared out, from the hips up, and the nod of the head. Leaning
## back, the hips stay, or the legs could not reach the feet.
const TRUNK: Dictionary[String, float] = {
	"Hips": 0.3, "Spine": 0.25, "Chest": 0.25, "UpperChest": 0.2
}
const NECK: Dictionary[String, float] = {"Neck": 0.4, "Head": 0.6}
const SIDES: Array[String] = ["Left", "Right"]
## Where the hands reach on the floor, in lengths of an arm: forward of the ankles, and off the
## middle; and how far above the floor the wrist is, in lengths of a lower arm.
const FORWARD: float = 0.92
const APART: float = 0.34
const FIST: float = 0.3

var _skeleton: Skeleton3D
## The ways of the figure in the skeleton's space.
var _to_side: Vector3
var _up: Vector3
var _ahead: Vector3
## For each bone turned last time, how it was turned before and after, and the same for the place
## of the hips.
var _turned: Dictionary[int, Array] = {}
var _sunk: Array[Vector3] = []


## [param to_figure] takes the skeleton's space to that of the figure, which faces -Z.
func _init(skeleton: Skeleton3D, to_figure: Transform3D) -> void:
	_skeleton = skeleton
	var back: Basis = to_figure.basis.inverse()
	_to_side = (back * Vector3.RIGHT).normalized()
	_up = (back * Vector3.UP).normalized()
	_ahead = (back * Vector3.FORWARD).normalized()


func lay(pose: BodyPose) -> void:
	_put_back()
	if pose == null or pose.share <= 0.0:
		return
	var ankles: Array[Transform3D] = [_at("LeftFoot"), _at("RightFoot")]
	_sink(pose.drop * pose.share * _length("LeftUpperLeg", "LeftLowerLeg", "LeftFoot"))
	var lean: float = deg_to_rad(pose.lean * pose.share)
	for bone: String in TRUNK:
		if lean < 0.0 and bone == "Hips":
			continue
		_nod(bone, lean * TRUNK[bone])
	for bone: String in NECK:
		_nod(bone, deg_to_rad(pose.head * pose.share) * NECK[bone])
	for side: int in 2:
		_bend_leg(SIDES[side], ankles[side])
	var floor_at: float = _floor(ankles)
	for side: int in 2:
		_move_arm(SIDES[side], pose, ankles, floor_at)


## The floor under [param ankles], as a height along up.
func _floor(ankles: Array[Transform3D]) -> float:
	var ankle: int = _skeleton.find_bone("LeftFoot")
	var high: float = _skeleton.get_bone_global_rest(ankle).origin.dot(_up)
	return minf(ankles[0].origin.dot(_up), ankles[1].origin.dot(_up)) - high


func _sink(by: float) -> void:
	var hips: int = _skeleton.find_bone("Hips")
	var at: Vector3 = _skeleton.get_bone_global_pose(hips).origin - _up * by
	var parent: int = _skeleton.get_bone_parent(hips)
	if parent >= 0:
		at = _skeleton.get_bone_global_pose(parent).affine_inverse() * at
	var was: Vector3 = _skeleton.get_bone_pose_position(hips)
	_skeleton.set_bone_pose_position(hips, at)
	_sunk = [was, _skeleton.get_bone_pose_position(hips)]


## What the posture turned and the movement has not since laid its own on goes back.
func _put_back() -> void:
	for index: int in _turned:
		var was: Quaternion = _turned[index][0]
		var wrote: Quaternion = _turned[index][1]
		if _skeleton.get_bone_pose_rotation(index).is_equal_approx(wrote):
			_skeleton.set_bone_pose_rotation(index, was)
	_turned.clear()
	var hips: int = _skeleton.find_bone("Hips")
	if not _sunk.is_empty() and _skeleton.get_bone_pose_position(hips).is_equal_approx(_sunk[1]):
		_skeleton.set_bone_pose_position(hips, _sunk[0])
	_sunk = []


## Turns [param bone] and what hangs from it forward by [param angle], in radians.
func _nod(bone: String, angle: float) -> void:
	var index: int = _skeleton.find_bone(bone)
	if index < 0:
		return
	# Up goes towards ahead.
	var axis: Vector3 = _up.cross(_ahead).normalized()
	_turn(index, Basis(axis, angle))


## Turns the bone of [param index] by [param turn], given in the skeleton's space.
func _turn(index: int, turn: Basis) -> void:
	_face(index, turn * _skeleton.get_bone_global_pose(index).basis)


func _face(index: int, basis: Basis) -> void:
	var parent: int = _skeleton.get_bone_parent(index)
	var local: Basis = basis
	if parent >= 0:
		local = _skeleton.get_bone_global_pose(parent).basis.inverse() * basis
	var was: Quaternion = _skeleton.get_bone_pose_rotation(index)
	if _turned.has(index):
		was = _turned[index][0]
	_skeleton.set_bone_pose_rotation(index, local.orthonormalized().get_rotation_quaternion())
	_turned[index] = [was, _skeleton.get_bone_pose_rotation(index)]


## Turns [param bone] until [param child] lies along [param way] from it.
func _aim(bone: String, child: String, way: Vector3) -> void:
	var from: Vector3 = (_at(child).origin - _at(bone).origin).normalized()
	var to: Vector3 = way.normalized()
	if from.is_zero_approx() or to.is_zero_approx():
		return
	_turn(_skeleton.find_bone(bone), Basis(Quaternion(from, to)))


func _bend_leg(side: String, ankle: Transform3D) -> void:
	var thigh: String = side + "UpperLeg"
	var shin: String = side + "LowerLeg"
	var foot: String = side + "Foot"
	var hip: Vector3 = _at(thigh).origin
	# The knee goes forward, as it did if it was bent already.
	var now: Vector3 = _at(shin).origin - hip
	var pole: Vector3 = now - now.project(ankle.origin - hip) + _ahead * _length(thigh, shin, foot)
	var knee: Vector3 = _joint(hip, ankle.origin, _span(thigh, shin), _span(shin, foot), pole)
	_aim(thigh, shin, knee - hip)
	_aim(shin, foot, ankle.origin - _at(shin).origin)
	_face(_skeleton.find_bone(foot), ankle.basis)


func _move_arm(side: String, pose: BodyPose, ankles: Array[Transform3D], floor_at: float) -> void:
	var out: Vector3 = _to_side * (-1.0 if side == "Left" else 1.0)
	var top: String = side + "UpperArm"
	var fore: String = side + "LowerArm"
	var hand: String = side + "Hand"
	var upper: Vector3 = out * pose.upper.x + _up * pose.upper.y + _ahead * pose.upper.z
	var lower: Vector3 = out * pose.lower.x + _up * pose.lower.y + _ahead * pose.lower.z
	if pose.down > 0.0:
		var shoulder: Vector3 = _at(top).origin
		var arm: float = _length(top, fore, hand)
		var middle: Vector3 = (ankles[0].origin + ankles[1].origin) / 2.0
		var target: Vector3 = middle + out * APART * arm + _ahead * FORWARD * arm
		target += _up * (floor_at + FIST * _span(fore, hand) - target.dot(_up))
		var elbow: Vector3 = _joint(
			shoulder, target, _span(top, fore), _span(fore, hand), out - _ahead * 0.3
		)
		upper = upper.normalized().slerp((elbow - shoulder).normalized(), pose.down)
		lower = lower.normalized().slerp((target - elbow).normalized(), pose.down)
	_aim_part(top, fore, upper, pose.share)
	_aim_part(fore, hand, lower, pose.share)


## Aims [param bone], but only [param share] of the way from where it points now.
func _aim_part(bone: String, child: String, way: Vector3, share: float) -> void:
	var from: Vector3 = (_at(child).origin - _at(bone).origin).normalized()
	_aim(bone, child, from.slerp(way.normalized(), share))


## Where the middle joint of a limb goes: [param first] from [param root] and [param second] from
## [param target], or as near as they reach, bent towards [param pole].
static func _joint(
	root: Vector3, target: Vector3, first: float, second: float, pole: Vector3
) -> Vector3:
	var way: Vector3 = target - root
	var far: float = clampf(way.length(), absf(first - second) + 0.0001, (first + second) * 0.9999)
	var along: Vector3 = way.normalized()
	var aside: Vector3 = (pole - pole.project(along)).normalized()
	var cosine: float = clampf(
		(first * first + far * far - second * second) / (2.0 * first * far), -1.0, 1.0
	)
	return root + (along * cosine + aside * sqrt(1.0 - cosine * cosine)) * first


func _at(bone: String) -> Transform3D:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))


## From one joint to the next.
func _span(bone: String, child: String) -> float:
	return _at(bone).origin.distance_to(_at(child).origin)


## The two bones of a limb together.
func _length(top: String, middle: String, end: String) -> float:
	return _span(top, middle) + _span(middle, end)
