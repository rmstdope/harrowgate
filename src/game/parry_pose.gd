class_name ParryPose
extends BonePose
## The held parry, which the library of shared movements has no movement for: the weapon across
## the body in both hands, close to level, the elbows out, the chest and the head to the front.
## The legs stay as the movement has them. A stopped blow rocks the whole upper body back [hg-rve].

## The back, from low down, which is held upright in the guard.
const UPRIGHT: Array[String] = ["Spine", "Chest", "UpperChest", "Neck", "Head"]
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
## The hands, in shoulder widths apart.
const APART: float = 1.15
## The wrists are this far in front of the shoulders: a forearm's length, and these metres of body.
const BODY: float = 0.04
## Metres the weapon hand is under its shoulder.
const DROP: float = 0.22
## Which way each elbow goes, out to its side and a little down.
const ELBOW := Vector3(1.0, -0.45, 0.15)
## Of the sway of a stopped blow, the metres the hips take, and the degrees the back tips.
const HIPS_SWAY: float = 0.07
const BACK_TIP: float = 14.0


## [param depth] goes from 0, the movement's own arms, to 1, in the guard. [param rocked] goes from
## 0 to 1, [param away] is level and as long as the sway, and [param turn] is the radians the upper
## body has turned. [param to_figure] is the skeleton's place in the figure. [param jolted] throws
## the back by a hit once the hands have their places, which it leaves them in.
func apply(
	to_figure: Transform3D,
	depth: float,
	rocked: float,
	away: Vector3,
	turn: float,
	jolted: Callable
) -> void:
	# A skeleton without its limbs stays as the movement has it.
	if LIMBS.any(func(bone: String) -> bool: return _bone(bone) < 0):
		jolted.call()
		return
	_from_figure = to_figure.affine_inverse()
	_turn = _from_figure.basis.orthonormalized()
	if rocked > 0.0:
		_give(to_figure, rocked, away)
	_straighten(depth)
	if rocked > 0.0:
		_rock(away, turn)
	# From the shoulders as they are before the jolt, so that the arms stretch when it takes them.
	var shoulders: Vector3 = (_at("LeftUpperArm") + _at("RightUpperArm")) / 2.0
	jolted.call()
	if depth > 0.0:
		_hold(to_figure, to_figure * shoulders, depth, rocked, turn)


## Metres between the wrists in the guard, by the shoulders of the skeleton at rest.
func hands_apart(to_figure: Transform3D) -> float:
	var left: int = _bone("LeftUpperArm")
	var right: int = _bone("RightUpperArm")
	if left < 0 or right < 0:
		return 0.0
	var from: Vector3 = to_figure * _skeleton.get_bone_global_rest(left).origin
	return from.distance_to(to_figure * _skeleton.get_bone_global_rest(right).origin) * APART


## The hips go back and down, and the legs bend so that the feet stay where they are.
func _give(to_figure: Transform3D, rocked: float, away: Vector3) -> void:
	var feet: Dictionary[String, Array] = {}
	for side: String in ["Left", "Right"]:
		feet[side] = [
			_at(side + "Foot"),
			_bend(side + "UpperLeg", side + "LowerLeg", side + "Foot", Vector3.FORWARD),
			_skeleton.get_bone_global_pose(_bone(side + "Foot")).basis,
		]
	var under: Vector3 = to_figure * _at("Hips")
	var moved: Vector3 = under + away * HIPS_SWAY + Vector3.DOWN * Recoil.SINK * rocked
	_lower(_bone("Hips"), _from_figure * moved)
	for side: String in feet:
		_solve(
			[side + "UpperLeg", side + "LowerLeg", side + "Foot"],
			feet[side][0],
			feet[side][1],
			Vector3.FORWARD,
			0.0
		)
		_face(side + "Foot", feet[side][2])


## Brings the back and the head towards upright and to the front.
func _straighten(depth: float) -> void:
	if depth <= 0.0:
		return
	for bone: String in UPRIGHT:
		# Not every skeleton has every bone of a back.
		var index: int = _bone(bone)
		if index < 0:
			continue
		var now: Quaternion = (
			_skeleton.get_bone_global_pose(index).basis.orthonormalized().get_rotation_quaternion()
		)
		var upright: Quaternion = (
			_skeleton.get_bone_global_rest(index).basis.orthonormalized().get_rotation_quaternion()
		)
		_face(bone, Basis(now.slerp(upright, depth)))


## Turns the upper body towards the blow and tips it away from it.
func _rock(away: Vector3, turn: float) -> void:
	if _bone("Spine") < 0:
		return
	_rotate("Spine", Basis((_turn * Vector3.UP).normalized(), turn))
	if away.is_zero_approx():
		return
	var axis: Vector3 = (_turn * Vector3.UP.cross(away)).normalized()
	_rotate("Spine", Basis(axis, deg_to_rad(BACK_TIP) * away.length()))


## Both hands on the weapon in front of the chest, the weapon hand lower than the free one.
func _hold(
	to_figure: Transform3D, shoulders: Vector3, depth: float, rocked: float, turn: float
) -> void:
	var apart: float = hands_apart(to_figure)
	var forearm: float = (to_figure * _at("RightHand")).distance_to(
		to_figure * _at("RightLowerArm")
	)
	var yaw: Basis = Basis(Vector3.UP, turn)
	var along: Vector3 = yaw * HeroWeapon.ACROSS.normalized()
	var ahead: float = forearm + BODY - Recoil.PUSH * rocked
	var goal: Vector3 = shoulders + yaw * Vector3(apart / 2.0, -DROP, -ahead)
	_reach("Right", goal, yaw * ELBOW, depth)
	_close(along, depth)
	_reach(
		"Left",
		to_figure * _at("RightHand") + along * apart,
		yaw * (ELBOW * Vector3(-1, 1, 1)),
		depth
	)


## Puts the wrist of [param side] at [param goal], in the figure's space, the elbow towards
## [param elbow].
func _reach(side: String, goal: Vector3, elbow: Vector3, depth: float) -> void:
	var chain: Array[String] = [side + "UpperArm", side + "LowerArm", side + "Hand"]
	var bend: Vector3 = _bend(chain[0], chain[1], chain[2], Vector3.BACK)
	_solve(chain, _at(chain[2]).lerp(_from_figure * goal, depth), bend, elbow, depth)


## Turns the weapon hand, which holds the weapon along its +X, so that the blade points
## [param along], the hand going on from the forearm.
func _close(along: Vector3, depth: float) -> void:
	var hand: Basis = _skeleton.get_bone_global_pose(_bone("RightHand")).basis.orthonormalized()
	var x: Vector3 = (_turn * along).normalized()
	var forearm: Vector3 = _at("RightHand") - _at("RightLowerArm")
	var y: Vector3 = (forearm - x * forearm.dot(x)).normalized()
	if y.is_zero_approx():
		return
	var closed: Quaternion = Basis(x, y, x.cross(y)).get_rotation_quaternion()
	_face("RightHand", Basis(hand.get_rotation_quaternion().slerp(closed, depth)))
