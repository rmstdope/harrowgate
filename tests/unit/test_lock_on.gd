extends GutTest
## Which target the gamepad's soft lock-on takes [D33]: the nearest within 5 metres and within the
## arc, and one already held until another is at least a metre nearer.

const AHEAD: Vector3 = Vector3.RIGHT


## A spot on the ground [param far] metres off, [param degrees] to the side of straight ahead.
func _at(far: float, degrees: float = 0.0) -> Vector3:
	return AHEAD.rotated(Vector3.UP, deg_to_rad(degrees)) * far


func _choose(spots: Array[Vector3], held: int = -1, half_arc: float = 70.0) -> int:
	return LockOn.choose(Vector3.ZERO, AHEAD, half_arc, spots, held)


func test_no_target_is_none() -> void:
	assert_eq(_choose([]), -1)


func test_the_range_is_five_metres() -> void:
	assert_eq(_choose([_at(5.0)]), 0)
	assert_eq(_choose([_at(5.05)]), -1)


func test_the_arc_is_to_either_side() -> void:
	for side: float in [-1.0, 1.0]:
		assert_eq(_choose([_at(3.0, 69.0 * side)]), 0)
		assert_eq(_choose([_at(3.0, 71.0 * side)]), -1)
		assert_eq(_choose([_at(3.0, 24.0 * side)], -1, LockOn.STICK_ARC), 0)
		assert_eq(_choose([_at(3.0, 26.0 * side)], -1, LockOn.STICK_ARC), -1)


func test_the_arcs_are_the_agreed_ones() -> void:
	assert_eq(LockOn.STICK_ARC, 25.0)
	assert_eq(LockOn.REST_ARC, 70.0)


func test_the_nearest_is_taken() -> void:
	assert_eq(_choose([_at(4.0), _at(2.0, 30.0), _at(3.0)]), 1)


func test_a_held_target_stays_until_another_is_a_metre_nearer() -> void:
	assert_eq(_choose([_at(4.0), _at(3.1, 20.0)], 0), 0)
	assert_eq(_choose([_at(4.0), _at(2.9, 20.0)], 0), 1)
	assert_eq(_choose([_at(4.0), _at(3.0, 20.0)], 0), 1, "just a metre")


func test_a_held_target_outside_the_arc_or_range_is_dropped() -> void:
	assert_eq(_choose([_at(3.0, 90.0), _at(4.0)], 0), 1)
	assert_eq(_choose([_at(5.1), _at(4.9, 10.0)], 0), 1)
	assert_eq(_choose([_at(5.1)], 0), -1)


func test_height_does_not_count() -> void:
	assert_eq(_choose([_at(4.9) + Vector3.UP * 3.0]), 0)
