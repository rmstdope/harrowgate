extends GutTest
## The plain room: a 36 metre square floor in four walls, with low blocks on it. With the
## camera turned 45 degrees, S and D together push straight into the +X wall.

const Play := preload("res://tests/unit/support/play.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
## How far from the middle the hero's centre can get: the floor's half less its radius.
const REACH: float = 17.5
const SLACK: float = 0.02
## Centre to size, both as x and z, as agreed.
const BLOCKS: Dictionary[Vector2, Vector2] = {
	Vector2(-4.0, -7.0): Vector2(1.6, 1.6),
	Vector2(7.0, -6.0): Vector2(3.2, 1.2),
	Vector2(-9.0, 3.0): Vector2(1.0, 1.0),
	Vector2(8.0, 8.0): Vector2(1.2, 4.0),
	Vector2(1.0, -13.0): Vector2(4.0, 1.2),
	Vector2(13.0, 1.0): Vector2(2.6, 2.6),
	Vector2(-13.0, -9.0): Vector2(1.0, 1.0),
	Vector2(3.0, 12.0): Vector2(2.4, 1.2),
}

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


func test_the_floor_is_thirty_six_metres_each_way() -> void:
	assert_eq(_size_of("Floor").x, 36.0)
	assert_eq(_size_of("Floor").z, 36.0)


func test_eight_low_blocks_stand_where_they_were_drawn() -> void:
	assert_eq(room.find_children("Block*", "StaticBody3D", false, false).size(), 8)
	var number: int = 0
	var colors: Array[Color] = []
	for centre: Vector2 in BLOCKS:
		number += 1
		var title: String = "Block%d" % number
		var body: StaticBody3D = room.get_node(title)
		var size: Vector2 = BLOCKS[centre]
		assert_eq(body.position, Vector3(centre.x, 0.25, centre.y), title)
		assert_eq(_size_of(title), Vector3(size.x, 0.5, size.y), title)
		var mesh: MeshInstance3D = body.get_node("Mesh")
		colors.append((mesh.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color)
	assert_eq(colors.count(colors[0]), 8)
	assert_gt(colors[0].r, colors[0].b, "grey-brown")


func test_the_middle_of_the_room_is_clear() -> void:
	for centre: Vector2 in BLOCKS:
		var half: Vector2 = BLOCKS[centre] / 2.0
		var nearest: Vector2 = Vector2.ZERO.clamp(centre - half, centre + half)
		assert_gt(nearest.length(), 5.0, str(centre))


## The long block at 8, 8 ends at x 8.6 and z 10.
func test_the_hero_rounds_the_corner_of_a_block_and_walks_on() -> void:
	hero.position = Vector3(6.9, 0.0, 9.0)
	Play.key(KEY_S, true)
	await wait_physics_frames(60)
	assert_gt(hero.position.z, 10.5, "past the end")
	assert_gt(hero.position.x, 7.3, "walking freely again")
	assert_eq(hero.position.y, 0.0)


func test_pushing_at_a_corner_of_each_block_never_gets_inside_or_onto_it() -> void:
	for centre: Vector2 in BLOCKS:
		var half: Vector2 = BLOCKS[centre] / 2.0
		for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner: Vector2 = centre + half * side
			var from: Vector2 = corner + side.normalized()
			hero.position = Vector3(from.x, 0.0, from.y)
			# Towards the corner, turned into what the screen calls that way.
			Play.stick((-side.normalized()).rotated(room.camera.rotation.y))
			for tick: int in 20:
				await wait_physics_frames(1)
				var at: Vector2 = Vector2(hero.position.x, hero.position.z)
				var nearest: Vector2 = at.clamp(centre - half, centre + half)
				assert_gt(at.distance_to(nearest), Hero.RADIUS - SLACK, str(corner))
			assert_eq(hero.position.y, 0.0, str(corner))


func test_pushing_straight_into_a_block_stops_the_hero_on_the_floor() -> void:
	for centre: Vector2 in BLOCKS:
		var face: float = centre.x - BLOCKS[centre].x / 2.0
		hero.position = Vector3(face - 1.5, 0.0, centre.y)
		# S and D together push straight towards +X.
		Play.key(KEY_S, true)
		Play.key(KEY_D, true)
		await wait_physics_frames(30)
		Play.let_go()
		var rest: Vector3 = Vector3(face - Hero.RADIUS, 0.0, centre.y)
		assert_almost_eq(hero.position, rest, Vector3.ONE * SLACK, str(centre))
		assert_eq(hero.position.y, 0.0, str(centre))


func test_the_hero_slides_along_a_block() -> void:
	# Against the -X face of the long block at 8, 8.
	hero.position = Vector3(6.9, 0.0, 6.5)
	Play.key(KEY_S, true)
	await wait_physics_frames(30)
	assert_almost_eq(hero.position.x, 6.9, SLACK)
	assert_gt(hero.position.z, 8.0)
	assert_eq(hero.position.y, 0.0)


func test_the_far_walls_are_high_and_the_near_walls_low() -> void:
	assert_eq(_size_of("WallMinusX").y, 1.5)
	assert_eq(_size_of("WallMinusZ").y, 1.5)
	assert_eq(_size_of("WallPlusX").y, 0.5)
	assert_eq(_size_of("WallPlusZ").y, 0.5)


func test_pushing_straight_into_a_wall_stops_the_hero() -> void:
	hero.position = Vector3(17.0, 0.0, 0.0)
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
	Play.stick(Vector2.DOWN)
	await wait_physics_frames(10)
	var front: Vector3 = -hero.global_basis.z
	assert_almost_eq(front, Vector3(1.0, 0.0, 1.0).normalized(), Vector3.ONE * 0.001)


func test_even_a_nearly_square_push_slides() -> void:
	hero.position = Vector3(REACH, 0.0, 0.0)
	# Ten degrees off straight into the +X wall.
	var on_screen: Vector2 = Vector2.from_angle(deg_to_rad(55.0))
	Play.stick(on_screen)
	await wait_physics_frames(30)
	assert_gt(hero.position.z, 0.3)


func test_the_hero_stops_in_a_corner() -> void:
	hero.position = Vector3(15.0, 0.0, -15.0)
	Play.key(KEY_D, true)
	await wait_physics_frames(100)
	assert_almost_eq(hero.position, Vector3(REACH, 0.0, -REACH), Vector3.ONE * SLACK)
	var from: Vector3 = hero.position
	await wait_physics_frames(10)
	# The physics safety margin lets it shift by a millimetre or so.
	assert_almost_eq(hero.position, from, Vector3.ONE * 0.005)
	Play.let_go()
	Play.stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_almost_eq(
		-hero.global_basis.z, Vector3(1.0, 0.0, -1.0).normalized(), Vector3.ONE * 0.001
	)


func test_the_hero_never_leaves_the_floor() -> void:
	for step: int in 8:
		var angle: float = TAU * float(step) / 8.0 + 0.2
		var on_screen: Vector2 = Vector2.from_angle(angle)
		var way: Vector3 = Vector3(on_screen.x, 0.0, on_screen.y).rotated(
			Vector3.UP, room.camera.rotation.y
		)
		# Two metres short of the wall or corner that way.
		hero.position = way.sign() * 15.5
		Play.stick(on_screen)
		await wait_physics_frames(60)
		assert_lte(absf(hero.position.x), REACH + SLACK, "direction %d" % step)
		assert_lte(absf(hero.position.z), REACH + SLACK, "direction %d" % step)
		assert_eq(hero.position.y, 0.0, "direction %d" % step)


func test_the_five_lines_of_text_are_in_the_top_left_corner() -> void:
	var labels: Array[Node] = room.find_children("*", "Label", true, false).filter(
		func(label: Node) -> bool:
			return not (label.get_parent() is HeroHealth or label.get_parent() is HeroWear)
	)
	assert_eq(labels.size(), 1)
	assert_eq(room.find_children("*", "Label3D", true, false).size(), 0)
	var line: Label = labels[0]
	assert_eq(
		line.text,
		(
			"Move: W A S D or left stick\n"
			+ "Aim: mouse or right stick (let go of the stick to lock on)\n"
			+ "Attack: left mouse button, X or right trigger (hold to keep attacking)\n"
			+ "Parry: right mouse button or left shoulder button"
			+ " (hold; stops hits from the front, but not a marked blow)\n"
			+ "Dodge: space bar or A (just before the blow lands)"
		)
	)
	assert_eq(line.position, Vector2(16.0, 12.0))
	assert_eq(line.get_theme_color("font_color"), Color.WHITE)
	assert_eq(line.get_theme_color("font_outline_color"), Color.BLACK)
	assert_gt(line.get_theme_constant("outline_size"), 0)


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
		for centre: Vector2 in BLOCKS:
			assert_eq(enemy.blocks.get(centre), BLOCKS[centre])


func test_the_barrel_stays_when_the_fight_starts_over() -> void:
	var prop: Prop = room.get_node("Prop")
	room._start_over()
	await wait_physics_frames(2)
	assert_eq(room.get_node("Prop"), prop)
	assert_eq(prop.position, Vector3(-2.5, 0.0, -2.5))


func _size_of(block: String) -> Vector3:
	var mesh: MeshInstance3D = room.get_node("%s/Mesh" % block)
	return (mesh.mesh as BoxMesh).size
