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


func test_the_weapon_stands_upright_in_front_and_the_colour_stays() -> void:
	await _parry(true)
	var blade: MeshInstance3D = hero.weapon.blade
	assert_almost_eq(blade.position, Vector3(0.0, 1.2, -0.85), NEAR)
	var size: Vector3 = (blade.mesh as BoxMesh).size
	assert_gt(size.y, size.x * 5.0)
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


func test_the_weapon_turns_towards_where_a_stopped_blow_came_from() -> void:
	await _parry(true)
	dice.load_faces(STOPS)
	var side: Vector3 = hero.global_basis.x * 2.0
	_blow(side)
	await wait_physics_frames(1)
	assert_almost_eq(hero.weapon.blade.position, Vector3(0.85, 1.2, 0.0), NEAR)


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


func test_a_windup_is_finished_and_then_the_parry_goes_up_cutting_the_recovery() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	dice.load_faces([5, 4])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	Play.right_click(true)
	await wait_physics_frames(2)
	assert_false(hero.is_parrying(), "winding up")
	await wait_physics_frames(10)
	assert_eq(dice.left(), 0)
	assert_true(hero.is_parrying())
	assert_false(hero.weapon.trail.visible)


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
