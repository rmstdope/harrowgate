extends GutTest
## The hero is built from its definition and walks the way it is asked. Here it stands on nothing,
## with no walls: those are the location's.

const Play := preload("res://tests/unit/support/play.gd")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
## The way a camera turned 45 degrees sees the screen's right and down.
const YAW: float = PI / 4.0
const SCREEN_RIGHT: Vector3 = Vector3(0.7071068, 0.0, -0.7071068)
const SCREEN_DOWN: Vector3 = Vector3(0.7071068, 0.0, 0.7071068)
const NEAR: Vector3 = Vector3.ONE * 0.001

var hero: Hero


func before_each() -> void:
	hero = Hero.new(HERO)
	hero.screen_yaw = YAW
	add_child_autofree(hero)


func after_each() -> void:
	Play.let_go()
	await wait_physics_frames(1)


func test_the_hero_is_built_from_its_definition() -> void:
	var changed: CombatantDefinition = HERO.duplicate()
	changed.max_hit_points = 31
	var other: Hero = autofree(Hero.new(changed))
	assert_eq(other.combatant.max_hit_points, 31)


func test_the_hero_starts_facing_down_the_screen() -> void:
	assert_almost_eq(hero.facing, SCREEN_DOWN, NEAR)
	assert_almost_eq(_front(), SCREEN_DOWN, NEAR)


func test_the_hero_walks_at_full_speed_at_once() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	assert_almost_eq(hero.velocity, SCREEN_RIGHT * 6.0, NEAR)


func test_the_hero_covers_six_metres_a_second() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	var from: Vector3 = hero.position
	await wait_physics_frames(30)
	var moved: Vector3 = hero.position - from
	assert_almost_eq(moved.length(), 3.0, 0.15)
	assert_eq(moved.y, 0.0)


func test_the_hero_stands_still_the_moment_the_key_is_let_go() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(5)
	Play.key(KEY_D, false)
	await wait_physics_frames(2)
	var from: Vector3 = hero.position
	await wait_physics_frames(5)
	assert_eq(hero.position, from)


func test_the_hero_turns_at_once_and_keeps_facing_after_stopping() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	assert_almost_eq(_front(), SCREEN_RIGHT, NEAR)
	Play.key(KEY_D, false)
	await wait_physics_frames(3)
	assert_almost_eq(_front(), SCREEN_RIGHT, NEAR)


func test_opposite_keys_stand_the_hero_still_facing_as_before() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	Play.key(KEY_A, true)
	await wait_physics_frames(2)
	assert_eq(hero.velocity, Vector3.ZERO)
	assert_almost_eq(_front(), SCREEN_RIGHT, NEAR)


func test_losing_the_window_stops_the_hero_until_a_new_press() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_physics_frames(2)
	assert_eq(hero.velocity, Vector3.ZERO)
	# A key still down when the window comes back only repeats itself.
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	Play.key(KEY_D, true, true)
	await wait_physics_frames(2)
	assert_eq(hero.velocity, Vector3.ZERO, "a repeat")
	Play.key(KEY_D, false)
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	assert_almost_eq(hero.velocity, SCREEN_RIGHT * 6.0, NEAR, "a new press")


func test_unplugging_a_gamepad_stops_the_hero_and_another_can_be_used() -> void:
	Play.stick(Vector2(1.0, 0.0))
	await wait_physics_frames(3)
	assert_gt(hero.velocity.length(), 5.0)
	Input.joy_connection_changed.emit(0, false)
	await wait_physics_frames(2)
	assert_eq(hero.velocity, Vector3.ZERO)
	Play.stick(Vector2(-1.0, 0.0), 1)
	await wait_physics_frames(2)
	assert_almost_eq(hero.velocity, -SCREEN_RIGHT * 6.0, NEAR)
	Play.stick(Vector2.ZERO, 1)


## The way the white block points.
func _front() -> Vector3:
	return -hero.global_basis.z
