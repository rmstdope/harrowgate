extends GutTest
## When the enemy comes, warns, strikes, gives up and reels, apart from any scene.

var behaviour: EnemyBehaviour


func before_each() -> void:
	behaviour = EnemyBehaviour.new()


## Lets [param seconds] pass with the hero [param far] away. True if a blow landed.
func _run(seconds: float, far: float, beaten: bool = false) -> bool:
	var struck: bool = false
	for step: int in roundi(seconds / 0.005):
		struck = behaviour.advance(0.005, far, beaten) or struck
	return struck


func _warn() -> void:
	_run(0.01, 1.4)
	assert_eq(behaviour.state, EnemyBehaviour.State.WINDUP)


func test_it_waits_until_the_hero_is_within_eight_metres() -> void:
	_run(1.0, 8.1)
	assert_eq(behaviour.state, EnemyBehaviour.State.WAITING)
	_run(0.01, 8.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)


func test_it_comes_until_it_is_near_enough_to_warn() -> void:
	_run(0.01, 4.0)
	_run(1.0, 1.45)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)
	_run(0.01, 1.4)
	assert_eq(behaviour.state, EnemyBehaviour.State.WINDUP)


func test_a_hero_already_nearer_is_warned_without_coming_any_closer() -> void:
	# One step to notice the hero, the next to warn.
	_run(0.01, 1.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.WINDUP)


func test_the_blow_lands_after_the_warning_wherever_the_hero_has_gone() -> void:
	_warn()
	assert_false(_run(0.43, 5.0), "still drawing back")
	assert_true(_run(0.03, 5.0))
	assert_eq(behaviour.state, EnemyBehaviour.State.RECOVERY)


func test_it_stands_nine_tenths_after_the_blow() -> void:
	_warn()
	_run(0.46, 1.4)
	assert_false(_run(0.85, 1.4))
	assert_eq(behaviour.state, EnemyBehaviour.State.RECOVERY)
	_run(0.06, 3.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)


func test_a_fumble_holds_it_two_seconds() -> void:
	_warn()
	_run(0.46, 1.4)
	behaviour.fumble()
	_run(1.95, 1.4)
	assert_eq(behaviour.state, EnemyBehaviour.State.FUMBLE)
	_run(0.1, 3.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)


func test_a_stopped_blow_never_comes_and_it_reels_nine_tenths() -> void:
	_warn()
	behaviour.reel()
	assert_false(_run(0.85, 1.4))
	assert_eq(behaviour.state, EnemyBehaviour.State.REELING)
	_run(0.1, 3.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)


func test_past_eleven_metres_it_gives_up_and_within_eight_comes_again() -> void:
	_run(0.01, 4.0)
	_run(0.01, 11.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)
	_run(0.01, 11.1)
	assert_eq(behaviour.state, EnemyBehaviour.State.RETURNING)
	_run(0.5, 9.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.RETURNING)
	_run(0.01, 8.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)
	_run(0.01, 12.0)
	behaviour.arrived()
	assert_eq(behaviour.state, EnemyBehaviour.State.WAITING)


func test_with_the_hero_beaten_it_neither_comes_nor_strikes() -> void:
	_run(1.0, 2.0, true)
	assert_eq(behaviour.state, EnemyBehaviour.State.WAITING)
	_run(0.01, 4.0)
	_run(0.01, 1.0, true)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)


func test_a_blow_is_due_only_at_the_end_of_the_warning() -> void:
	_warn()
	assert_false(behaviour.blow_is_due(0.017))
	_run(0.44, 1.4)
	assert_true(behaviour.blow_is_due(0.017))


func test_the_blow_reaches_two_point_three_metres_and_sixty_degrees_to_each_side() -> void:
	var front: Vector3 = Vector3.FORWARD
	for degrees: float in [0.0, 59.9, -59.9]:
		var way: Vector3 = front.rotated(Vector3.UP, deg_to_rad(degrees))
		assert_true(EnemyBehaviour.reaches(Vector3.ZERO, front, way * 2.29), str(degrees))
		assert_false(EnemyBehaviour.reaches(Vector3.ZERO, front, way * 2.35), str(degrees))
	for degrees: float in [61.0, -61.0, 180.0]:
		var way: Vector3 = front.rotated(Vector3.UP, deg_to_rad(degrees))
		assert_false(EnemyBehaviour.reaches(Vector3.ZERO, front, way), str(degrees))


func test_another_kind_stops_warns_stands_and_reels_in_its_own_numbers() -> void:
	behaviour = EnemyBehaviour.new(2.2, 0.9, 1.3, 1.3)
	_run(0.01, 2.3)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)
	_run(0.01, 2.2)
	assert_eq(behaviour.state, EnemyBehaviour.State.WINDUP)
	assert_false(_run(0.45, 2.2))
	assert_almost_eq(behaviour.windup_share(), 0.5, 0.02)
	assert_true(_run(0.46, 9.0))
	assert_eq(behaviour.windup_share(), 0.0)
	_run(1.25, 9.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.RECOVERY)
	_run(0.1, 9.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)
	behaviour.reel()
	_run(1.25, 9.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.REELING)
	_run(0.1, 9.0)
	assert_eq(behaviour.state, EnemyBehaviour.State.COMING)
