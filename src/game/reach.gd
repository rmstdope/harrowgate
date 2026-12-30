class_name Reach
extends RefCounted
## Which one a strike lands on. One strike lands on one enemy at most.

## Metres, between middles.
const RANGE: float = 2.2
## Degrees to either side of the way the striker faces.
const HALF_ARC: float = 55.0


## The index into [param targets] of the one struck from [param from], facing [param facing], or
## -1. [param ringed] is the one the lock-on holds, or -1: in reach, it is struck whatever is
## nearer, and the striker faces it, so no arc is asked of it.
static func choose(from: Vector3, facing: Vector3, targets: Array[Vector3], ringed: int) -> int:
	var best: int = -1
	var best_far: float = INF
	for index: int in targets.size():
		var way: Vector3 = targets[index] - from
		way.y = 0.0
		var far: float = way.length()
		if far > RANGE + 0.001:
			continue
		if index == ringed:
			return index
		if far < best_far and rad_to_deg(facing.angle_to(way)) <= HALF_ARC + 0.001:
			best = index
			best_far = far
	return best
