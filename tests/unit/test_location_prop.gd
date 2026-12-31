extends GutTest
## The listed barrel in the room [hg-5ls.3].

const Play := preload("res://tests/unit/support/play.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
const SLACK: float = 0.02

var room: Location
var hero: Hero


func before_each() -> void:
	room = add_child_autofree(LOCATION.instantiate())
	hero = room.hero
	# The enemies would come at the hero, and have tests of their own.
	for enemy: WalkingEnemy in room.enemies:
		enemy.prey = null
		enemy.collision_layer = 0
	await wait_physics_frames(2)


func after_each() -> void:
	Play.let_go()
	# Lets physics drop this room's bodies before the next is built on top of them.
	await wait_physics_frames(2)


func test_the_listed_barrel_stands_up_the_screen_from_the_hero() -> void:
	var prop: Prop = room.get_node("Prop")
	assert_eq(prop.id, &"placeholder_barrel")
	assert_eq(prop.position, Vector3(-2.5, 0.0, -2.5))
	assert_almost_eq(prop.size.y, 0.9, SLACK)
	var at: Vector2 = room.camera.unproject_position(prop.position)
	var middle: Vector2 = room.camera.unproject_position(Vector3.ZERO)
	assert_almost_eq(at.x, middle.x, 1.0)
	assert_lt(at.y, middle.y)
	assert_eq(room.find_children("*", "Prop", false, false).size(), 1)


func test_the_hero_stops_at_the_barrel_s_side() -> void:
	var prop: Prop = room.get_node("Prop")
	var face: float = prop.position.x - prop.footprint.x / 2.0
	hero.position = Vector3(face - 1.5, 0.0, prop.position.z)
	# S and D together push straight towards +X.
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(30)
	assert_almost_eq(
		hero.position, Vector3(face - Hero.RADIUS, 0.0, prop.position.z), Vector3.ONE * SLACK
	)


func test_enemies_walk_round_the_barrel() -> void:
	var prop: Prop = room.get_node("Prop")
	for enemy: WalkingEnemy in room.enemies:
		assert_eq(enemy.blocks.get(Vector2(prop.position.x, prop.position.z)), prop.footprint)
		for centre: Vector2 in Location.BLOCKS:
			assert_eq(enemy.blocks.get(centre), Location.BLOCKS[centre])


func test_the_barrel_stays_when_the_fight_starts_over() -> void:
	var prop: Prop = room.get_node("Prop")
	room._start_over()
	await wait_physics_frames(2)
	assert_eq(room.get_node("Prop"), prop)
	assert_eq(prop.position, Vector3(-2.5, 0.0, -2.5))


## Behind the barrel from the hero, an enemy goes round it and gets to him.
func test_an_enemy_behind_the_barrel_reaches_the_hero() -> void:
	var enemy: WalkingEnemy = room.enemies[0]
	enemy.position = Vector3(-4.0, 0.0, -4.0)
	enemy.prey = hero
	await wait_physics_frames(150)
	assert_lt(enemy.position.distance_to(hero.position), EnemyBehaviour.STOP_AT + 0.1)
