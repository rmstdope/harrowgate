extends GutTest
## Walking is asked for with W A S D or the left stick. The direction is the screen's: x to the
## right, y down, at most one long.

const Play := preload("res://tests/unit/support/play.gd")


func before_all() -> void:
	WalkInput.install()


func after_each() -> void:
	Play.let_go()


func test_nothing_held_asks_for_nothing() -> void:
	assert_eq(WalkInput.direction(), Vector2.ZERO)


func test_each_key_walks_its_screen_direction_at_full_speed() -> void:
	var expected: Dictionary[Key, Vector2] = {
		KEY_W: Vector2.UP, KEY_A: Vector2.LEFT, KEY_S: Vector2.DOWN, KEY_D: Vector2.RIGHT
	}
	for code: Key in expected:
		Play.key(code, true)
		assert_eq(WalkInput.direction(), expected[code], OS.get_keycode_string(code))
		Play.key(code, false)
		assert_eq(WalkInput.direction(), Vector2.ZERO, "let go")


func test_two_keys_walk_diagonally_no_faster_than_one() -> void:
	Play.key(KEY_W, true)
	Play.key(KEY_D, true)
	assert_almost_eq(WalkInput.direction(), Vector2(1.0, -1.0).normalized(), Vector2.ONE * 0.001)


func test_opposite_keys_cancel_out() -> void:
	Play.key(KEY_W, true)
	Play.key(KEY_S, true)
	Play.key(KEY_A, true)
	Play.key(KEY_D, true)
	assert_eq(WalkInput.direction(), Vector2.ZERO)


func test_the_further_the_stick_is_pushed_the_faster() -> void:
	Play.stick(Vector2(0.4, 0.0))
	var gentle: float = WalkInput.direction().x
	Play.stick(Vector2(0.7, 0.0))
	var firmer: float = WalkInput.direction().x
	Play.stick(Vector2(1.0, 0.0))
	assert_between(gentle, 0.01, 0.5)
	assert_between(firmer, gentle + 0.1, 0.9)
	assert_almost_eq(WalkInput.direction().x, 1.0, 0.001)


func test_a_stick_at_rest_asks_for_nothing() -> void:
	Play.stick(Vector2(0.12, -0.12))
	assert_eq(WalkInput.direction(), Vector2.ZERO)


func test_a_drifting_stick_does_not_bend_the_way_of_a_key() -> void:
	Play.stick(Vector2(0.0, -0.15))
	Play.key(KEY_D, true)
	assert_eq(WalkInput.direction(), Vector2.RIGHT)


func test_key_and_stick_together_are_never_faster_than_one() -> void:
	Play.stick(Vector2(1.0, 0.0))
	Play.key(KEY_D, true)
	assert_almost_eq(WalkInput.direction().length(), 1.0, 0.001)


func test_releasing_the_stick_leaves_the_keys() -> void:
	Play.key(KEY_W, true)
	Play.stick(Vector2(1.0, 0.0))
	WalkInput.release_stick()
	assert_eq(WalkInput.direction(), Vector2.UP)


func test_releasing_the_keys_leaves_nothing_held() -> void:
	Play.key(KEY_W, true)
	WalkInput.release_keys()
	assert_eq(WalkInput.direction(), Vector2.ZERO)
