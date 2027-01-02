extends GutTest
## The way round the low blocks.

## One block, two metres each way, round the origin.
const ONE: Dictionary[Vector2, Vector2] = {Vector2.ZERO: Vector2(2.0, 2.0)}
const RADIUS: float = 0.5


func test_a_clear_way_is_walked_straight() -> void:
	var to: Vector3 = Vector3(5.0, 0.0, 5.0)
	assert_eq(WalkingPath.toward(Vector3(-5.0, 0.0, 5.0), to, ONE, RADIUS), to)


## Steps a body along the path until it is there, never inside the block.
func _walk(from: Vector3, to: Vector3, blocks: Dictionary[Vector2, Vector2]) -> void:
	var at: Vector3 = from
	for step: int in 600:
		var next: Vector3 = WalkingPath.toward(at, to, blocks, RADIUS)
		at = at.move_toward(next, 0.06)
		for centre: Vector2 in blocks:
			var half: Vector2 = blocks[centre] / 2.0
			var flat: Vector2 = Vector2(at.x, at.z)
			var nearest: Vector2 = flat.clamp(centre - half, centre + half)
			assert_gt(flat.distance_to(nearest), RADIUS - 0.02, str(at))
		if at.distance_to(to) < 0.1:
			return
	fail_test("never got there, stopped at %s" % at)


func test_it_goes_round_a_block_in_the_way() -> void:
	_walk(Vector3(-5.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0), ONE)
	_walk(Vector3(0.3, 0.0, -5.0), Vector3(-0.3, 0.0, 5.0), ONE)


## The hero can stand against a block, nearer than the grown corners.
func test_it_reaches_one_standing_against_a_block() -> void:
	_walk(Vector3(-5.0, 0.0, 0.0), Vector3(1.5, 0.0, 0.0), ONE)
	_walk(Vector3(-5.0, 0.0, -0.5), Vector3(1.36, 0.0, 1.36), ONE)


func test_it_goes_round_several_blocks() -> void:
	var row: Dictionary[Vector2, Vector2] = {
		Vector2(-2.0, 0.0): Vector2(1.0, 6.0),
		Vector2(2.0, 2.0): Vector2(1.0, 6.0),
	}
	_walk(Vector3(-5.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0), row)


## The nearest way out of one block is into the next, whose kept space overlaps its own.
func test_one_between_two_blocks_too_close_to_pass_still_goes_round() -> void:
	var blocks: Dictionary[Vector2, Vector2] = {
		Vector2(0.0, -2.5): Vector2(1.0, 1.0),
		Vector2(0.0, 0.0): Vector2(1.0, 1.0),
	}
	var from: Vector3 = Vector3(0.9, 0.0, -1.2)
	var to: Vector3 = Vector3(-5.0, 0.0, -1.2)

	var next: Vector3 = WalkingPath.toward(from, to, blocks, 0.9)

	assert_ne(next, to, "not straight on into them")
