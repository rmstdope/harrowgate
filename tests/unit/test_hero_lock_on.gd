extends "res://tests/unit/support/aim_test.gd"
## Aiming with the gamepad: along the right stick, with a soft lock-on [D33].


func test_the_hero_faces_along_the_right_stick() -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2(-0.35, 0.0)]:
		Play.right_stick(way)
		await wait_physics_frames(2)
		assert_almost_eq(_front(), _screen(way.normalized()), NEAR, str(way))


func test_a_pushed_stick_locks_on_within_twenty_five_degrees() -> void:
	var target: Node3D = _target(_screen(Vector2.RIGHT.rotated(deg_to_rad(20.0))) * 4.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_eq(hero.locked, target)
	assert_almost_eq(_front(), _to(target.position), NEAR)
	assert_true(hero.mark.visible)
	assert_almost_eq(hero.mark.global_position, target.position, NEAR)


func test_a_stick_pushed_where_there_is_no_target_drops_the_lock_at_once() -> void:
	_target(_screen(Vector2.RIGHT) * 2.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Play.right_stick(Vector2.LEFT)
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	assert_almost_eq(_front(), _screen(Vector2.LEFT), NEAR)


func test_with_the_stick_at_rest_the_hero_locks_on_to_what_is_in_front() -> void:
	var ahead: Node3D = _target(_screen(Vector2.DOWN.rotated(deg_to_rad(60.0))) * 4.0)
	_target(_screen(Vector2.UP) * 2.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	assert_eq(hero.locked, ahead)
	assert_almost_eq(_front(), _to(ahead.position), NEAR)


func test_in_front_is_of_the_way_walked() -> void:
	var right: Node3D = _target(_screen(Vector2.RIGHT) * 4.5)
	Play.stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_eq(hero.locked, right)


func test_a_locked_target_stays_while_the_hero_walks_away_until_five_metres() -> void:
	var target: Node3D = _target(_screen(Vector2.DOWN) * 3.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	Play.stick(Vector2.UP)
	await wait_physics_frames(15)
	assert_eq(hero.locked, target, "still within range")
	assert_almost_eq(_front(), _screen(Vector2.DOWN), NEAR)
	await wait_physics_frames(15)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	assert_almost_eq(_front(), _screen(Vector2.UP), NEAR)


func test_the_hero_keeps_its_facing_when_the_target_goes_while_standing() -> void:
	var target: Node3D = _target(_screen(Vector2.RIGHT) * 3.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Play.right_stick(Vector2.ZERO)
	target.position *= 3.0
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)


func test_unplugging_a_gamepad_centres_the_right_stick() -> void:
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Input.joy_connection_changed.emit(0, false)
	await wait_physics_frames(2)
	assert_eq(AimInput.stick(), Vector2.ZERO)
	Play.stick(Vector2.LEFT)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), _screen(Vector2.LEFT), NEAR)


func test_without_the_window_the_hero_keeps_its_facing() -> void:
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_target(_screen(Vector2.DOWN) * 3.0)
	Play.right_stick(Vector2.ZERO)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_the_hero_keeps_its_target_until_another_is_a_metre_nearer() -> void:
	var first: Node3D = _target(_screen(Vector2.DOWN) * 4.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	var other: Node3D = _target(_screen(Vector2.DOWN.rotated(deg_to_rad(20.0))) * 3.5)
	await wait_physics_frames(2)
	assert_eq(hero.locked, first, "half a metre nearer")
	other.position = other.position.normalized() * 2.5
	await wait_physics_frames(2)
	assert_eq(hero.locked, other, "a metre and a half nearer")


func test_a_pushed_stick_does_not_reach_past_twenty_five_degrees() -> void:
	_target(_screen(Vector2.RIGHT.rotated(deg_to_rad(40.0))) * 3.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)


func test_pushing_the_stick_at_another_target_moves_the_lock() -> void:
	_target(_screen(Vector2.RIGHT) * 2.0)
	var far: Node3D = _target(_screen(Vector2.DOWN) * 4.5)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Play.right_stick(Vector2.DOWN)
	await wait_physics_frames(2)
	assert_eq(hero.locked, far)


func test_without_the_window_a_held_stick_walks_no_further() -> void:
	Play.stick(Vector2.RIGHT)
	await wait_physics_frames(3)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Play.stick(Vector2.DOWN)
	await wait_physics_frames(2)
	assert_eq(hero.velocity, Vector3.ZERO)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_the_mark_is_a_thin_yellow_ring_flat_on_the_floor_with_a_dark_edge() -> void:
	var rings: Array[Node] = hero.mark.get_children()
	assert_eq(rings.size(), 2)
	var edge: TorusMesh = (rings[0] as MeshInstance3D).mesh
	var yellow: TorusMesh = (rings[1] as MeshInstance3D).mesh
	assert_almost_eq((yellow.inner_radius + yellow.outer_radius) / 2.0, 0.9, 0.001)
	assert_lt(yellow.outer_radius - yellow.inner_radius, 0.15)
	assert_lt(edge.inner_radius, yellow.inner_radius)
	assert_gt(edge.outer_radius, yellow.outer_radius)
	var color: Color = (yellow.material as StandardMaterial3D).albedo_color
	assert_gt(color.r, 0.9)
	assert_lt(color.b, 0.4)
	assert_lt((edge.material as StandardMaterial3D).albedo_color.get_luminance(), 0.1)
	assert_lt((rings[1] as MeshInstance3D).scale.y, 0.2, "flat")
