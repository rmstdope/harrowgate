extends "res://tests/unit/support/defence_test.gd"
## A dodge pressed during the sweep of a strike: remembered, and hopped when the sweep is over.


func _press() -> void:
	Play.space(true)
	await wait_physics_frames(1)
	Play.space(false)


func _until_down() -> void:
	await wait_seconds(0.8)


func _hopping() -> bool:
	return hero.guard.state == Guard.State.HOP


func _until_the_hop() -> void:
	await _until(_hopping)


func test_pressed_in_the_sweep_it_hops_when_the_sweep_is_over() -> void:
	await _strike()
	await _press()
	assert_eq(hero.guard.state, Guard.State.DOWN)
	dice.load_faces(STOPS)
	assert_null(_blow(front), "not rolled until the hop starts")
	var pressed_at: int = Engine.get_physics_frames()
	assert_almost_eq(await _furthest_swept_until(_hopping), HeroWeapon.THROUGH, 0.5)
	assert_lte(Engine.get_physics_frames() - pressed_at, 6)
	assert_not_null(_blow(front))


func test_pressed_twice_in_the_sweep_it_hops_once() -> void:
	await _strike()
	var facing: Vector3 = hero.facing
	await _press()
	Play.pad_a(true)
	await wait_physics_frames(1)
	Play.pad_a(false)
	await _until_down()
	await _until_down()
	assert_almost_eq(hero.position, -facing * 2.0, NEAR)


func test_the_way_of_a_waiting_hop_is_the_way_walked_when_it_starts() -> void:
	await _strike()
	await _press()
	Play.key(KEY_D, true)
	await _until_the_hop()
	var from: Vector3 = hero.position
	await wait_physics_frames(10)
	assert_gt((hero.position - from).normalized().dot(_screen(Vector2.RIGHT)), 0.99)


func test_with_parry_held_it_hops_first_and_the_parry_comes_after() -> void:
	await _strike(Play.right_click.bind(true))
	await _press()
	await _until_the_hop()
	assert_false(hero.is_parrying())
	await _until_down()
	assert_true(hero.is_parrying())


func test_with_attack_still_held_the_hop_comes_before_the_next_attack() -> void:
	await _strike()
	Play.click(true)
	dice.load_faces([5, 4])
	await _press()
	await _until_the_hop()
	assert_eq(dice.left(), 2)


func test_losing_the_window_forgets_a_waiting_hop_and_finishes_the_sweep() -> void:
	await _strike()
	await _press()
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var back: Callable = func() -> bool:
		return _weapon_angle() > 0.0 and not hero.weapon.trail.visible
	assert_almost_eq(await _furthest_swept_until(back), HeroWeapon.THROUGH, 0.5)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait_physics_frames(3)
	assert_eq(hero.guard.state, Guard.State.DOWN)


func test_beaten_in_the_sweep_a_waiting_hop_is_forgotten() -> void:
	await _strike()
	await _press()
	_blow(front, 40, false)
	hero.start_over(Vector3.ZERO)
	await wait_physics_frames(10)
	assert_eq(hero.guard.state, Guard.State.DOWN)


func test_a_waiting_hop_leaves_the_trail_where_the_strike_was_made() -> void:
	await _strike()
	await _press()
	var trail: MeshInstance3D = hero.weapon.trail
	var at: Vector3 = trail.global_position
	await _until_the_hop()
	await wait_physics_frames(6)
	assert_gt(hero.position.length(), 0.5)
	assert_true(trail.visible)
	assert_almost_eq(trail.global_position, at, NEAR)
	await _until_down()
	assert_false(trail.visible)
	assert_almost_eq(trail.global_position, hero.global_position, NEAR, "back on the hero")


func test_a_on_the_gamepad_is_remembered_and_unplugging_forgets_it() -> void:
	await _strike()
	Play.pad_a(true)
	await wait_physics_frames(1)
	Play.pad_a(false)
	await _until_the_hop()
	await _until_down()
	hero.start_over(Vector3.ZERO)
	await _strike()
	await _press()
	Input.joy_connection_changed.emit(0, false)
	await wait_physics_frames(8)
	assert_eq(hero.guard.state, Guard.State.DOWN)


func test_pressed_in_the_windup_of_a_strike_that_sweeps_it_is_not_remembered() -> void:
	await _strike(
		func() -> void:
			Play.space(true)
			await wait_physics_frames(1)
			Play.space(false)
	)
	await wait_seconds(0.5)
	assert_eq(hero.position, Vector3.ZERO)
