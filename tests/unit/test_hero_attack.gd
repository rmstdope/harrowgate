extends "res://tests/unit/support/aim_test.gd"
## The hero's main attack, as played: held or pressed, on one enemy, with what the roll gave
## told over whoever it happened to.

## The d20 faces and damage of the rolls a test loads: skill 12, a d8, armour 1.
const MISS: Array[int] = [19]
const HIT: Array[int] = [5, 4]
const FUMBLE: Array[int] = [20]
const KILL: Array[int] = [1, 8, 8]


## An enemy [param far] metres down the screen, the way the hero starts facing.
func _enemy(far: float = 1.8, degrees: float = 0.0) -> Enemy:
	var way: Vector3 = _screen(Vector2.DOWN).rotated(Vector3.UP, deg_to_rad(degrees))
	var enemy: Enemy = add_child_autofree(Enemy.new(HUMANOID))
	enemy.position = way * far
	hero.targets.append(enemy)
	return enemy


func _words() -> Array[String]:
	var said: Array[String] = []
	for node: Node in get_children():
		if node is OutcomeWords and not node.is_queued_for_deletion():
			said.append((node as OutcomeWords).text)
	return said


## Aims down the screen with the mouse, then presses the button once.
func _click() -> void:
	Play.click(true)
	await wait_physics_frames(1)
	Play.click(false)


func _aim_at(spot: Vector3) -> void:
	_point_at(spot)
	await wait_physics_frames(2)


func after_each() -> void:
	super()
	for node: Node in get_children():
		if node is OutcomeWords:
			node.free()


func test_a_single_press_makes_one_attack_after_the_windup() -> void:
	var enemy: Enemy = _enemy()
	await _aim_at(enemy.position)
	dice.load_faces(HIT)
	dice.load_faces(HIT)
	await _click()
	await wait_physics_frames(4)
	assert_eq(enemy.combatant.hit_points, 8, "still winding up")
	await wait_physics_frames(60)
	assert_eq(enemy.combatant.hit_points, 5)
	assert_eq(dice.left(), 2)


func test_holding_attacks_again_and_again() -> void:
	var enemy: Enemy = _enemy()
	await _aim_at(enemy.position)
	for round: int in 3:
		dice.load_faces([5, 2])
	Play.click(true)
	await wait_seconds(1.2)
	Play.click(false)
	assert_eq(enemy.combatant.hit_points, 5)


func test_x_and_the_right_trigger_attack_too() -> void:
	var enemy: Enemy = _enemy()
	dice.load_faces(HIT)
	Play.pad_x(true)
	await wait_physics_frames(2)
	Play.pad_x(false)
	await wait_physics_frames(40)
	assert_eq(enemy.combatant.hit_points, 5)
	dice.load_faces(HIT)
	Play.right_trigger(1.0)
	await wait_physics_frames(2)
	Play.right_trigger(0.0)
	await wait_physics_frames(40)
	assert_eq(enemy.combatant.hit_points, 2)


func test_the_words_rise_over_the_one_struck() -> void:
	var enemy: Enemy = _enemy()
	await _aim_at(enemy.position)
	dice.load_faces(MISS)
	await _click()
	await wait_physics_frames(10)
	assert_eq(_words(), ["Miss"] as Array[String])
	var words: OutcomeWords = find_children("*", "Label3D", false, false)[0]
	assert_almost_eq(words.position.x, enemy.position.x, 0.001)
	assert_almost_eq(words.position.z, enemy.position.z, 0.001)
	assert_between(words.position.y, 2.7, 3.2)


func test_nothing_in_reach_swings_without_a_roll_or_a_word() -> void:
	_enemy(2.5)
	await _aim_at(_screen(Vector2.DOWN) * 2.5)
	dice.load_faces(HIT)
	await _click()
	await wait_physics_frames(12)
	assert_true(hero.weapon.trail.visible)
	assert_eq(dice.left(), 2)
	assert_eq(_words().size(), 0)


func test_only_one_is_struck_and_it_is_the_nearest() -> void:
	var far: Enemy = _enemy(2.0, 30.0)
	var near: Enemy = _enemy(1.2, -20.0)
	await _aim_at(_screen(Vector2.DOWN) * 3.0)
	dice.load_faces(HIT)
	await _click()
	await wait_physics_frames(12)
	assert_eq(near.combatant.hit_points, 5)
	assert_eq(far.combatant.hit_points, 8)


func test_with_a_gamepad_the_ringed_one_is_struck_though_another_is_nearer() -> void:
	var ringed: Enemy = _enemy(2.1)
	Play.pad_button(true)
	await wait_physics_frames(2)
	var near: Enemy = _enemy(1.5, 20.0)
	await wait_physics_frames(2)
	assert_eq(hero.locked, ringed)
	dice.load_faces(HIT)
	Play.pad_x(true)
	await wait_physics_frames(12)
	assert_eq(ringed.combatant.hit_points, 5)
	assert_eq(near.combatant.hit_points, 8)


func test_a_fumble_holds_the_hero_orange_and_then_the_held_attack_goes_on() -> void:
	var enemy: Enemy = _enemy()
	await _aim_at(enemy.position)
	dice.load_faces(FUMBLE)
	dice.load_faces(HIT)
	Play.click(true)
	await wait_physics_frames(12)
	assert_eq(_words(), ["Fumble"] as Array[String])
	var words: OutcomeWords = find_children("*", "Label3D", false, false)[0]
	assert_almost_eq(words.position.x, hero.position.x, 0.001)
	assert_almost_eq(words.position.z, hero.position.z, 0.001)
	assert_eq(hero.color(), Hero.FUMBLE_COLOR)
	await wait_seconds(1.0)
	assert_eq(dice.left(), 2, "still held")
	assert_eq(hero.color(), Hero.FUMBLE_COLOR)
	await wait_seconds(0.4)
	assert_eq(hero.color(), Hero.BODY_COLOR)
	assert_eq(enemy.combatant.hit_points, 5)


func test_the_hero_walks_slowly_while_attacking_and_goes_on_turning() -> void:
	await _aim_at(_screen(Vector2.DOWN) * 3.0)
	Play.click(true)
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_almost_eq(hero.velocity.length(), Hero.SPEED * 0.35, 0.05)
	await wait_physics_frames(10)
	assert_almost_eq(hero.velocity.length(), Hero.SPEED * 0.35, 0.05, "recovering")
	_point_at(hero.position + _screen(Vector2.LEFT) * 3.0)
	await wait_physics_frames(2)
	assert_gt(_front().dot(_screen(Vector2.LEFT)), 0.9)
	Play.click(false)
	await wait_physics_frames(40)
	assert_almost_eq(hero.velocity.length(), Hero.SPEED, 0.05)


func test_at_zero_the_ring_goes_at_once_and_then_moves_to_the_next() -> void:
	var first: Enemy = _enemy(1.5)
	var second: Enemy = _enemy(2.1, 40.0)
	dice.load_faces(KILL)
	Play.pad_x(true)
	while not first.is_beaten():
		await wait_physics_frames(1)
	Play.pad_x(false)
	assert_ne(hero.locked, first)
	await wait_physics_frames(2)
	assert_eq(hero.locked, second)
	assert_almost_eq(hero.mark.global_position, second.position, NEAR)


func test_a_beaten_one_is_not_locked_on_to_nor_struck() -> void:
	var enemy: Enemy = _enemy(1.5)
	dice.load_faces(KILL)
	Play.pad_x(true)
	await wait_physics_frames(12)
	assert_true(enemy.is_beaten())
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	dice.load_faces(HIT)
	await wait_physics_frames(30)
	assert_eq(dice.left(), 2, "the hero goes on swinging at the empty air")


func test_losing_the_window_lets_go_of_attack_but_finishes_the_strike() -> void:
	var enemy: Enemy = _enemy()
	await _aim_at(enemy.position)
	dice.load_faces(HIT)
	dice.load_faces(HIT)
	Play.click(true)
	await wait_physics_frames(2)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_physics_frames(60)
	assert_eq(enemy.combatant.hit_points, 5)
	assert_eq(dice.left(), 2)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_changing_input_in_the_middle_of_a_strike_it_goes_on() -> void:
	var enemy: Enemy = _enemy()
	await _aim_at(enemy.position)
	dice.load_faces(HIT)
	dice.load_faces(HIT)
	Play.click(true)
	await wait_physics_frames(2)
	Play.pad_x(true)
	Play.click(false)
	await wait_physics_frames(35)
	assert_eq(enemy.combatant.hit_points, 2)


## An unplugged gamepad never says that it was let go.
func test_unplugging_a_gamepad_lets_go_of_attack() -> void:
	_enemy()
	Play.pad_x(true)
	await wait_physics_frames(2)
	Input.joy_connection_changed.emit(0, false)
	await wait_physics_frames(2)
	assert_false(AttackInput.held())
