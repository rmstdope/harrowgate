class_name BodyPose
extends RefCounted
## One posture of a person, as numbers that a [PosedBody] lays over the movement it is in.
## Directions are of an arm, as (out to its side, up, forward); unless the right arm is given its
## own, it mirrors the left.

## How far it is from the movement under it, from 0 (not at all) to 1.
var share: float = 0.0
## Degrees the trunk leans forward, and the head nods forward from it. Less than none is back.
var lean: float = 0.0
var head: float = 0.0
## How far the hips sink, as a share of the length of a leg.
var drop: float = 0.0
## Where the upper arm and the lower arm point.
var upper: Vector3 = Vector3.DOWN
var lower: Vector3 = Vector3.DOWN
## How far the hands are reaching for the floor in front of the feet, instead of pointing along
## [member upper] and [member lower], from 0 to 1.
var down: float = 0.0
## Where the right upper arm and lower arm point.
var upper_right: Vector3 = Vector3.DOWN
var lower_right: Vector3 = Vector3.DOWN
## Degrees the trunk leans to the figure's right. Less than none is to its left.
var roll: float = 0.0
## How far the left foot is put forward, as a share of the length of a leg.
var step: float = 0.0
## Where the blade in the right hand points, and how far the hand is turned to it, from 0 to 1.
var blade: Vector3 = Vector3.FORWARD
var turned: float = 0.0


func _init(
	leans: float = 0.0,
	nods: float = 0.0,
	drops: float = 0.0,
	upper_way: Vector3 = Vector3.DOWN,
	lower_way: Vector3 = Vector3.DOWN,
	reaches_down: float = 0.0
) -> void:
	share = 1.0
	lean = leans
	head = nods
	drop = drops
	upper = upper_way.normalized()
	lower = lower_way.normalized()
	upper_right = upper
	lower_right = lower
	down = reaches_down


## The posture [param weight] of the way from [param a] to [param b].
static func between(a: BodyPose, b: BodyPose, weight: float) -> BodyPose:
	var t: float = clampf(weight, 0.0, 1.0)
	var pose: BodyPose = BodyPose.new(
		lerpf(a.lean, b.lean, t),
		lerpf(a.head, b.head, t),
		lerpf(a.drop, b.drop, t),
		a.upper.slerp(b.upper, t),
		a.lower.slerp(b.lower, t),
		lerpf(a.down, b.down, t)
	)
	pose.share = lerpf(a.share, b.share, t)
	pose.upper_right = a.upper_right.slerp(b.upper_right, t)
	pose.lower_right = a.lower_right.slerp(b.lower_right, t)
	pose.roll = lerpf(a.roll, b.roll, t)
	pose.step = lerpf(a.step, b.step, t)
	pose.turned = lerpf(a.turned, b.turned, t)
	# A posture that leaves the hand as it is has no say in where the blade points.
	if a.turned > 0.0 and b.turned > 0.0:
		pose.blade = a.blade.slerp(b.blade, t)
	else:
		pose.blade = a.blade if a.turned > 0.0 else b.blade
	return pose


## This posture, only [param keep] of its share left.
func faded(keep: float) -> BodyPose:
	var pose: BodyPose = BodyPose.between(self, self, 0.0)
	pose.share = share * clampf(keep, 0.0, 1.0)
	return pose
