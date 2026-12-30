extends GutTest
## The fight in the real room: the two enemies in their places, what happens when they are beaten
## and when the hero is, and the health in the corner.

const Play := preload("res://tests/unit/support/play.gd")
const LoadedDice := preload("res://tests/unit/support/loaded_dice.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
const PLACE: Vector3 = Vector3(9.0, 0.0, -4.0)
const MONSTER_PLACE: Vector3 = Vector3(-7.0, 0.0, 8.0)
const NEAR: Vector3 = Vector3.ONE * 0.01

var room: Location
var hero: Hero
var foe: HumanoidEnemy
var foe_dice: LoadedDice
var monster: Monster
var monster_dice: LoadedDice


func before_each() -> void:
	room = add_child_autofree(LOCATION.instantiate())
	hero = room.hero
	foe = room.enemies[0]
	foe_dice = LoadedDice.new()
	foe.dice = foe_dice
	monster = room.enemies[1]
	monster_dice = LoadedDice.new()
	monster.dice = monster_dice
	await wait_physics_frames(2)


func after_each() -> void:
	Play.let_go()
	# Lets physics drop this room's bodies before the next is built on top of them.
	await wait_physics_frames(2)


func _beat(damage: int = 100) -> void:
	foe.struck(Hit.new(foe.combatant, damage, true), hero.position)


func _beat_monster() -> void:
	monster.struck(Hit.new(monster.combatant, 100, true), hero.position)


func _beat_both() -> void:
	_beat()
	_beat_monster()


func _beat_hero() -> void:
	hero.struck(Hit.new(hero.combatant, 100, true), foe.position)


func test_both_enemies_stand_in_their_places_facing_down_the_screen_and_wait() -> void:
	assert_eq(room.enemies.size(), 2)
	assert_eq(hero.targets, [foe, monster] as Array[Enemy])
	await wait_seconds(0.5)
	assert_eq(foe.position, PLACE)
	assert_eq(monster.position, MONSTER_PLACE)
	var down: Vector3 = Vector3.BACK.rotated(Vector3.UP, room.camera.rotation.y)
	assert_almost_eq(foe.facing(), down, NEAR)
	assert_almost_eq(monster.facing(), down, NEAR)
	assert_false(monster.mark.visible)
	assert_eq(monster.mark.floor_half, Location.HALF_FLOOR)
	assert_eq(room.health.count.text, "14 / 14")


func test_the_hero_cannot_walk_through_it() -> void:
	foe.prey = null
	hero.position = PLACE + Vector3(-1.5, 0.0, 0.0)
	# S and D together push straight towards +X.
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(30)
	assert_almost_eq(hero.position, PLACE - Vector3(1.0, 0.0, 0.0), Vector3.ONE * 0.02)


func test_the_hero_slides_round_it() -> void:
	foe.prey = null
	# Pushing towards +X, a little to one side of its middle.
	hero.position = PLACE + Vector3(-1.5, 0.0, 0.4)
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(60)
	assert_gt(hero.position.x, PLACE.x + 1.0)
	assert_eq(hero.position.y, 0.0)


func test_it_walks_round_a_block_to_the_hero() -> void:
	# The long block at 7, -6 lies between.
	foe.position = Vector3(7.0, 0.0, -8.0)
	hero.position = Vector3(7.0, 0.0, -3.0)
	for tick: int in 240:
		await wait_physics_frames(1)
		if foe.behaviour.state == EnemyBehaviour.State.WINDUP:
			break
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.WINDUP)
	assert_lte(foe.position.distance_to(hero.position), 1.71)


func test_a_new_one_stands_a_second_and_a_half_after_and_the_hero_is_whole() -> void:
	foe.prey = null
	monster.prey = null
	hero.struck(Hit.new(hero.combatant, 5, true), PLACE)
	_beat_both()
	await wait_seconds(1.3)
	assert_true(foe.is_beaten())
	assert_eq(hero.combatant.hit_points, 10)
	await wait_seconds(0.4)
	assert_false(foe.is_beaten())
	assert_eq(foe.position, PLACE)
	assert_eq(foe.combatant.hit_points, 8)
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(hero.position, Vector3.ZERO)


func test_it_waits_until_the_hero_is_three_metres_from_the_place() -> void:
	_beat_both()
	hero.position = PLACE + Vector3(-2.9, 0.0, 0.0)
	hero.struck(Hit.new(hero.combatant, 5, true), PLACE)
	await wait_seconds(2.0)
	assert_true(foe.is_beaten())
	assert_eq(hero.combatant.hit_points, 10)
	hero.position = PLACE + Vector3(-3.05, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_false(foe.is_beaten())
	assert_eq(hero.combatant.hit_points, 14)
	await wait_physics_frames(3)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.COMING, "sets off at once")


func test_two_seconds_after_the_hero_is_beaten_the_fight_starts_over() -> void:
	hero.position = PLACE + Vector3(-2.0, 0.0, 0.0)
	_beat(4)
	await wait_seconds(0.3)
	_beat_hero()
	var at: Vector3 = foe.position
	await wait_seconds(1.8)
	assert_true(hero.is_beaten())
	assert_eq(foe.position, at, "the enemy stops")
	await wait_seconds(0.3)
	assert_false(hero.is_beaten())
	assert_eq(hero.position, Vector3.ZERO)
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(foe.position, PLACE)
	assert_eq(foe.combatant.hit_points, 8)
	assert_false(foe.health_bar.visible)
	assert_almost_eq(room.camera.aim(), Vector3.ZERO, NEAR, "the view in place at once")


func test_both_beaten_at_once_the_fight_starts_over() -> void:
	_beat_both()
	_beat_hero()
	await wait_seconds(2.1)
	assert_false(hero.is_beaten())
	assert_false(foe.is_beaten())


func test_the_ring_follows_the_enemy_as_it_moves() -> void:
	hero.position = PLACE + Vector3(-4.0, 0.0, 0.0)
	Play.pad_button(true)
	Play.right_stick(Vector2(1.0, 0.0).rotated(room.camera.rotation.y))
	await wait_physics_frames(30)
	assert_eq(hero.locked, foe)
	assert_almost_eq(hero.mark.global_position, foe.position, Vector3.ONE * 0.1)


func test_one_beaten_while_the_other_stands_stays_gone_and_heals_nobody() -> void:
	foe.prey = null
	monster.prey = null
	hero.struck(Hit.new(hero.combatant, 5, true), PLACE)
	_beat()
	await wait_seconds(2.0)
	assert_true(foe.is_beaten())
	assert_eq(hero.combatant.hit_points, 10)
	_beat_monster()
	await wait_seconds(1.3)
	assert_true(monster.is_beaten())
	await wait_seconds(0.4)
	assert_false(foe.is_beaten())
	assert_false(monster.is_beaten())
	assert_eq(monster.position, MONSTER_PLACE)
	assert_eq(hero.combatant.hit_points, 14)


func test_both_wait_until_the_hero_is_clear_of_the_monsters_place_too() -> void:
	_beat_both()
	hero.position = MONSTER_PLACE + Vector3(2.9, 0.0, 0.0)
	await wait_seconds(2.0)
	assert_true(foe.is_beaten())
	assert_true(monster.is_beaten())


func test_the_hero_beaten_the_fight_starts_over_with_no_mark() -> void:
	hero.position = MONSTER_PLACE + Vector3(2.2, 0.0, 0.0)
	await wait_physics_frames(20)
	assert_true(monster.mark.filling)
	_beat_hero()
	await wait_seconds(2.2)
	assert_false(hero.is_beaten())
	assert_eq(monster.position, MONSTER_PLACE)
	assert_eq(monster.combatant.hit_points, 16)
	assert_false(monster.mark.visible)


func test_the_blow_hurts_only_the_hero() -> void:
	foe.prey = null
	hero.position = MONSTER_PLACE + Vector3(2.2, 0.0, 0.0)
	await wait_physics_frames(20)
	foe.position = MONSTER_PLACE + Vector3(0.0, 0.0, 2.0)
	monster_dice.load_faces([6])
	await wait_seconds(0.8)
	assert_eq(hero.combatant.hit_points, 9)
	assert_eq(foe.combatant.hit_points, 8)


func test_the_two_keep_apart() -> void:
	hero.position = Vector3(1.0, 0.0, 2.0)
	foe.position = hero.position + Vector3(5.0, 0.0, 0.0)
	monster.position = hero.position + Vector3(6.0, 0.0, 0.2)
	await wait_seconds(2.5)
	assert_gt(foe.position.distance_to(monster.position), 1.38)


func test_the_hero_cannot_walk_through_the_monster() -> void:
	monster.prey = null
	hero.position = MONSTER_PLACE + Vector3(-2.0, 0.0, 0.0)
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(30)
	assert_almost_eq(hero.position, MONSTER_PLACE - Vector3(1.4, 0.0, 0.0), Vector3.ONE * 0.02)


## Both in a line with the hero, the [param rear] one behind the other: it gets round and warns.
func _assert_gets_round(front: WalkingEnemy, rear: WalkingEnemy, aside: float) -> void:
	hero.position = Vector3(1.0, 0.0, 3.0)
	front.position = hero.position + Vector3(4.0, 0.0, 0.0)
	rear.position = hero.position + Vector3(6.0, 0.0, aside)
	foe_dice.load_faces([15, 15, 15, 15, 15, 15])
	monster_dice.load_faces([1, 1, 1, 1, 1, 1])
	var warned: bool = false
	for tick: int in 300:
		await wait_physics_frames(1)
		warned = rear.behaviour.state == EnemyBehaviour.State.WINDUP
		if warned:
			break
	assert_true(warned, "the one behind warns, %.2f aside" % aside)
	assert_gt(front.position.distance_to(rear.position), 1.38)


func test_the_monster_gets_round_the_humanoid_in_front_of_it() -> void:
	await _assert_gets_round(foe, monster, 0.0)


func test_the_humanoid_gets_round_the_monster_in_front_of_it() -> void:
	await _assert_gets_round(monster, foe, 0.0)


func test_one_a_little_to_either_side_behind_gets_round_too() -> void:
	await _assert_gets_round(foe, monster, -0.2)
