extends "res://tests/unit/support/defence_test.gd"
## A parry asked for before the sweep of a strike is over: the sweep is seen first.


func _parry(held: bool) -> void:
	Play.right_click(held)
	await wait_physics_frames(2)


func test_pressed_in_the_windup_the_whole_sweep_is_seen_and_then_the_parry_goes_up() -> void:
	await _strike(Play.right_click.bind(true))
	assert_false(hero.is_parrying())
	assert_almost_eq(await _furthest_swept_until(hero.is_parrying), HeroWeapon.THROUGH, 0.5)
	assert_true(hero.is_parrying())
	assert_true(hero.weapon.trail.visible, "fading under the parry")
	await wait_seconds(0.3)
	assert_false(hero.weapon.trail.visible)


func test_the_left_shoulder_waits_for_the_sweep_too() -> void:
	await _strike(Play.pad_shoulder.bind(true))
	assert_almost_eq(await _furthest_swept_until(hero.is_parrying), HeroWeapon.THROUGH, 0.5)
	assert_true(hero.is_parrying())


func test_pressed_in_the_sweep_it_goes_up_when_the_sweep_is_over() -> void:
	await _strike()
	await _parry(true)
	assert_false(hero.is_parrying())
	assert_almost_eq(await _furthest_swept_until(hero.is_parrying), HeroWeapon.THROUGH, 0.5)
	assert_true(hero.is_parrying())


func test_in_the_sweep_a_blow_is_not_rolled_against() -> void:
	await _strike(Play.right_click.bind(true))
	await wait_physics_frames(2)
	dice.load_faces(STOPS)
	assert_null(_blow(front))
	assert_eq(dice.left(), 1)
	assert_eq(hero.combatant.weapon.durability, 12)


func test_let_go_before_the_sweep_is_over_it_never_goes_up() -> void:
	await _strike(Play.right_click.bind(true))
	Play.right_click(false)
	for tick: int in 5:
		await wait_physics_frames(1)
		assert_false(hero.is_parrying())
	assert_true(hero.weapon.trail.visible)


func test_with_attack_still_held_it_comes_before_the_next_attack() -> void:
	await _strike(Play.right_click.bind(true))
	Play.click(true)
	dice.load_faces([5, 4])
	await wait_seconds(0.5)
	assert_true(hero.is_parrying())
	assert_eq(dice.left(), 2)


func test_with_nothing_in_reach_the_sweep_is_seen_first_too() -> void:
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await _parry(true)
	assert_almost_eq(await _furthest_swept_until(hero.is_parrying), HeroWeapon.THROUGH, 0.5)
	assert_true(hero.weapon.trail.visible)
