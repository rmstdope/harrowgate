extends "res://tests/unit/support/aim_test.gd"
## The hero taking blows: the flash, falling, and ignoring all input until the fight starts over.


func _blow(damage: int) -> void:
	hero.struck(Hit.new(hero.combatant, damage, true), Vector3(0.0, 0.0, -2.0))


func test_damage_flashes_the_hero_white_for_a_fifth_of_a_second() -> void:
	_blow(4)
	assert_eq(hero.combatant.hit_points, 11)
	assert_eq(hero.color(), Color.WHITE)
	await wait_seconds(0.3)
	assert_eq(hero.color(), Hero.BODY_COLOR)


func test_a_blow_armour_takes_whole_changes_nothing() -> void:
	_blow(1)
	assert_eq(hero.color(), Hero.BODY_COLOR)


func test_a_blow_does_not_stop_the_heros_own_strike() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	dice.load_faces([5, 4])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	_blow(4)
	await wait_seconds(0.3)
	assert_eq((enemy as Enemy).combatant.hit_points, 5)


func test_beaten_it_falls_away_from_the_striker_and_the_ring_goes() -> void:
	_target(Vector3(0.0, 0.0, 3.0))
	Play.right_stick(Vector2(0.0, 1.0).rotated(camera.rotation.y))
	Play.pad_button(true)
	await wait_physics_frames(2)
	_blow(20)
	assert_true(hero.is_beaten())
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	await wait_seconds(0.37)
	assert_gt(hero.body.global_basis.y.z, 0.9)


func test_beaten_all_input_is_ignored_and_its_own_strike_comes_to_nothing() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	dice.load_faces([5, 4])
	Play.click(true)
	await wait_physics_frames(2)
	_blow(20)
	var facing: Vector3 = hero.facing
	Play.key(KEY_W, true)
	_point_at(Vector3(3.0, 0.0, 0.0))
	await wait_seconds(0.5)
	assert_eq(hero.position, Vector3.ZERO)
	assert_eq(hero.facing, facing)
	assert_eq(dice.left(), 2)
	assert_false(hero.weapon.trail.visible)


func test_started_over_it_is_whole_and_what_is_still_held_counts_at_once() -> void:
	_blow(20)
	Play.key(KEY_W, true)
	await wait_physics_frames(10)
	hero.start_over(Vector3.ZERO)
	assert_false(hero.is_beaten())
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(hero.body.basis, Basis.IDENTITY)
	await wait_physics_frames(5)
	assert_gt(hero.position.length(), 0.3)
