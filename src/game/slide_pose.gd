class_name SlidePose
extends RefCounted
## A duck and slide, laid over whatever a movement has put on a humanoid skeleton: the hips low,
## one leg reaching the way it slides and the other behind, the back well forward, the head up,
## the left hand almost on the floor and the right one held low in front. The library of shared
## movements has none. Everything is worked out in the figure's space, which faces -Z.

## Shares of the height of the hips at rest: how low they go, and how far from under them the foot
## ahead is put.
const LOW: float = 0.4
const AHEAD: float = 0.66
const BEHIND: float = 0.76
## The share of its length a leg reaching behind the body is stretched to: nearly straight, as a
## knee bent in it would go into the floor.
const STRAIGHT: float = 0.995
## How far each foot is to its own side, in the same shares.
const APART: float = 0.08
## Degrees each bone of the back bends forward, most of them low down so that the whole back leans
## about 60, and each of the neck and head back again.
const BACK: Dictionary[String, float] = {"Spine": 44.0, "Chest": 10.0, "UpperChest": 6.0}
const HEAD: Array[String] = ["Neck", "Head"]
const HEAD_LIFT: float = 28.0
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
## Where the hands are put from their shoulders, in the same shares, and the floor the free one
## reaches for, in metres.
const FREE_HAND := Vector3(-0.15, 0.0, -0.15)
## The free wrist stops this many lengths of the hand above the floor, as the fingers hang below it.
const FINGERS: float = 1.6
## The length of a hand that has no finger bones to measure, in metres.
const HAND_LENGTH: float = 0.1
const WEAPON_HAND := Vector3(0.1, -0.4, -0.4)
## The way the blade points.
const BLADE := Vector3(0.25, -0.1, -1.0)

var _skeleton: Skeleton3D
## The figure's space as the skeleton has it, and the turn alone.
var _from_figure: Transform3D
var _turn: Basis
## For each bone written: its rotation before and as written; and the same for the hips' place.
var _rotations: Dictionary[int, Array] = {}
var _place: Array[Vector3] = []


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton


## Takes back what was written on a bone that no movement has written over since, so that the
## slide is never laid over itself.
func restore() -> void:
	for bone: int in _rotations:
		if _skeleton.get_bone_pose_rotation(bone).is_equal_approx(_rotations[bone][1]):
			_skeleton.set_bone_pose_rotation(bone, _rotations[bone][0])
	_rotations.clear()
	var hips: int = _bone("Hips")
	if not _place.is_empty() and _skeleton.get_bone_pose_position(hips).is_equal_approx(_place[1]):
		_skeleton.set_bone_pose_position(hips, _place[0])
	_place.clear()


## [param depth] goes from 0, the movement's own pose, to 1, right down. [param way] is level and
## [param lead_right] says which leg reaches along it. [param to_figure] is the skeleton's place in
## the figure.
func apply(to_figure: Transform3D, way: Vector3, lead_right: bool, depth: float) -> void:
	# A skeleton without its limbs stays as the movement has it.
	if LIMBS.any(func(bone: String) -> bool: return _bone(bone) < 0):
		return
	_from_figure = to_figure.affine_inverse()
	_turn = _from_figure.basis.orthonormalized()
	var hips: int = _bone("Hips")
	var standing: float = (to_figure * _skeleton.get_bone_global_rest(hips).origin).y
	# Where the feet are before the hips take them down.
	var feet: Dictionary[String, Array] = {}
	for side: String in ["Left", "Right"]:
		feet[side] = [
			_at(side + "Foot"),
			_bend(side + "UpperLeg", side + "LowerLeg", side + "Foot", Vector3.FORWARD),
			_skeleton.get_bone_global_pose(_bone(side + "Foot")).basis,
		]
	var from: Vector3 = _at("Hips")
	var under: Vector3 = to_figure * from
	_lower(hips, _from_figure * under.lerp(Vector3(under.x, standing * LOW, under.z), depth))
	for bone: String in BACK:
		_tip(bone, -BACK[bone] * depth)
	for bone: String in HEAD:
		_tip(bone, HEAD_LIFT * depth)

	under = to_figure * _at("Hips")
	for side: String in feet:
		var right: float = 1.0 if side == "Right" else -1.0
		var leads: bool = (side == "Right") == lead_right
		var ankle: float = (
			(to_figure * _skeleton.get_bone_global_rest(_bone(side + "Foot")).origin).y
		)
		var goal: Vector3 = Vector3(under.x, ankle, under.z)
		var out: Vector3 = way if leads else -way
		var reach: float = (AHEAD if leads else BEHIND) * standing
		var drop: float = (to_figure * _at(side + "UpperLeg")).y - ankle
		reach = lerpf(reach, _stretch(side, drop), clampf(out.z, 0.0, 1.0))
		goal += out * reach + Vector3.RIGHT * right * APART * standing
		_solve(
			[side + "UpperLeg", side + "LowerLeg", side + "Foot"],
			(feet[side][0] as Vector3).lerp(_from_figure * goal, depth),
			feet[side][1],
			Vector3.FORWARD,
			depth
		)
		var flat: Basis = _skeleton.get_bone_global_rest(_bone(side + "Foot")).basis
		var was: Quaternion = (feet[side][2] as Basis).get_rotation_quaternion()
		_face(side + "Foot", Basis(was.slerp(flat.get_rotation_quaternion(), depth)))

	var wrist: float = _hand_length("Left") * to_figure.basis.get_scale().y * FINGERS
	_reach("Left", FREE_HAND * standing, Vector3(-1.0, 0.0, 1.0), depth, wrist)
	_reach("Right", WEAPON_HAND * standing, Vector3(1.0, 0.0, 1.0), depth)
	# The weapon is held along the closed hand's +X.
	var hand: Basis = _skeleton.get_bone_global_pose(_bone("RightHand")).basis.orthonormalized()
	var pointing := Quaternion(hand.x, _turn * BLADE.normalized())
	_face("RightHand", Basis(Quaternion.IDENTITY.slerp(pointing, depth)) * hand)


## How far along the floor the leg of [param side] goes from a hip [param drop] above its ankle.
func _stretch(side: String, drop: float) -> float:
	var length: float = (
		(_at(side + "LowerLeg") - _at(side + "UpperLeg")).length()
		+ (_at(side + "Foot") - _at(side + "LowerLeg")).length()
	)
	length *= _from_figure.affine_inverse().basis.get_scale().y * STRAIGHT
	return sqrt(maxf(length * length - drop * drop, 0.0))


## From the wrist to the tip of the middle finger, in the skeleton's measure.
func _hand_length(side: String) -> float:
	var tip: int = _bone(side + "MiddleDistal")
	if tip < 0:
		return HAND_LENGTH / _from_figure.affine_inverse().basis.get_scale().y
	return _skeleton.get_bone_global_rest(tip).origin.distance_to(
		_skeleton.get_bone_global_rest(_bone(side + "Hand")).origin
	)


## Puts the hand of [param side] at [param offset] from its shoulder, at [param height] above the
## floor when one is given, the elbow out towards [param elbow].
func _reach(
	side: String, offset: Vector3, elbow: Vector3, depth: float, height: float = -1.0
) -> void:
	var chain: Array[String] = [side + "UpperArm", side + "LowerArm", side + "Hand"]
	var shoulder: Vector3 = _from_figure.affine_inverse() * _at(chain[0])
	var goal: Vector3 = shoulder + offset
	if height >= 0.0:
		goal.y = height
	var bend: Vector3 = _bend(chain[0], chain[1], chain[2], Vector3.BACK)
	_solve(chain, _at(chain[2]).lerp(_from_figure * goal, depth), bend, elbow, depth)


## Turns the two bones of [param chain] so that its end is at [param target], or as near as they
## reach, the joint between them going from the way [param bent] towards [param pole].
func _solve(
	chain: Array[String], target: Vector3, bent: Vector3, pole: Vector3, depth: float
) -> void:
	var root: Vector3 = _at(chain[0])
	var upper: float = root.distance_to(_at(chain[1]))
	var lower: float = _at(chain[1]).distance_to(_at(chain[2]))
	var length: float = clampf(
		root.distance_to(target), absf(upper - lower) * 1.01, (upper + lower) * 0.999
	)
	var along: Vector3 = (target - root).normalized()
	var wanted: Vector3 = bent.lerp(_turn * pole.normalized(), depth)
	var out: Vector3 = wanted - along * wanted.dot(along)
	if out.is_zero_approx():
		out = along.cross(_turn * Vector3.RIGHT)
	out = out.normalized()
	var middle: float = (length * length + upper * upper - lower * lower) / (2.0 * length)
	var joint: Vector3 = (
		root + along * middle + out * sqrt(maxf(upper * upper - middle * middle, 0.0))
	)
	var old: Vector3 = (_at(chain[1]) - root).normalized()
	var new: Vector3 = (joint - root).normalized()
	# With the side the joint bends to kept, so that the limb does not twist.
	_rotate(chain[0], _frame(new, out) * _frame(old, bent).inverse())
	var end: Vector3 = root + along * length
	_rotate(
		chain[1],
		Basis(Quaternion((_at(chain[2]) - _at(chain[1])).normalized(), (end - joint).normalized()))
	)


## The way the joint between [param upper] and [param lower] sticks out now, or [param straight]
## when the limb is straight.
func _bend(upper: String, lower: String, end: String, straight: Vector3) -> Vector3:
	var along: Vector3 = (_at(end) - _at(upper)).normalized()
	var out: Vector3 = _at(lower) - _at(upper)
	out -= along * out.dot(along)
	return out.normalized() if out.length() > 0.01 else _turn * straight


## A basis with its Y along [param axis] and its Z towards [param side].
static func _frame(axis: Vector3, side: Vector3) -> Basis:
	var z: Vector3 = (side - axis * side.dot(axis)).normalized()
	return Basis(axis.cross(z), axis, z)


## Tips [param bone] about the figure's left-to-right axis: less than nothing bends it forward.
func _tip(bone: String, degrees: float) -> void:
	# Not every skeleton has every bone of a back.
	if _bone(bone) < 0:
		return
	_rotate(bone, Basis((_turn * Vector3.RIGHT).normalized(), deg_to_rad(degrees)))


## Turns [param bone] about its own start by [param turn], given in the skeleton's space.
func _rotate(bone: String, turn: Basis) -> void:
	_face(bone, turn * _skeleton.get_bone_global_pose(_bone(bone)).basis.orthonormalized())


## Sets which way [param bone] faces in the skeleton's space.
func _face(bone: String, facing: Basis) -> void:
	var index: int = _bone(bone)
	var parent: int = _skeleton.get_bone_parent(index)
	var under: Basis = Basis.IDENTITY
	if parent >= 0:
		under = _skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	var written: Quaternion = (under.inverse() * facing.orthonormalized()).get_rotation_quaternion()
	var before: Quaternion = _skeleton.get_bone_pose_rotation(index)
	if _rotations.has(index):
		before = _rotations[index][0]
	_skeleton.set_bone_pose_rotation(index, written)
	_rotations[index] = [before, _skeleton.get_bone_pose_rotation(index)]


## Puts the hips at [param at], in the skeleton's space.
func _lower(hips: int, at: Vector3) -> void:
	var parent: int = _skeleton.get_bone_parent(hips)
	var under: Transform3D = Transform3D.IDENTITY
	if parent >= 0:
		under = _skeleton.get_bone_global_pose(parent)
	var before: Vector3 = _skeleton.get_bone_pose_position(hips)
	_skeleton.set_bone_pose_position(hips, under.affine_inverse() * at)
	_place = [before, _skeleton.get_bone_pose_position(hips)]


func _at(bone: String) -> Vector3:
	return _skeleton.get_bone_global_pose(_bone(bone)).origin


func _bone(bone: String) -> int:
	return _skeleton.find_bone(bone)
