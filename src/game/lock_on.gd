class_name LockOn
extends RefCounted
## The gamepad's soft lock-on [D33]: which target on the ground the hero takes. The numbers are
## the combat prototype's [D81].

## Metres.
const RANGE: float = 5.0
## Degrees to either side of the right stick's way, and with the stick at rest, of the hero's.
const STICK_ARC: float = 25.0
const REST_ARC: float = 70.0
## Metres another target must be nearer than the held one to take over.
const TAKEOVER: float = 1.0


## The index into [param targets] of the one to lock on to from [param from], looking along
## [param reference], or -1. [param held] is the one locked until now, or -1.
static func choose(
	from: Vector3, reference: Vector3, half_arc: float, targets: Array[Vector3], held: int
) -> int:
	var best: int = -1
	var best_far: float = INF
	var held_far: float = INF
	for index: int in targets.size():
		var way: Vector3 = targets[index] - from
		way.y = 0.0
		var far: float = way.length()
		if far > RANGE + 0.001 or rad_to_deg(reference.angle_to(way)) > half_arc + 0.001:
			continue
		if index == held:
			held_far = far
		if far < best_far:
			best = index
			best_far = far
	# Exactly a metre nearer takes over, whatever the last decimals say.
	if held_far < INF and best_far > held_far - TAKEOVER + 0.001:
		return held
	return best
