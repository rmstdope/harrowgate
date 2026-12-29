extends GutTest
## The plain room: a 12 metre square floor in four walls, seen by a camera that stands still.
## With the camera turned 45 degrees, S and D together push straight into the +X wall.

const Play := preload("res://tests/unit/support/play.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
## How far from the middle the hero's centre can get: the floor's half less its radius.
const REACH: float = 5.5
const SLACK: float = 0.02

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


func test_the_game_starts_in_the_location() -> void:
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_eq(main, LOCATION.resource_path)


func test_the_hero_starts_in_the_middle_facing_down_the_screen() -> void:
	assert_eq(hero.position, Vector3.ZERO)
	var ahead: Vector2 = room.camera.unproject_position(hero.facing)
	var middle: Vector2 = room.camera.unproject_position(Vector3.ZERO)
	assert_almost_eq(ahead.x, middle.x, 1.0)
	assert_gt(ahead.y, middle.y)
	assert_eq(hero.combatant.max_hit_points, 14)


func test_w_walks_up_the_screen_and_d_to_the_right() -> void:
	var expected: Dictionary[Key, Vector2] = {KEY_W: Vector2.UP, KEY_D: Vector2.RIGHT}
	for code: Key in expected:
		hero.position = Vector3.ZERO
		Play.key(code, true)
		await wait_physics_frames(15)
		Play.key(code, false)
		var from: Vector2 = room.camera.unproject_position(Vector3.ZERO)
		var to: Vector2 = room.camera.unproject_position(hero.position)
		var went: Vector2 = (to - from).normalized()
		assert_gt(went.dot(expected[code]), 0.999, OS.get_keycode_string(code))


func test_the_floor_is_twelve_metres_each_way() -> void:
	assert_eq(_size_of("Floor").x, 12.0)
	assert_eq(_size_of("Floor").z, 12.0)


func test_the_far_walls_are_high_and_the_near_walls_low() -> void:
	assert_eq(_size_of("WallMinusX").y, 1.5)
	assert_eq(_size_of("WallMinusZ").y, 1.5)
	assert_eq(_size_of("WallPlusX").y, 0.5)
	assert_eq(_size_of("WallPlusZ").y, 0.5)


func test_pushing_straight_into_a_wall_stops_the_hero() -> void:
	hero.position = Vector3(5.0, 0.0, 0.0)
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(30)
	assert_almost_eq(hero.position.x, REACH, SLACK)
	assert_almost_eq(hero.position.z, 0.0, SLACK)
	# Nothing but the millimetres a second of the physics safety margin.
	assert_lt(hero.velocity.length(), 0.1)


## Each key alone runs into two walls at 45 degrees: from against one, it slides along it.
func test_pushing_at_an_angle_slides_along_each_wall_more_slowly() -> void:
	var cases: Array[Array] = [
		# The key, where the hero starts, and the way it slides.
		[KEY_S, Vector3(REACH, 0.0, -3.0), Vector3.BACK],
		[KEY_W, Vector3(-REACH, 0.0, 3.0), Vector3.FORWARD],
		[KEY_A, Vector3(3.0, 0.0, REACH), Vector3.LEFT],
		[KEY_D, Vector3(-3.0, 0.0, -REACH), Vector3.RIGHT],
	]
	for case: Array in cases:
		var code: Key = case[0]
		var start: Vector3 = case[1]
		var along: Vector3 = case[2]
		var title: String = OS.get_keycode_string(code)
		hero.position = start
		Play.key(code, true)
		await wait_physics_frames(2)
		var from: Vector3 = hero.position
		await wait_physics_frames(30)
		var moved: Vector3 = hero.position - from
		assert_almost_eq(hero.velocity.length(), 6.0 * sqrt(0.5), 0.1, title)
		Play.key(code, false)
		assert_almost_eq(moved.dot(along), 6.0 * sqrt(0.5) / 2.0, 0.15, title)
		assert_almost_eq(moved.length(), moved.dot(along), SLACK, "%s stays on the wall" % title)


func test_the_front_keeps_the_way_pushed_while_sliding() -> void:
	hero.position = Vector3(REACH, 0.0, -3.0)
	Play.key(KEY_S, true)
	await wait_physics_frames(10)
	var front: Vector3 = -hero.global_basis.z
	assert_almost_eq(front, Vector3(1.0, 0.0, 1.0).normalized(), Vector3.ONE * 0.001)


func test_even_a_nearly_square_push_slides() -> void:
	hero.position = Vector3(5.5, 0.0, 0.0)
	# Ten degrees off straight into the +X wall.
	var on_screen: Vector2 = Vector2.from_angle(deg_to_rad(55.0))
	Play.stick(on_screen)
	await wait_physics_frames(30)
	assert_gt(hero.position.z, 0.3)


func test_the_hero_stops_in_a_corner() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(100)
	assert_almost_eq(hero.position, Vector3(REACH, 0.0, -REACH), Vector3.ONE * SLACK)
	var from: Vector3 = hero.position
	await wait_physics_frames(10)
	# The physics safety margin lets it shift by a millimetre or so.
	assert_almost_eq(hero.position, from, Vector3.ONE * 0.005)
	assert_almost_eq(
		-hero.global_basis.z, Vector3(1.0, 0.0, -1.0).normalized(), Vector3.ONE * 0.001
	)


func test_the_hero_never_leaves_the_floor() -> void:
	for step: int in 8:
		hero.position = Vector3.ZERO
		Play.stick(Vector2.from_angle(TAU * float(step) / 8.0 + 0.2))
		await wait_physics_frames(130)
		assert_lte(absf(hero.position.x), REACH + SLACK, "direction %d" % step)
		assert_lte(absf(hero.position.z), REACH + SLACK, "direction %d" % step)
		assert_eq(hero.position.y, 0.0, "direction %d" % step)


func test_the_camera_does_not_move() -> void:
	var before: Transform3D = room.camera.global_transform
	Play.key(KEY_W, true)
	await wait_physics_frames(20)
	assert_eq(room.camera.global_transform, before)
	assert_true(room.camera.current)


func test_the_whole_room_is_in_view_on_wide_screens() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(2560, 1080)]:
		var screen: SubViewport = SubViewport.new()
		screen.size = size
		screen.own_world_3d = true
		var seen: Location = LOCATION.instantiate()
		screen.add_child(seen)
		add_child_autofree(screen)
		var picture: Rect2 = Rect2(Vector2.ZERO, size)
		for x: float in [-6.5, 6.5]:
			for z: float in [-6.5, 6.5]:
				for height: float in [0.0, 1.5]:
					var corner: Vector3 = Vector3(x, height, z)
					var at: Vector2 = seen.camera.unproject_position(corner)
					assert_true(picture.has_point(at), "%s at %s: %s" % [corner, size, at])


func test_the_one_line_of_text_is_in_the_top_left_corner() -> void:
	var labels: Array[Node] = room.find_children("*", "Label", true, false)
	assert_eq(labels.size(), 1)
	assert_eq(room.find_children("*", "Label3D", true, false).size(), 0)
	var line: Label = labels[0]
	assert_eq(line.text, "Move: W A S D or left stick")
	assert_eq(line.position, Vector2(16.0, 12.0))
	assert_eq(line.get_theme_color("font_color"), Color.WHITE)
	assert_eq(line.get_theme_color("font_outline_color"), Color.BLACK)
	assert_gt(line.get_theme_constant("outline_size"), 0)


func _size_of(block: String) -> Vector3:
	var mesh: MeshInstance3D = room.get_node("%s/Mesh" % block)
	return (mesh.mesh as BoxMesh).size
