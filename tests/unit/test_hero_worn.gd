extends "res://tests/unit/support/defence_test.gd"
## A weapon worn down to nothing: the parry drops, it is said at each press, and all else works
## until the weapon is whole again.


func _parry(held: bool) -> void:
	Play.right_click(held)
	await wait_physics_frames(2)


func test_at_zero_it_drops_and_says_the_weapon_is_worn_out_half_a_second_later() -> void:
	hero.combatant.weapon.durability = 1
	await _parry(true)
	dice.load_faces([5, 5])
	_blow(front)
	assert_false(hero.is_parrying())
	assert_eq(hero.since_worn_out, 0.0)
	await wait_physics_frames(12)
	assert_eq(_words(), [] as Array[String])
	await wait_physics_frames(20)
	assert_eq(_words(), ["Weapon worn out"] as Array[String])
	assert_false(hero.is_parrying())
	assert_null(_blow(front), "the second of two at once lands")


func test_a_worn_out_weapon_says_so_once_for_each_press() -> void:
	hero.combatant.weapon.durability = 0
	await _parry(true)
	assert_false(hero.is_parrying())
	await wait_seconds(0.7)
	assert_eq(_words(), ["Weapon worn out"] as Array[String])
	await wait_seconds(0.8)
	assert_eq(_words(), [] as Array[String], "not told again while held")
	assert_gt(hero.since_worn_out, 1.0)
	await _parry(false)
	await _parry(true)
	assert_lt(hero.since_worn_out, 0.2)


func test_a_worn_out_weapon_still_attacks_and_dodges() -> void:
	hero.combatant.weapon.durability = 0
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	dice.load_faces([5, 4])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await wait_physics_frames(30)
	assert_eq(dice.left(), 0)
	Play.space(true)
	await wait_physics_frames(1)
	assert_eq(hero.guard.state, Guard.State.HOP)


func test_without_the_window_a_press_says_nothing() -> void:
	hero.combatant.weapon.durability = 0
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Play.pad_shoulder(true)
	await wait_physics_frames(3)
	assert_eq(hero.since_worn_out, INF)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_with_a_worn_weapon_the_held_button_still_stops_the_attack() -> void:
	hero.combatant.weapon.durability = 0
	await _parry(true)
	Play.click(true)
	dice.load_faces([5, 4])
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_seconds(0.5)
	assert_eq(dice.left(), 2)


func test_whole_again_with_the_weapon() -> void:
	hero.combatant.weapon.durability = 0
	hero.restore()
	assert_eq(hero.combatant.weapon.durability, 12)
	hero.combatant.weapon.durability = 3
	hero.start_over(Vector3.ZERO)
	assert_eq(hero.combatant.weapon.durability, 12)
