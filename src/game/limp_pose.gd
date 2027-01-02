class_name LimpPose
extends RefCounted
## The fall of a beaten humanoid, from whatever posture it is in: the knees give way and the arms
## trail behind, the body is thrown down away from the blow, and it ends flat, on its back, its
## face or its side. Everything is worked out in the figure's space, which faces -Z. Where the
## floor is, the caller sees to. The films in docs/ui/hg-7l6.3-fall.html are the target.

## Seconds: the knees have given way and the arms trail; the limbs begin to settle.
const GIVEN: float = 0.1
const SETTLES: float = 0.2
## Degrees the thighs come forward and the shins go back as the knees give way.
const THIGH: float = 45.0
const SHIN: float = 55.0
## Degrees each leg ends apart from straight, and each arm from the way the head points: the free
## one past the head, the weapon's out to its side.
const APART: float = 10.0
const FREE_ARM: float = 45.0
const WEAPON_ARM: float = 105.0
## How far the hips go from where they were, in shares of their height at rest.
const THROWN: float = 0.85
## The bones that end as they rest, so that a bent or crouching body ends flat.
const STRAIGHTENED: Array[String] = [
	"Hips",
	"Spine",
	"Chest",
	"UpperChest",
	"Neck",
	"Head",
	"LeftShoulder",
	"RightShoulder",
	"LeftFoot",
	"RightFoot",
]
const _NEEDED: Array[String] = [
	"Hips",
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

var _skeleton: Skeleton3D
## The posture it fell from.
var _rotations: Array[Quaternion] = []
var _hips_at: Vector3


## Keeps the posture [param skeleton] is in, which the fall starts from.
func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	for bone: int in skeleton.get_bone_count():
		_rotations.append(skeleton.get_bone_pose_rotation(bone))
	var hips: int = skeleton.find_bone("Hips")
	if hips >= 0:
		_hips_at = skeleton.get_bone_pose_position(hips)


## [param seconds] after the blow, falling [param away], level, until [param flat_at].
## [param to_figure] takes the skeleton's space to the figure's.
func apply(to_figure: Transform3D, away: Vector3, seconds: float, flat_at: float) -> void:
	for bone: int in _rotations.size():
		_skeleton.set_bone_pose_rotation(bone, _rotations[bone])
	# A skeleton without its limbs stays as it was.
	if _NEEDED.any(func(bone: String) -> bool: return _skeleton.find_bone(bone) < 0):
		return
	var hips: int = _skeleton.find_bone("Hips")
	_skeleton.set_bone_pose_position(hips, _hips_at)

	var share: float = clampf(seconds / flat_at, 0.0, 1.0)
	var given: float = smoothstep(0.0, GIVEN, seconds)
	var settled: float = smoothstep(SETTLES, flat_at, seconds)
	for bone: String in STRAIGHTENED:
		var index: int = _skeleton.find_bone(bone)
		if index >= 0:
			var rest: Quaternion = _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
			_skeleton.set_bone_pose_rotation(
				index, _rotations[index].slerp(rest, smoothstep(0.0, flat_at, seconds))
			)

	# From the figure's space into the skeleton's.
	var into: Basis = to_figure.basis.orthonormalized().inverse()
	var up: Vector3 = into * Vector3.UP
	var down_to: Vector3 = into * away.normalized()
	var tip := Basis(up.cross(down_to).normalized(), PI / 2.0 * share * share)
	_turn(hips, tip)
	var height: float = _skeleton.get_bone_global_rest(hips).origin.dot(up)
	_move(hips, down_to * height * THROWN * sin(PI / 2.0 * share * share))

	# Where the body's own front, its right and its feet have come to.
	var front: Vector3 = tip * (into * Vector3.FORWARD)
	var right: Vector3 = tip * (into * Vector3.RIGHT)
	var footwards: Vector3 = tip * -up
	for side: String in ["Left", "Right"]:
		var out: float = -1.0 if side == "Left" else 1.0
		var flat: Vector3 = (-down_to).rotated(up, deg_to_rad(APART) * out)
		var bend: Vector3 = footwards.cross(front).normalized()
		for part: Array in [["UpperLeg", "LowerLeg", THIGH], ["LowerLeg", "Foot", -SHIN]]:
			var given_way: Vector3 = footwards.rotated(bend, deg_to_rad(part[2]) * (1.0 - settled))
			var now: Vector3 = _way(side + part[0], side + part[1])
			var way: Vector3 = now.slerp(given_way, given).slerp(flat, settled)
			_aim(side + part[0], side + part[1], way)

		var arm: float = deg_to_rad(FREE_ARM if side == "Left" else WEAPON_ARM)
		# Out to the side the shoulder is on, as seen from above; on its side, the upper one.
		var turned: float = signf(down_to.rotated(up, PI / 2.0).dot(right))
		var spread: Vector3 = down_to.rotated(up, arm * out * -(turned if turned != 0.0 else 1.0))
		# An upper arm on its side drapes down to the floor.
		var drop: float = clampf(right.dot(up) * out, 0.0, 1.0)
		var ends: Vector3 = (spread - up * drop).normalized()
		var trails: Vector3 = (-down_to + up * 0.6 + right * out * 0.5).normalized()
		for pair: Array in [["UpperArm", "LowerArm"], ["LowerArm", "Hand"]]:
			var now: Vector3 = _way(side + pair[0], side + pair[1])
			var way: Vector3 = now.slerp(trails, given).slerp(ends, settled)
			_aim(side + pair[0], side + pair[1], way)
	# The weapon is held along the closed hand's +X: laid level, so that it does not go into the floor.
	var hand: int = _skeleton.find_bone("RightHand")
	var held: Vector3 = _skeleton.get_bone_global_pose(hand).basis.x.normalized()
	var level: Vector3 = held - up * held.dot(up)
	if level.is_zero_approx():
		level = down_to
	_turn(hand, Basis(Quaternion.IDENTITY.slerp(Quaternion(held, level.normalized()), settled)))


## The way [param bone] points, to its [param child].
func _way(bone: String, child: String) -> Vector3:
	var from: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin
	var to: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone(child)).origin
	return (to - from).normalized()


func _aim(bone: String, child: String, way: Vector3) -> void:
	var now: Vector3 = _way(bone, child)
	if now.is_zero_approx() or way.is_zero_approx():
		return
	_turn(_skeleton.find_bone(bone), Basis(Quaternion(now, way.normalized())))


## Turns the bone of [param index] and what hangs from it by [param turn], in the skeleton's space.
func _turn(index: int, turn: Basis) -> void:
	var local: Basis = turn * _skeleton.get_bone_global_pose(index).basis.orthonormalized()
	var parent: int = _skeleton.get_bone_parent(index)
	if parent >= 0:
		local = _skeleton.get_bone_global_pose(parent).basis.orthonormalized().inverse() * local
	_skeleton.set_bone_pose_rotation(index, local.get_rotation_quaternion())


## Moves the bone of [param index] by [param by], in the skeleton's space.
func _move(index: int, by: Vector3) -> void:
	var parent: int = _skeleton.get_bone_parent(index)
	var under: Transform3D = Transform3D.IDENTITY
	if parent >= 0:
		under = _skeleton.get_bone_global_pose(parent)
	var at: Vector3 = _skeleton.get_bone_global_pose(index).origin + by
	_skeleton.set_bone_pose_position(index, under.affine_inverse() * at)
