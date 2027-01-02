class_name BoneWrites
extends RefCounted
## What a posture writes on a skeleton's bones over a movement, so that it can be taken back. A
## movement need not move every bone: what no movement has written over since goes back before the
## next frame's arms and postures, so that nothing is ever laid over itself.

var _skeleton: Skeleton3D
## For each bone written: its rotation before and as written; and the same for a bone's place.
var _rotations: Dictionary[int, Array] = {}
var _places: Dictionary[int, Array] = {}


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton


func rotate(bone: int, rotation: Quaternion) -> void:
	var before: Quaternion = _skeleton.get_bone_pose_rotation(bone)
	if _rotations.has(bone):
		before = _rotations[bone][0]
	_skeleton.set_bone_pose_rotation(bone, rotation)
	_rotations[bone] = [before, _skeleton.get_bone_pose_rotation(bone)]


func place(bone: int, at: Vector3) -> void:
	var before: Vector3 = _skeleton.get_bone_pose_position(bone)
	if _places.has(bone):
		before = _places[bone][0]
	_skeleton.set_bone_pose_position(bone, at)
	_places[bone] = [before, _skeleton.get_bone_pose_position(bone)]


func put_back() -> void:
	for bone: int in _rotations:
		if _skeleton.get_bone_pose_rotation(bone).is_equal_approx(_rotations[bone][1]):
			_skeleton.set_bone_pose_rotation(bone, _rotations[bone][0])
	_rotations.clear()
	for bone: int in _places:
		if _skeleton.get_bone_pose_position(bone).is_equal_approx(_places[bone][1]):
			_skeleton.set_bone_pose_position(bone, _places[bone][0])
	_places.clear()
