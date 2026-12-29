extends GutTest
## Where the hero faces: at the floor under the mouse cursor, or along the right stick with a soft
## lock-on [D33]. It stands on nothing here, seen by the location's camera.

const Play := preload("res://tests/unit/support/play.gd")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const NEAR: Vector3 = Vector3.ONE * 0.01

var hero: Hero
var camera: FollowCamera


func before_each() -> void:
	camera = add_child_autofree(FollowCamera.new())
	camera.make_current()
	hero = Hero.new(HERO)
	hero.screen_yaw = camera.rotation.y
	add_child_autofree(hero)
	camera.follow(hero)


func after_each() -> void:
	Play.let_go()
	await wait_physics_frames(1)


func test_nothing_touched_the_hero_faces_down_the_screen_with_no_mark() -> void:
	_target(_screen(Vector2.DOWN) * 3.0)
	await wait_physics_frames(3)
	assert_almost_eq(_front(), _screen(Vector2.DOWN), NEAR)
	assert_false(hero.mark.visible)
	assert_false(hero.hides_cursor())


func test_the_hero_faces_the_floor_under_the_cursor() -> void:
	for spot: Vector3 in [Vector3(3.0, 0.0, 0.5), Vector3(-1.0, 0.0, -4.0)]:
		_point_at(spot)
		await wait_physics_frames(2)
		assert_almost_eq(_front(), spot.normalized(), NEAR, str(spot))


func test_the_hero_walks_one_way_at_full_speed_and_faces_the_cursor() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	Play.key(KEY_A, true)
	await wait_physics_frames(20)
	assert_almost_eq(hero.velocity, _screen(Vector2.LEFT) * 6.0, NEAR)
	# The view moves after the hero in each tick, so the aim is a tick behind it.
	assert_almost_eq(_front(), _to(_under_cursor()), Vector3.ONE * 0.03)


func test_the_cursor_on_the_hero_keeps_the_facing() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	_point_at(Vector3.ZERO)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), Vector3.RIGHT, NEAR)


func test_a_cursor_outside_the_picture_leaves_the_last_place() -> void:
	_point_at(Vector3(4.0, 0.0, 0.0))
	await wait_physics_frames(2)
	Play.mouse(Vector2(-50.0, -50.0))
	await wait_physics_frames(2)
	assert_almost_eq(_front(), Vector3.RIGHT, NEAR)


func test_the_mouse_never_locks_on() -> void:
	var target: Node3D = _target(Vector3(3.0, 0.0, 0.0))
	_point_at(target.position)
	await wait_physics_frames(3)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)


func test_the_hero_faces_along_the_right_stick() -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2(-0.35, 0.0)]:
		Play.right_stick(way)
		await wait_physics_frames(2)
		assert_almost_eq(_front(), _screen(way.normalized()), NEAR, str(way))


func test_a_pushed_stick_locks_on_within_twenty_five_degrees() -> void:
	var target: Node3D = _target(_screen(Vector2.RIGHT.rotated(deg_to_rad(20.0))) * 4.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_eq(hero.locked, target)
	assert_almost_eq(_front(), _to(target.position), NEAR)
	assert_true(hero.mark.visible)
	assert_almost_eq(hero.mark.global_position, target.position, NEAR)


func test_a_stick_pushed_where_there_is_no_target_drops_the_lock_at_once() -> void:
	_target(_screen(Vector2.RIGHT) * 2.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Play.right_stick(Vector2.LEFT)
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	assert_almost_eq(_front(), _screen(Vector2.LEFT), NEAR)


func test_with_the_stick_at_rest_the_hero_locks_on_to_what_is_in_front() -> void:
	var ahead: Node3D = _target(_screen(Vector2.DOWN.rotated(deg_to_rad(60.0))) * 4.0)
	_target(_screen(Vector2.UP) * 2.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	assert_eq(hero.locked, ahead)
	assert_almost_eq(_front(), _to(ahead.position), NEAR)


func test_in_front_is_of_the_way_walked() -> void:
	var right: Node3D = _target(_screen(Vector2.RIGHT) * 4.5)
	Play.stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_eq(hero.locked, right)


func test_a_locked_target_stays_while_the_hero_walks_away_until_five_metres() -> void:
	var target: Node3D = _target(_screen(Vector2.DOWN) * 3.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	Play.stick(Vector2.UP)
	await wait_physics_frames(15)
	assert_eq(hero.locked, target, "still within range")
	assert_almost_eq(_front(), _screen(Vector2.DOWN), NEAR)
	await wait_physics_frames(15)
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	assert_almost_eq(_front(), _screen(Vector2.UP), NEAR)


func test_the_hero_keeps_its_facing_when_the_target_goes_while_standing() -> void:
	var target: Node3D = _target(_screen(Vector2.RIGHT) * 3.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Play.right_stick(Vector2.ZERO)
	target.position *= 3.0
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)


func test_changing_to_the_mouse_and_back() -> void:
	var target: Node3D = _target(_screen(Vector2.DOWN) * 3.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	assert_true(hero.hides_cursor())
	var up: Vector3 = _screen(Vector2.UP)
	_point_at(up * 4.0)
	await wait_physics_frames(2)
	assert_false(hero.hides_cursor())
	assert_null(hero.locked)
	assert_false(hero.mark.visible)
	assert_almost_eq(_front(), up, NEAR)
	Play.right_stick(Vector2(0.1, 0.0))
	await wait_physics_frames(2)
	assert_false(hero.hides_cursor(), "a stick at rest")
	Play.pad_button(false)
	Play.pad_button(true)
	await wait_physics_frames(2)
	assert_true(hero.hides_cursor())
	assert_null(hero.locked, "behind the hero now")
	Play.right_stick(Vector2.DOWN)
	await wait_physics_frames(2)
	assert_eq(hero.locked, target)


func test_unplugging_a_gamepad_centres_the_right_stick() -> void:
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Input.joy_connection_changed.emit(0, false)
	await wait_physics_frames(2)
	assert_eq(AimInput.stick(), Vector2.ZERO)
	Play.stick(Vector2.LEFT)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), _screen(Vector2.LEFT), NEAR)


func test_without_the_window_the_hero_keeps_its_facing() -> void:
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_target(_screen(Vector2.DOWN) * 3.0)
	Play.right_stick(Vector2.ZERO)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_the_hero_keeps_its_target_until_another_is_a_metre_nearer() -> void:
	var first: Node3D = _target(_screen(Vector2.DOWN) * 4.0)
	Play.pad_button(true)
	await wait_physics_frames(2)
	var other: Node3D = _target(_screen(Vector2.DOWN.rotated(deg_to_rad(20.0))) * 3.5)
	await wait_physics_frames(2)
	assert_eq(hero.locked, first, "half a metre nearer")
	other.position = other.position.normalized() * 2.5
	await wait_physics_frames(2)
	assert_eq(hero.locked, other, "a metre and a half nearer")


func test_a_pushed_stick_does_not_reach_past_twenty_five_degrees() -> void:
	_target(_screen(Vector2.RIGHT.rotated(deg_to_rad(40.0))) * 3.0)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	assert_null(hero.locked)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)


func test_pushing_the_stick_at_another_target_moves_the_lock() -> void:
	_target(_screen(Vector2.RIGHT) * 2.0)
	var far: Node3D = _target(_screen(Vector2.DOWN) * 4.5)
	Play.right_stick(Vector2.RIGHT)
	await wait_physics_frames(2)
	Play.right_stick(Vector2.DOWN)
	await wait_physics_frames(2)
	assert_eq(hero.locked, far)


func test_without_the_window_a_held_stick_walks_no_further() -> void:
	Play.stick(Vector2.RIGHT)
	await wait_physics_frames(3)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Play.stick(Vector2.DOWN)
	await wait_physics_frames(2)
	assert_eq(hero.velocity, Vector3.ZERO)
	assert_almost_eq(_front(), _screen(Vector2.RIGHT), NEAR)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


func test_the_mark_is_a_thin_yellow_ring_flat_on_the_floor_with_a_dark_edge() -> void:
	var rings: Array[Node] = hero.mark.get_children()
	assert_eq(rings.size(), 2)
	var edge: TorusMesh = (rings[0] as MeshInstance3D).mesh
	var yellow: TorusMesh = (rings[1] as MeshInstance3D).mesh
	assert_almost_eq((yellow.inner_radius + yellow.outer_radius) / 2.0, 0.9, 0.001)
	assert_lt(yellow.outer_radius - yellow.inner_radius, 0.15)
	assert_lt(edge.inner_radius, yellow.inner_radius)
	assert_gt(edge.outer_radius, yellow.outer_radius)
	var color: Color = (yellow.material as StandardMaterial3D).albedo_color
	assert_gt(color.r, 0.9)
	assert_lt(color.b, 0.4)
	assert_lt((edge.material as StandardMaterial3D).albedo_color.get_luminance(), 0.1)
	assert_lt((rings[1] as MeshInstance3D).scale.y, 0.2, "flat")


func _target(at: Vector3) -> Node3D:
	var target: Node3D = add_child_autofree(Node3D.new())
	target.position = at
	hero.targets.append(target)
	return target


## A way on the screen, as a way on the floor.
func _screen(way: Vector2) -> Vector3:
	return Vector3(way.x, 0.0, way.y).rotated(Vector3.UP, camera.rotation.y)


func _point_at(spot: Vector3) -> void:
	Play.mouse(camera.unproject_position(spot))


## The floor point under the cursor, wherever the view has moved to.
func _under_cursor() -> Vector3:
	var at: Vector2 = get_viewport().get_mouse_position()
	var floor_plane: Plane = Plane(Vector3.UP, 0.0)
	return floor_plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))


func _to(spot: Vector3) -> Vector3:
	return (spot - hero.position).normalized()


## The way the white block points.
func _front() -> Vector3:
	return -hero.global_basis.z
