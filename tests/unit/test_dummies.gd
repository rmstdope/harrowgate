extends GutTest
## The room's three practice dummies: stand-ins to lock on to, solid to walk into.

const Play := preload("res://tests/unit/support/play.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")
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


func test_three_dummies_stand_where_they_were_agreed_facing_down_the_screen() -> void:
	var spots: Array[Vector3] = [
		Vector3(4.0, 0.0, -4.2), Vector3(-6.0, 0.0, -0.5), Vector3(-3.6, 0.0, -3.4)
	]
	assert_eq(hero.targets.size(), 3)
	var down: Vector3 = Vector3.BACK.rotated(Vector3.UP, room.camera.rotation.y)
	for index: int in 3:
		var dummy: PracticeDummy = hero.targets[index]
		assert_eq(dummy.position, spots[index])
		assert_almost_eq(-dummy.global_basis.z, down, Vector3.ONE * 0.001)
		var top: float = 0.0
		for mesh: MeshInstance3D in dummy.body.find_children("*", "MeshInstance3D", false, false):
			top = maxf(top, mesh.position.y + mesh.mesh.get_aabb().end.y)
		assert_almost_eq(top, Hero.HEIGHT, 0.001, "as tall as the hero")


func test_the_hero_cannot_walk_through_a_dummy() -> void:
	for dummy: Node3D in hero.targets:
		hero.position = dummy.position + Vector3(-1.5, 0.0, 0.0)
		# S and D together push straight towards +X.
		Play.key(KEY_S, true)
		Play.key(KEY_D, true)
		await wait_physics_frames(30)
		Play.let_go()
		var rest: Vector3 = dummy.position - Vector3(1.0, 0.0, 0.0)
		assert_almost_eq(hero.position, rest, Vector3.ONE * SLACK)


func test_the_hero_slides_round_a_dummy() -> void:
	var dummy: Node3D = hero.targets[0]
	# Pushing towards +X, a little to one side of its middle.
	hero.position = dummy.position + Vector3(-1.5, 0.0, 0.4)
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(60)
	assert_gt(hero.position.x, dummy.position.x + 1.0)
	assert_eq(hero.position.y, 0.0)


func test_the_gamepad_locks_on_to_a_dummy_and_marks_it() -> void:
	hero.position = Vector3(4.0, 0.0, -1.2)
	var up: Vector2 = Vector2(0.0, -1.0).rotated(room.camera.rotation.y)
	Play.right_stick(up)
	await wait_physics_frames(2)
	assert_eq(hero.locked, hero.targets[0])
	assert_true(hero.mark.visible)
	assert_almost_eq(hero.mark.global_position, hero.targets[0].position, Vector3.ONE * 0.001)


func test_each_dummy_is_a_humanoid_to_the_rules() -> void:
	for dummy: Enemy in hero.targets:
		assert_eq(dummy.combatant.max_hit_points, 8)
		assert_eq(dummy.combatant.armour, 1)


func test_when_the_last_is_beaten_all_three_stand_again_a_second_and_a_half_later() -> void:
	_beat(hero.targets[0])
	_beat(hero.targets[1])
	await wait_seconds(2.0)
	assert_true(hero.targets[0].is_beaten(), "one still stands")
	_beat(hero.targets[2])
	await wait_seconds(1.3)
	assert_eq(_beaten(), 3)
	await wait_seconds(0.4)
	assert_eq(_beaten(), 0)
	for dummy: Enemy in hero.targets:
		assert_true(dummy.visible)
		assert_false(dummy.health_bar.visible)


func test_they_wait_until_the_hero_is_a_metre_from_each_place() -> void:
	for dummy: Enemy in hero.targets:
		_beat(dummy)
	hero.position = hero.targets[1].position + Vector3(0.9, 0.0, 0.0)
	await wait_seconds(2.0)
	assert_eq(_beaten(), 3)
	hero.position = hero.targets[1].position + Vector3(1.05, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_eq(_beaten(), 0)


func test_the_hero_walks_through_a_fallen_dummy() -> void:
	var dummy: Enemy = hero.targets[0]
	_beat(dummy)
	hero.position = dummy.position + Vector3(-1.5, 0.0, 0.0)
	Play.key(KEY_S, true)
	Play.key(KEY_D, true)
	await wait_physics_frames(30)
	assert_gt(hero.position.x, dummy.position.x + 0.5)


func _beat(dummy: Enemy) -> void:
	dummy.struck(Hit.new(dummy.combatant, 100, true), hero.position)


func _beaten() -> int:
	return hero.targets.filter(func(dummy: Enemy) -> bool: return dummy.is_beaten()).size()
