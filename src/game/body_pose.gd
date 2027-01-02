class_name BodyPose
extends RefCounted
## One posture of a person, as numbers that a [PosedBody] lays over the movement it is in.
## Directions are of the left arm, as (out to its side, up, forward); the right arm mirrors them.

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
	return pose


## This posture, only [param keep] of its share left.
func faded(keep: float) -> BodyPose:
	var pose: BodyPose = BodyPose.between(self, self, 0.0)
	pose.share = share * clampf(keep, 0.0, 1.0)
	return pose
