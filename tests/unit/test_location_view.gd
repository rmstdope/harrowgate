extends GutTest
## What is seen of the room: the hero in the middle of the picture, wherever it walks.

const Play := preload("res://tests/unit/support/play.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")

var room: Location
var hero: Hero


func before_each() -> void:
	room = add_child_autofree(LOCATION.instantiate())
	hero = room.hero
	await wait_physics_frames(2)


func after_each() -> void:
	Play.let_go()
	# Lets physics drop this room's bodies before the next is built on top of them.
	await wait_physics_frames(2)


func test_the_hero_starts_in_the_middle_of_the_picture() -> void:
	assert_almost_eq(room.camera.aim(), Vector3.ZERO, Vector3.ONE * 0.001)
	assert_true(room.camera.current)


func test_the_view_follows_and_settles_with_the_hero_in_the_middle() -> void:
	var turn: Basis = room.camera.basis
	# Down the screen: up it, the listed barrel stops the hero.
	Play.key(KEY_S, true)
	await wait_physics_frames(30)
	# 0.69 m where the view moves after the hero in the same tick, 0.79 m where it moves before.
	assert_between(room.camera.aim().distance_to(hero.position), 0.6, 0.74)
	Play.key(KEY_S, false)
	await wait_physics_frames(90)
	assert_almost_eq(room.camera.aim(), hero.position, Vector3.ONE * 0.005)
	assert_eq(room.camera.basis, turn)


func test_the_view_does_not_stop_at_the_walls() -> void:
	hero.position = Vector3(17.5, 0.0, -17.5)
	await wait_physics_frames(90)
	assert_almost_eq(room.camera.aim(), hero.position, Vector3.ONE * 0.005)


func test_the_hero_is_in_the_middle_on_any_screen_shape() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(2560, 1080)]:
		var screen: SubViewport = SubViewport.new()
		screen.size = size
		screen.own_world_3d = true
		var seen: Location = LOCATION.instantiate()
		screen.add_child(seen)
		add_child_autofree(screen)
		var at: Vector2 = seen.camera.unproject_position(seen.hero.position)
		assert_almost_eq(at, Vector2(size) / 2.0, Vector2.ONE, str(size))
