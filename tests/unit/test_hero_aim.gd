extends "res://tests/unit/support/aim_test.gd"
## Aiming with the mouse: the hero faces the floor under the cursor [D33], and changing between
## that and the gamepad.


func test_nothing_touched_the_hero_faces_down_the_screen_with_no_mark() -> void:
	_target(_screen(Vector2.DOWN) * 3.0)
	await wait_physics_frames(3)
	assert_almost_eq(_front(), _screen(Vector2.DOWN), NEAR)
	assert_false(hero.mark.visible)
	assert_false(hero.hides_cursor())


func test_the_hero_faces_the_floor_under_the_cursor() -> void:
	for spot: Vector3 in [Vector3(3.0, 0.0, 0.5), Vector3(-1.0, 0.0, -4.0)]:
		_point_at(spot)
		await wait_physics_frames(2)
		assert_almost_eq(_front(), spot.normalized(), NEAR, str(spot))


func test_the_hero_walks_one_way_at_full_speed_and_faces_the_cursor() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	Play.key(KEY_A, true)
	await wait_physics_frames(20)
	assert_almost_eq(hero.velocity, _screen(Vector2.LEFT) * 6.0, NEAR)
	# The view moves after the hero in each tick, so the aim is a tick behind it.
	assert_almost_eq(_front(), _to(_under_cursor()), Vector3.ONE * 0.03)


func test_the_cursor_on_the_hero_keeps_the_facing() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	_point_at(Vector3.ZERO)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), Vector3.RIGHT, NEAR)


func test_a_cursor_outside_the_picture_leaves_the_last_place() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	Play.mouse(Vector2(-50.0, -50.0))
	await wait_physics_frames(2)
	assert_almost_eq(_front(), Vector3.RIGHT, NEAR)


func test_the_mouse_never_locks_on() -> void:
	var target: Node3D = _target(Vector3(3.0, 0.0, 0.0))
	_point_at(target.position)
	await wait_physics_frames(3)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)


func test_changing_to_the_mouse_and_back() -> void:
	var target: Node3D = _target(_screen(Vector2.DOWN) * 3.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	assert_true(hero.hides_cursor())
	var up: Vector3 = _screen(Vector2.UP)
	_point_at(up * 4.0)
	await wait_physics_frames(2)
	assert_false(hero.hides_cursor())
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	assert_almost_eq(_front(), up, NEAR)
	Play.right_stick(Vector2(0.1, 0.0))
	await wait_physics_frames(2)
	assert_false(hero.hides_cursor(), "a stick at rest")
	Play.pad_button(false)
	Play.pad_button(true)
	await wait_physics_frames(2)
	assert_true(hero.hides_cursor())
	assert_null(hero.locked, "behind the hero now")
	Play.right_stick(Vector2.DOWN)
	await wait_physics_frames(2)
	assert_eq(hero.locked, target)


func test_a_pointer_given_from_outside_the_window_is_aimed_at_instead_of_the_cursor() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	AimInput.pointed = camera.unproject_position(Vector3(0.0, 0.0, -4.0))
	await wait_physics_frames(2)
	assert_almost_eq(_front(), Vector3.FORWARD, NEAR)
	AimInput.pointed = Vector2.INF
	await wait_physics_frames(2)
	assert_almost_eq(_front(), Vector3.RIGHT, NEAR)
