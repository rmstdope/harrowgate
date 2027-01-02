class_name Reel
extends RefCounted
## A fumble and a stopped blow as movements, by the seconds of the fight: thrown off balance it
## reels back, sways to the other side and finds its feet as it may act again, and stopped by a
## critical it throws its arms wide. The films in docs/ui/hg-7l6.3-*.html are the target.

## Seconds after a stopped blow: the arms are wide, and they start to come down.
const THROWN_BY: float = 0.13
const LOWERS_FROM: float = 0.6
## Seconds after a fumble at which each posture of [method _postures] is reached: for one held as
## long as the hero, and for one held longer, which sways once more. The last is when it may act.
const SHORT: Array[float] = [0.0, 0.15, 0.3, 0.55, 0.75]
const LONG: Array[float] = [0.0, 0.15, 0.35, 0.7, 0.95, 1.35, 1.5]


## [param since] seconds after a fumble that holds for [param held].
static func fumbled(since: float, held: float) -> BodyPose:
	var back: BodyPose = _back()
	var over: BodyPose = _over()
	var again: BodyPose = BodyPose.between(over, back, 0.7)
	var times: Array[float] = SHORT
	var postures: Array[BodyPose] = [back.faded(0.0), back, back, over, over]
	if held > Swing.FUMBLE_HOLD:
		times = LONG
		postures.append_array([again, again])
	for next: int in range(1, times.size()):
		if since < times[next]:
			var share: float = (since - times[next - 1]) / (times[next] - times[next - 1])
			# At once, out of the blow; from then on it sways.
			share = sin(PI / 2.0 * share) if next == 1 else smoothstep(0.0, 1.0, share)
			return BodyPose.between(postures[next - 1], postures[next], share)
	var last: int = times.size() - 1
	return postures[last].faded(1.0 - smoothstep(times[last], held, since))


## [param since] seconds after a critical stopped a blow: the brute's sign for it [Slam].
static func stopped(since: float) -> BodyPose:
	var wide: BodyPose = _held(Slam.wide(), Vector3(1.0, 0.1, -0.3))
	if since < THROWN_BY:
		return wide.faded(since / THROWN_BY)
	return wide.faded(1.0 - smoothstep(LOWERS_FROM, EnemyBehaviour.REEL, since))


## Reeling back towards the weapon's side: both arms in the air and one foot forward.
static func _back() -> BodyPose:
	var pose: BodyPose = BodyPose.new(
		-26.0, -10.0, 0.0, Vector3(0.35, 0.9, -0.25), Vector3(0.1, 1.0, -0.2)
	)
	pose.upper_right = Vector3(0.7, 0.5, -0.2).normalized()
	pose.lower_right = Vector3(0.3, 0.9, -0.3).normalized()
	pose.roll = 14.0
	pose.step = 0.4
	return _held(pose, Vector3(0.5, 0.1, -0.85))


## Swayed over to the other side, the weapon hand sunk to the height of the shoulder.
static func _over() -> BodyPose:
	var pose: BodyPose = BodyPose.new(
		-6.0, 0.0, 0.0, Vector3(0.45, 0.9, 0.0), Vector3(0.2, 1.0, 0.0)
	)
	pose.upper_right = Vector3(0.9, -0.15, 0.25).normalized()
	pose.lower_right = Vector3(0.85, 0.15, 0.4).normalized()
	pose.roll = -20.0
	pose.step = 0.1
	return _held(pose, Vector3(0.2, -0.95, 0.2))


## [param pose] with the blade pointing [param way], as (out to the side, up, forward).
static func _held(pose: BodyPose, way: Vector3) -> BodyPose:
	pose.blade = way.normalized()
	pose.turned = 1.0
	return pose
