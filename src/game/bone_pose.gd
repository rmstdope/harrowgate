class_name BonePose
extends RefCounted
## A pose laid over whatever a movement has put on a humanoid skeleton. Everything is worked out in
## the figure's space, which faces -Z. What is written goes through [BoneWrites], which takes it
## off again before the next one.

var _skeleton: Skeleton3D
## The figure's space as the skeleton has it, and the turn alone.
var _from_figure: Transform3D
var _turn: Basis
var _writes: BoneWrites


func _init(skeleton: Skeleton3D, writes: BoneWrites) -> void:
	_skeleton = skeleton
	_writes = writes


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
	_writes.rotate(index, (under.inverse() * facing.orthonormalized()).get_rotation_quaternion())


## Puts the hips at [param at], in the skeleton's space.
func _lower(hips: int, at: Vector3) -> void:
	var parent: int = _skeleton.get_bone_parent(hips)
	var under: Transform3D = Transform3D.IDENTITY
	if parent >= 0:
		under = _skeleton.get_bone_global_pose(parent)
	_writes.place(hips, under.affine_inverse() * at)


func _at(bone: String) -> Vector3:
	return _skeleton.get_bone_global_pose(_bone(bone)).origin


func _bone(bone: String) -> int:
	return _skeleton.find_bone(bone)
