class_name Slam
extends RefCounted
## The brute's blow as a movement, by the seconds of the fight: both fists go up through the
## warning and are at the floor as the blow lands, it stays bent over them and then rises; a blow
## that is stopped throws the arms wide. The films in docs/ui/hg-7l6.1-*.html are the target.

## Seconds before the blow: the fists are over the head, and they are drawn furthest back.
const RAISED_AT: float = 0.35
const DRAWN_AT: float = 0.12
## Seconds before the blow at which the arms are half way down.
const FALLING_AT: float = 0.06
## Seconds after the blow from which it rises.
const RISES_FROM: float = 0.8
## Seconds after a stop: the arms are wide, and they start to come down.
const THROWN_BY: float = 0.15
const LOWERS_FROM: float = 0.95


## [param before] seconds before the blow lands.
static func warned(before: float) -> BodyPose:
	if before >= RAISED_AT:
		var up: float = clampf((Monster.WARNING - before) / (Monster.WARNING - RAISED_AT), 0.0, 1.0)
		# Quickly at first, so that the warning can be read early.
		return _raised().faded(1.0 - (1.0 - up) * (1.0 - up))
	if before >= DRAWN_AT:
		var back: float = (RAISED_AT - before) / (RAISED_AT - DRAWN_AT)
		return BodyPose.between(_raised(), _drawn(), smoothstep(0.0, 1.0, back))
	if before >= FALLING_AT:
		var over: float = (DRAWN_AT - before) / (DRAWN_AT - FALLING_AT)
		return BodyPose.between(_drawn(), _falling(), over)
	var fall: float = (FALLING_AT - maxf(before, 0.0)) / FALLING_AT
	return BodyPose.between(_falling(), _down(), fall)


## [param since] seconds after the blow landed.
static func struck(since: float) -> BodyPose:
	var risen: float = smoothstep(RISES_FROM, Monster.STILL, since)
	return _down().faded(1.0 - risen)


## [param since] seconds after a critical stopped the blow that had come as far as [param from].
static func stopped(from: BodyPose, since: float) -> BodyPose:
	if since < THROWN_BY:
		return BodyPose.between(from, wide(), since / THROWN_BY)
	return wide().faded(1.0 - smoothstep(LOWERS_FROM, Monster.REEL, since))


static func _raised() -> BodyPose:
	return BodyPose.new(-8.0, 0.0, 0.0, Vector3(0.55, 0.8, 0.2), Vector3(-0.2, 1.0, 0.1))


static func _drawn() -> BodyPose:
	return BodyPose.new(-18.0, -5.0, 0.0, Vector3(0.45, 0.9, -0.1), Vector3(-0.25, 0.4, -0.85))


static func _falling() -> BodyPose:
	return BodyPose.new(28.0, -10.0, 0.18, Vector3(0.4, 0.5, 0.75), Vector3(-0.1, 0.35, 0.95))


static func _down() -> BodyPose:
	return BodyPose.new(66.0, -40.0, 0.52, Vector3(0.3, -0.6, 0.75), Vector3(-0.2, -0.9, 0.35), 1.0)


## Arms thrown wide: the sign of a blow stopped by a critical.
static func wide() -> BodyPose:
	return BodyPose.new(-10.0, -28.0, 0.0, Vector3(1.0, 0.25, 0.0), Vector3(0.85, 0.5, 0.05))
