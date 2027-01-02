class_name SlidePose
extends BonePose
## A duck and slide, laid over whatever a movement has put on a humanoid skeleton: the hips low,
## one leg reaching the way it slides and the other behind, the back well forward, the head up,
## the left hand almost on the floor and the right one held low in front. The library of shared
## movements has none.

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
