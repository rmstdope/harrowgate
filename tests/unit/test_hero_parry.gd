extends "res://tests/unit/support/defence_test.gd"
## The held parry, as played: up while its button is held, rolled against what comes from the
## front half, wearing the weapon by what it stops, and dropped when the weapon is worn out.


func _parry(held: bool) -> void:
	Play.right_click(held)
	await wait_physics_frames(2)


func test_it_is_up_while_the_right_button_or_the_left_shoulder_is_held() -> void:
	await _parry(true)
	assert_true(hero.is_parrying())
	await _parry(false)
	assert_false(hero.is_parrying())
	Play.pad_shoulder(true)
	await wait_physics_frames(2)
	assert_true(hero.is_parrying())
	Play.pad_shoulder(false)
	await wait_physics_frames(2)
	assert_false(hero.is_parrying())


func test_held_on_either_input_counts() -> void:
	await _parry(true)
	Play.pad_shoulder(true)
	await wait_physics_frames(2)
	await _parry(false)
	assert_true(hero.is_parrying())


func test_the_weapon_lies_across_the_front_at_its_own_length_and_the_colour_stays() -> void:
	var ready: float = (hero.weapon.blade.mesh as BoxMesh).size.z
	await _parry(true)
	var blade: MeshInstance3D = hero.weapon.blade
	assert_almost_eq(blade.position, Vector3(0.0, 1.3, -0.8), NEAR)
	assert_almost_eq((blade.mesh as BoxMesh).size.z, ready, 0.001, "no longer than before")
	var along: Vector3 = blade.basis.z.normalized()
	assert_gt(absf(along.x), 0.95, "across")
	assert_between(-along.y / along.x, 0.05, 0.25, "close to level, the left end higher")
	assert_eq(hero.color(), Hero.BODY_COLOR)


func test_a_stopped_hit_takes_one_durability_and_no_hit_points_and_says_so() -> void:
	await _parry(true)
	dice.load_faces(STOPS)
	var defence: Defence = _blow(front)
	assert_true(defence.stopped_the_hit())
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(hero.combatant.weapon.durability, 11)
	assert_eq(get_children().filter(func(n: Node) -> bool: return n is Spark).size(), 1)
	await wait_physics_frames(2)
	var flash: StandardMaterial3D = (hero.weapon.blade.mesh as BoxMesh).material
	assert_eq(flash.albedo_color, Color.WHITE)
	await wait_seconds(0.3)
	assert_eq(flash.albedo_color, HeroWeapon.BLADE_COLOR)
	assert_true(hero.is_parrying())


func test_a_blow_stopped_from_the_side_turns_it_partly_there_and_knocks_it_away() -> void:
	await _parry(true)
	var at: Vector3 = hero.position
	dice.load_faces(STOPS)
	_blow(hero.global_basis.x * 2.0)
	await _until(func() -> bool: return hero.recoil.amount() > 0.99)
	var blade: Vector3 = hero.weapon.blade.position
	var turned: float = 90.0 * Recoil.TURN_SHARE
	var out: Vector3 = Vector3(0.0, 0.0, -0.7).rotated(Vector3.UP, -deg_to_rad(turned))
	assert_almost_eq(blade, out + Vector3(-0.2, 1.25, 0.0), Vector3.ONE * 0.02)
	assert_eq(hero.position, at, "not moved on the ground")
	await wait_seconds(0.5)
	assert_almost_eq(hero.weapon.blade.position, Vector3(0.0, 1.3, -0.8), NEAR)
	var capsule: MeshInstance3D = hero.body.get_child(0) as MeshInstance3D
	assert_almost_eq(capsule.position, Vector3(0.0, Hero.HEIGHT / 2.0, 0.0), NEAR)


func test_the_plain_shape_tips_away_from_a_stopped_blow_about_its_foot() -> void:
	await _parry(true)
	dice.load_faces(STOPS)
	_blow(front)
	await _until(func() -> bool: return hero.recoil.amount() > 0.99)
	var capsule: MeshInstance3D = hero.body.get_child(0) as MeshInstance3D
	assert_gt(capsule.position.z, 0.08, "back, the front being -Z")
	assert_almost_eq(
		capsule.transform.affine_inverse() * Vector3.ZERO, Vector3(0.0, -0.9, 0.0), NEAR
	)


func test_a_failed_parry_does_not_move_it() -> void:
	await _parry(true)
	_blow(front, 1, false)
	await wait_physics_frames(2)
	assert_eq(hero.recoil.amount(), 0.0, "a critical")
	for faces: Array[int] in [FAILS, STOPS]:
		dice.load_faces(faces)
		_blow(front if faces == FAILS else behind)
		await wait_physics_frames(2)
		assert_eq(hero.recoil.amount(), 0.0)


func test_a_failed_parry_hurts_and_costs_the_weapon_nothing() -> void:
	await _parry(true)
	dice.load_faces(FAILS)
	var defence: Defence = _blow(front)
	assert_false(defence.stopped_the_hit())
	assert_eq(hero.combatant.hit_points, 10)
	assert_eq(hero.combatant.weapon.durability, 12)
	assert_true(hero.is_parrying())


func test_only_the_front_half_is_covered() -> void:
	await _parry(true)
	dice.load_faces(STOPS)
	assert_null(_blow(behind))
	assert_eq(dice.left(), 1)
	assert_eq(hero.combatant.hit_points, 10)
	assert_eq(hero.combatant.weapon.durability, 12)
	var nearly_behind: Vector3 = front.rotated(Vector3.UP, deg_to_rad(91.0))
	assert_null(_blow(nearly_behind))
	var at_the_side: Vector3 = front.rotated(Vector3.UP, deg_to_rad(89.0))
	assert_not_null(_blow(at_the_side))


func test_a_critical_is_not_parried() -> void:
	await _parry(true)
	dice.load_faces(STOPS)
	assert_null(_blow(front, 5, false))
	assert_eq(hero.combatant.hit_points, 10)
	assert_eq(hero.combatant.weapon.durability, 12)


func test_without_the_parry_nothing_is_rolled() -> void:
	dice.load_faces(STOPS)
	assert_null(_blow(front))
	assert_eq(dice.left(), 1)


func test_it_walks_at_half_speed_and_goes_on_turning() -> void:
	await _parry(true)
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_almost_eq(hero.velocity.length(), Hero.SPEED * 0.5, 0.05)
	_point_at(hero.position + _screen(Vector2.LEFT) * 3.0)
	await wait_physics_frames(2)
	assert_gt(_front().dot(_screen(Vector2.LEFT)), 0.9)


func test_it_cannot_attack_while_held_and_the_attack_begins_when_let_go() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await _parry(true)
	Play.click(true)
	dice.load_faces([5, 4])
	await wait_seconds(0.5)
	assert_eq(dice.left(), 2)
	await _parry(false)
	await wait_physics_frames(15)
	assert_eq(dice.left(), 0)


func test_a_fumble_is_not_cut_short() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	dice.load_faces([20])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await wait_physics_frames(12)
	await _parry(true)
	assert_false(hero.is_parrying())
	await wait_seconds(1.3)
	assert_true(hero.is_parrying())


func test_losing_the_window_lets_go_of_the_parry() -> void:
	await _parry(true)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_physics_frames(2)
	assert_false(hero.is_parrying())
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_unplugging_a_gamepad_lets_go_of_the_parry() -> void:
	Play.pad_shoulder(true)
	await wait_physics_frames(2)
	Input.joy_connection_changed.emit(0, false)
	await wait_physics_frames(2)
	assert_false(hero.is_parrying())


func test_beaten_the_parry_drops() -> void:
	await _parry(true)
	_blow(behind, 40)
	assert_true(hero.is_beaten())
	assert_false(hero.is_parrying())
