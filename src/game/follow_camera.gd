class_name FollowCamera
extends Camera3D
## The fixed isometric camera [D14]: it never turns or zooms, and only slides after its target,
## softly.

## The combat prototype's values [D75]. Turned towards +X and +Z, so those are the near sides.
const PITCH: float = -50.0
const YAW: float = 45.0
const DISTANCE: float = 48.0
const FOV: float = 20.0
## How tightly the view keeps up: the share of the gap it closes grows with this.
const FOLLOW_SPEED: float = 8.0

var _target: Node3D


func _init() -> void:
	rotation_degrees = Vector3(PITCH, YAW, 0.0)
	fov = FOV
	# After the target has taken its step in the same physics tick, so the two do not judder.
	process_physics_priority = 1


## Puts [param target] in the middle of the picture at once, and follows it from then on. Both
## must be in the tree.
func follow(target: Node3D) -> void:
	_target = target
	global_position = _target.global_position + _offset()


## The point on the ground in the middle of the picture.
func aim() -> Vector3:
	return global_position - _offset()


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var weight: float = 1.0 - exp(-FOLLOW_SPEED * delta)
	global_position = global_position.lerp(_target.global_position + _offset(), weight)


## From the point looked at to the camera.
func _offset() -> Vector3:
	return basis.z * DISTANCE
