extends GutTest
## The fight in the real room: the one enemy in its place, what happens when it is beaten and
## when the hero is, and the health in the corner.

const Play := preload("res://tests/unit/support/play.gd")
const LoadedDice := preload("res://tests/unit/support/loaded_dice.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
const PLACE: Vector3 = Vector3(9.0, 0.0, -4.0)
const NEAR: Vector3 = Vector3.ONE * 0.01

var room: Location
var hero: Hero
var foe: HumanoidEnemy
var foe_dice: LoadedDice


func before_each() -> void:
	room = add_child_autofree(LOCATION.instantiate())
	hero = room.hero
	foe = room.enemies[0]
	foe_dice = LoadedDice.new()
	foe.dice = foe_dice
	await wait_physics_frames(2)


func after_each() -> void:
	Play.let_go()
	# Lets physics drop this room's bodies before the next is built on top of them.
	await wait_physics_frames(2)


func _beat(damage: int = 100) -> void:
	foe.struck(Hit.new(foe.combatant, damage, true), hero.position)


func _beat_hero() -> void:
	hero.struck(Hit.new(hero.combatant, 100, true), foe.position)


func test_one_enemy_stands_in_its_place_facing_down_the_screen_and_waits() -> void:
	assert_eq(room.enemies.size(), 1)
	assert_eq(hero.targets, [foe] as Array[Enemy])
	await wait_seconds(0.5)
	assert_eq(foe.position, PLACE)
	var down: Vector3 = Vector3.BACK.rotated(Vector3.UP, room.camera.rotation.y)
	assert_almost_eq(foe.facing(), down, NEAR)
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
	hero.struck(Hit.new(hero.combatant, 5, true), PLACE)
	_beat()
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
	_beat()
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
	_beat()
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
