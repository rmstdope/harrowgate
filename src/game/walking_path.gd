class_name WalkingPath
extends RefCounted
## The way for a round body past the low blocks: straight where that is clear, and else the
## shortest way over the blocks' corners. A few boxes need no navigation mesh.

## How far beyond the body's own radius it rounds a corner, in metres.
const CLEAR: float = 0.05
## Metres from the place beside a block at which the last bit is walked straight.
const NEAR_ENOUGH: float = 0.08


## The point to walk towards, from [param from], to get to [param to]. [param blocks] are centre to
## size, both as x and z; [param radius] is the body's. With no way at all, [param to].
static func toward(
	from: Vector3, to: Vector3, blocks: Dictionary[Vector2, Vector2], radius: float
) -> Vector3:
	var start: Vector2 = Vector2(from.x, from.z)
	var goal: Vector2 = Vector2(to.x, to.z)
	# What each block keeps the body's middle out of.
	var shut: Array[Rect2] = []
	var corners: Array[Vector2] = []
	for centre: Vector2 in blocks:
		var size: Vector2 = blocks[centre]
		var bare: Rect2 = Rect2(centre - size / 2.0, size)
		shut.append(bare.grow(radius - 0.01))
		var round_at: Rect2 = bare.grow(radius + CLEAR)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			corners.append(round_at.position + round_at.size * corner)
	# One standing against a block is nearer it than this body gets: walk up beside it, and only
	# then straight at it.
	var beside: Vector2 = _outside(goal, shut)
	if start.distance_to(beside) < NEAR_ENOUGH:
		return to
	var from_here: Vector2 = _outside(start, shut)
	var next: Vector2 = beside
	if not _is_clear(from_here, beside, shut):
		next = _first_step(from_here, beside, corners, shut)
	if next == goal:
		return to
	return Vector3(next.x, to.y, next.y)


## [param point], moved out of every block in [param shut] that holds it: to the nearest edge of one
## that is in none of the others, as blocks close together keep overlapping ground clear.
static func _outside(point: Vector2, shut: Array[Rect2]) -> Vector2:
	var edges: Array[Vector2] = []
	for block: Rect2 in shut:
		if block.has_point(point):
			edges.append(Vector2(block.position.x, point.y))
			edges.append(Vector2(block.end.x, point.y))
			edges.append(Vector2(point.x, block.position.y))
			edges.append(Vector2(point.x, block.end.y))
	var out: Vector2 = point
	var far: float = INF
	for edge: Vector2 in edges:
		if point.distance_to(edge) < far and not _is_inside(edge, shut):
			out = edge
			far = point.distance_to(edge)
	return out


static func _is_inside(point: Vector2, shut: Array[Rect2]) -> bool:
	for block: Rect2 in shut:
		# Not its edge, which is where one outside it is put.
		if block.grow(-0.001).has_point(point):
			return true
	return false


## Dijkstra from the goal, so that the first corner found from the start is the way to go.
static func _first_step(
	start: Vector2, goal: Vector2, corners: Array[Vector2], shut: Array[Rect2]
) -> Vector2:
	var open: Array[Vector2] = corners.duplicate()
	open.append(start)
	var far: Dictionary[Vector2, float] = {goal: 0.0}
	var via: Dictionary[Vector2, Vector2] = {}
	var at: Vector2 = goal
	while true:
		for point: Vector2 in open:
			var length: float = far[at] + at.distance_to(point)
			if length < far.get(point, INF) and _is_clear(point, at, shut):
				far[point] = length
				via[point] = at
		var best: int = -1
		for index: int in open.size():
			if far.has(open[index]) and (best < 0 or far[open[index]] < far[open[best]]):
				best = index
		if best < 0:
			return goal
		at = open[best]
		if at == start:
			return via[start]
		open.remove_at(best)
	return goal


static func _is_clear(from: Vector2, to: Vector2, shut: Array[Rect2]) -> bool:
	for block: Rect2 in shut:
		if _crosses(from, to, block):
			return false
	return true


## Whether the line from [param from] to [param to] passes through the inside of [param block].
static func _crosses(from: Vector2, to: Vector2, block: Rect2) -> bool:
	var enters: float = 0.0
	var leaves: float = 1.0
	var way: Vector2 = to - from
	for axis: int in 2:
		var low: float = block.position[axis] + 0.001
		var high: float = block.end[axis] - 0.001
		if is_zero_approx(way[axis]):
			if from[axis] <= low or from[axis] >= high:
				return false
			continue
		var one: float = (low - from[axis]) / way[axis]
		var other: float = (high - from[axis]) / way[axis]
		enters = maxf(enters, minf(one, other))
		leaves = minf(leaves, maxf(one, other))
	return enters < leaves
