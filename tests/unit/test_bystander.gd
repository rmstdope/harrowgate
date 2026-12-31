extends GutTest
## The person who walks a small round and takes no part in the fight [hg-6rp.3].

const GREY := Color("#8c8c8c")
const PINK := Color("#ff2ad4")
const PERSON: StringName = &"placeholder_person"
## A choice of a trial humanoid, and of a mesh that cannot move.
const CHOSEN := "res://tests/unit/support/person_choice"
const UNRIGGED := "res://tests/unit/support/unrigged_choice"
const NOTHING := "res://tests/unit/support/no_choice"
const STEP: float = 1.0 / 60.0
## Down the screen for a camera turned as the game's is.
const SCREEN_YAW: float = PI / 4.0

var walker: Bystander


func test_with_nobody_chosen_a_grey_shape_of_the_hero_s_size_stands_there() -> void:
	_make(NOTHING)

	_assert_stand_in(GREY, 1.8)


func test_a_chosen_person_stands_there_alone() -> void:
	_make(CHOSEN)

	assert_not_null(walker.figure)
	assert_null(walker.get_node_or_null("Body"), "never both")
	assert_almost_eq(StudioModel.bounds(walker.figure).size.y, 1.8, 0.001)


func test_a_person_that_cannot_move_is_the_pink_shape() -> void:
	_make(UNRIGGED)

	_assert_stand_in(PINK, 1.8)


func test_a_person_not_on_the_list_is_the_pink_shape_as_tall_as_the_hero() -> void:
	_make(NOTHING, &"nobody_listed")

	_assert_stand_in(PINK, 1.8)


func test_it_is_as_solid_as_the_hero() -> void:
	_make(CHOSEN)

	var shape: CapsuleShape3D = walker.find_children("*", "CollisionShape3D", false, false)[0].shape
	assert_eq(shape.radius, Hero.RADIUS)
	assert_almost_eq(shape.height, 1.8, 0.001)


func test_it_stands_three_seconds_facing_down_the_screen() -> void:
	_make(CHOSEN)

	_run(2.9)

	assert_eq(walker.position, _at(0))
	assert_almost_eq(walker.rotation.y, SCREEN_YAW + PI, 0.001)
	assert_eq(walker.figure.player.current_animation, &"Idle")


func test_then_it_walks_to_each_corner_in_turn_facing_the_way_it_goes() -> void:
	_make(CHOSEN)
	_run(3.0)

	_run(1.0)

	assert_almost_eq(walker.position.distance_to(_at(0)), Bystander.SPEED, 0.05)
	assert_almost_eq(-walker.global_basis.z, (_at(1) - _at(0)).normalized(), Vector3.ONE * 0.001)
	assert_eq(walker.figure.player.current_animation, &"Walk")

	var nearest: Array[float] = [INF, INF, INF, INF]
	for step: int in 720:
		walker._physics_process(STEP)
		for corner: int in 4:
			nearest[corner] = minf(nearest[corner], walker.position.distance_to(_at(corner)))

	for corner: int in 4:
		assert_lt(nearest[corner], 0.03, "corner %d" % corner)


func test_once_round_it_stands_again_in_the_same_place() -> void:
	_make(CHOSEN)
	# Three seconds, thirteen metres at 1.5 m/s, and a second of the next pause.
	_run(3.0 + _round_length() / Bystander.SPEED + 1.0)

	assert_eq(walker.position, _at(0))
	assert_almost_eq(walker.rotation.y, SCREEN_YAW + PI, 0.001)
	assert_eq(walker.figure.player.current_animation, &"Idle")


func test_it_stops_and_stands_short_of_someone_in_its_way_and_walks_on_after() -> void:
	_make(CHOSEN)
	var other: CharacterBody3D = _someone((_at(0) + _at(1)) / 2.0)
	_run(6.0)

	var gap: float = walker.position.distance_to(other.position)
	assert_gt(gap, Hero.RADIUS * 2.0 - 0.01, "not into each other")
	assert_lt(gap, Hero.RADIUS * 2.0 + 0.1)
	assert_eq(walker.figure.player.current_animation, &"Idle")
	var stood: Vector3 = walker.position
	_run(3.0)
	assert_eq(walker.position, stood, "stands as long as they do")

	other.position = Vector3(20.0, 0.0, 20.0)
	await wait_physics_frames(2)
	_run(1.0)
	assert_gt(walker.position.distance_to(stood), 1.0)
	assert_eq(walker.figure.player.current_animation, &"Walk")


func _make(studio_folder: String, id: StringName = PERSON) -> void:
	walker = Bystander.new(id, studio_folder)
	walker.screen_yaw = SCREEN_YAW
	add_child_autofree(walker)
	# The tests step it themselves.
	walker.set_physics_process(false)


func _someone(at: Vector3) -> CharacterBody3D:
	var other: CharacterBody3D = CharacterBody3D.new()
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = Hero.RADIUS
	shape.height = Hero.HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = Hero.HEIGHT / 2.0
	other.add_child(collision)
	other.position = at
	add_child_autofree(other)
	return other


func _run(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		walker._physics_process(STEP)


func _at(corner: int) -> Vector3:
	return Vector3(Bystander.ROUND[corner].x, 0.0, Bystander.ROUND[corner].y)


func _round_length() -> float:
	var length: float = 0.0
	for corner: int in 4:
		length += _at(corner).distance_to(_at((corner + 1) % 4))
	return length


func _assert_stand_in(color: Color, height: float) -> void:
	assert_null(walker.figure, "no person")
	var body: MeshInstance3D = walker.get_node("Body")
	var capsule: CapsuleMesh = body.mesh
	assert_almost_eq(capsule.height, height, 0.001)
	assert_eq(capsule.radius, Hero.RADIUS)
	assert_eq((capsule.material as StandardMaterial3D).albedo_color, color)
	assert_almost_eq(body.position.y, height / 2.0, 0.001)
