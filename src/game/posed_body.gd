class_name PosedBody
extends RefCounted
## Lays a [BodyPose] on a humanoid's skeleton over the movement it is in: the hips sink, the trunk
## and head turn, the legs bend so that the ankles stay where that movement has them, and the arms
## point as the posture says, or reach for the floor.

## How the lean of the trunk is shared out, from the hips up, and the nod of the head. Leaning
## back, the hips stay, or the legs could not reach the feet.
const TRUNK: Dictionary[String, float] = {
	"Hips": 0.3, "Spine": 0.25, "Chest": 0.25, "UpperChest": 0.2
}
const NECK: Dictionary[String, float] = {"Neck": 0.4, "Head": 0.6}
## How the lean to a side and a hit's jolt are shared out: above the hips, which stay.
const BACK: Dictionary[String, float] = {"Spine": 0.4, "Chest": 0.35, "UpperChest": 0.25}
## How high a foot put forward is lifted, as a share of how far it goes.
const LIFTED: float = 0.25
const SIDES: Array[String] = ["Left", "Right"]
const LIMBS: Array[String] = [
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
]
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
## The figure's space as the skeleton has it.
var _from_figure: Basis
var _writes: BoneWrites


## [param to_figure] takes the skeleton's space to that of the figure, which faces -Z.
func _init(skeleton: Skeleton3D, to_figure: Transform3D, writes: BoneWrites) -> void:
	_skeleton = skeleton
	_writes = writes
	var back: Basis = to_figure.basis.inverse()
	_from_figure = back.orthonormalized()
	_to_side = (back * Vector3.RIGHT).normalized()
	_up = (back * Vector3.UP).normalized()
	_ahead = (back * Vector3.FORWARD).normalized()


## [param stepping] is how far the feet are free for a step, from 0, as in a walk, to 1.
func lay(pose: BodyPose, stepping: float = 1.0) -> void:
	if pose == null or pose.share <= 0.0:
		return
	# A skeleton without its limbs stays as the movement has it.
	if LIMBS.any(func(bone: String) -> bool: return _skeleton.find_bone(bone) < 0):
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
	# Up goes towards the right.
	var aside: Vector3 = _up.cross(_to_side).normalized()
	for bone: String in BACK:
		if pose.roll != 0.0 and _skeleton.find_bone(bone) >= 0:
			var angle: float = deg_to_rad(pose.roll * pose.share) * BACK[bone]
			_turn(_skeleton.find_bone(bone), Basis(aside, angle))
	var floor_at: float = _floor(ankles)
	if stepping > 0.0 and pose.step != 0.0:
		var far: float = (
			pose.step * pose.share * stepping * _length("LeftUpperLeg", "LeftLowerLeg", "LeftFoot")
		)
		ankles[0].origin += _ahead * far + _up * absf(far) * LIFTED
	for side: int in 2:
		_bend_leg(SIDES[side], ankles[side])
	for side: int in 2:
		_move_arm(SIDES[side], pose, ankles, floor_at)
	_turn_blade(pose)


## Turns the upper body by a hit's jolt, over whatever it is in: [param trunk] and, beyond it,
## [param head], each an axis times its radians in the figure's space.
func jolt(trunk: Vector3, head: Vector3) -> void:
	_give(BACK, trunk)
	_give(NECK, head)


func _give(bones: Dictionary[String, float], turn: Vector3) -> void:
	if turn.is_zero_approx():
		return
	var axis: Vector3 = (_from_figure * turn).normalized()
	for bone: String in bones:
		if _skeleton.find_bone(bone) >= 0:
			_turn(_skeleton.find_bone(bone), Basis(axis, turn.length() * bones[bone]))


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
	_writes.place(hips, at)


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
	_writes.rotate(index, local.orthonormalized().get_rotation_quaternion())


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
	var first: Vector3 = pose.upper if side == "Left" else pose.upper_right
	var second: Vector3 = pose.lower if side == "Left" else pose.lower_right
	var upper: Vector3 = out * first.x + _up * first.y + _ahead * first.z
	var lower: Vector3 = out * second.x + _up * second.y + _ahead * second.z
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


## Turns the right hand until the blade it holds, along the hand's +X, points as the posture says.
func _turn_blade(pose: BodyPose) -> void:
	if pose.turned <= 0.0:
		return
	var hand: int = _skeleton.find_bone("RightHand")
	var now: Vector3 = _skeleton.get_bone_global_pose(hand).basis.x.normalized()
	var way: Vector3 = _to_side * pose.blade.x + _up * pose.blade.y + _ahead * pose.blade.z
	var turn := Quaternion(now, way.normalized())
	_turn(hand, Basis(Quaternion.IDENTITY.slerp(turn, pose.turned * pose.share)))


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
