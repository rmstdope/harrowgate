extends GutTest
## The person in the room who takes no part in the fight [hg-6rp.3].

const Play := preload("res://tests/unit/support/play.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
const SLACK: float = 0.03

var room: Location
var hero: Hero
var person: Bystander


func before_each() -> void:
	room = add_child_autofree(LOCATION.instantiate())
	hero = room.hero
	person = room.get_node("Bystander")
	# The enemies would come at the hero, and have tests of their own.
	for enemy: WalkingEnemy in room.enemies:
		enemy.prey = null
		enemy.collision_layer = 0
	await wait_physics_frames(2)


func after_each() -> void:
	Play.let_go()
	# Lets physics drop this room's bodies before the next is built on top of them.
	await wait_physics_frames(2)


func test_one_person_stands_left_of_the_barrel_in_the_picture_from_the_start() -> void:
	assert_eq(person.id, &"placeholder_person")
	assert_eq(person.position, Vector3(-4.9, 0.0, 2.1))
	var at: Vector2 = room.camera.unproject_position(person.position)
	var barrel: Vector2 = room.camera.unproject_position(room.get_node("Prop").position)
	assert_lt(at.x, barrel.x)
	assert_true(room.get_viewport().get_visible_rect().has_point(at))
	assert_eq(room.find_children("*", "Bystander", false, false).size(), 1)


func test_nobody_can_aim_at_them() -> void:
	assert_eq(hero.targets.size(), room.enemies.size())
	assert_false((person as Node) is Enemy)


func test_the_hero_cannot_walk_through_them() -> void:
	person.set_physics_process(false)
	hero.position = person.position + Vector3(-1.5, 0.0, 0.0)
	# S and D together push straight towards +X.
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(30)

	assert_almost_eq(hero.position.x, person.position.x - Hero.RADIUS * 2.0, SLACK)


func test_enemies_walk_round_where_they_are_now() -> void:
	var size: Vector2 = Vector2.ONE * Hero.RADIUS * 2.0
	var at: Vector2 = Vector2(person.position.x, person.position.z)
	assert_eq(room.enemies[0].blocks.get(at), size)

	person.position = Vector3(-3.0, 0.0, 1.0)
	await wait_physics_frames(2)

	for enemy: WalkingEnemy in room.enemies:
		assert_false(enemy.blocks.has(at), "gone from the old place")
		assert_eq(enemy.blocks.get(Vector2(person.position.x, person.position.z)), size)


func test_an_enemy_behind_them_reaches_the_hero() -> void:
	person.set_physics_process(false)
	var enemy: WalkingEnemy = room.enemies[0]
	enemy.position = person.position * 1.35
	enemy.collision_layer = 1
	enemy.prey = hero
	await wait_physics_frames(200)

	assert_lt(enemy.position.distance_to(hero.position), EnemyBehaviour.STOP_AT + 0.1)


## The wide monster, met by them between the barrel and their second corner, must not jam.
func test_the_monster_and_they_do_not_block_each_other_for_good() -> void:
	var monster: WalkingEnemy = room.enemies[1]
	hero.position = Vector3(-6.94, 0.0, -2.04)
	monster.position = Vector3(-2.27, 0.0, 2.63)
	monster.collision_layer = 1
	monster.prey = hero
	person._resting = 0.0
	await wait_physics_frames(600)

	assert_lt(monster.position.distance_to(hero.position), Monster.STOP_AT + 0.1)


func test_the_fight_starting_over_leaves_them_as_they_were() -> void:
	person.position = Vector3(-3.0, 0.0, 0.1)
	person.set_physics_process(false)
	room._start_over()

	assert_eq(room.get_node("Bystander"), person)
	assert_eq(person.position, Vector3(-3.0, 0.0, 0.1))
