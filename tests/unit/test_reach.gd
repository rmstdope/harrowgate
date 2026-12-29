extends GutTest
## Which one a strike lands on: within 2.2 metres and 55 degrees to either side, the ringed one
## first.

const AHEAD: Vector3 = Vector3.FORWARD


func _at(degrees: float, far: float) -> Vector3:
	return AHEAD.rotated(Vector3.UP, deg_to_rad(degrees)) * far


func _choose(spots: Array[Vector3], ringed: int = -1) -> int:
	return Reach.choose(Vector3.ZERO, AHEAD, spots, ringed)


func test_the_reach_is_two_point_two_metres() -> void:
	assert_eq(_choose([_at(0.0, 2.2)]), 0)
	assert_eq(_choose([_at(0.0, 2.21)]), -1)


func test_the_arc_is_fifty_five_degrees_to_either_side() -> void:
	for side: float in [-1.0, 1.0]:
		assert_eq(_choose([_at(55.0 * side, 2.0)]), 0)
		assert_eq(_choose([_at(56.0 * side, 2.0)]), -1)


func test_the_nearest_in_front_is_struck() -> void:
	assert_eq(_choose([_at(0.0, 2.0), _at(30.0, 1.2), _at(180.0, 1.0)]), 1)


func test_the_ringed_one_is_struck_though_another_is_nearer() -> void:
	assert_eq(_choose([_at(0.0, 1.0), _at(20.0, 2.1)], 1), 1)


func test_a_ringed_one_out_of_reach_gives_way_to_the_nearest() -> void:
	assert_eq(_choose([_at(0.0, 1.0), _at(20.0, 3.0)], 1), 0)


func test_height_does_not_count() -> void:
	assert_eq(_choose([_at(0.0, 2.2) + Vector3.UP * 5.0]), 0)
