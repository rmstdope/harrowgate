extends GutTest
## The view looks down on one point from a fixed angle and distance, and slides softly after its
## target [D14].


## Walks along x at its speed, in the physics tick as the hero does.
class Walker:
	extends Node3D
	var speed: float = 0.0

	func _physics_process(delta: float) -> void:
		position.x += speed * delta


var target: Walker
var camera: FollowCamera


func before_each() -> void:
	target = add_child_autofree(Walker.new())
	target.position = Vector3(3.0, 0.0, -2.0)
	camera = add_child_autofree(FollowCamera.new())
	camera.follow(target)


func test_the_view_is_the_prototype_s() -> void:
	assert_almost_eq(camera.rotation_degrees, Vector3(-50.0, 45.0, 0.0), Vector3.ONE * 0.001)
	assert_eq(camera.fov, 20.0)
	assert_almost_eq(camera.position.distance_to(target.position), 48.0, 0.001)


func test_the_view_is_on_its_target_at_once() -> void:
	assert_almost_eq(camera.aim(), target.position, Vector3.ONE * 0.001)


func test_at_full_speed_the_target_runs_just_under_a_metre_ahead() -> void:
	target.speed = 6.0
	await wait_physics_frames(60)
	assert_between(camera.aim().distance_to(target.position), 0.6, 0.8)


func test_a_slower_target_stays_nearer_the_middle() -> void:
	target.speed = 3.0
	await wait_physics_frames(60)
	assert_between(camera.aim().distance_to(target.position), 0.3, 0.4)


func test_the_view_settles_on_a_stopped_target_in_about_a_third_of_a_second() -> void:
	await _walk(60)
	await wait_physics_frames(20)
	assert_lt(camera.aim().distance_to(target.position), 0.08)
	await wait_physics_frames(60)
	var still: Vector3 = camera.position
	await wait_physics_frames(10)
	assert_almost_eq(camera.position, still, Vector3.ONE * 0.0001)


func test_a_jump_of_the_target_is_glided_after() -> void:
	target.position += Vector3(4.0, 0.0, 0.0)
	await wait_physics_frames(2)
	assert_between(camera.aim().distance_to(target.position), 1.0, 3.9)


func test_the_view_only_slides() -> void:
	var turn: Basis = camera.basis
	var height: float = camera.position.y
	target.rotation.y = 2.0
	await _walk(20)
	assert_eq(camera.basis, turn)
	assert_almost_eq(camera.position.y, height, 0.0001)


## Moves the target six metres a second, and leaves it standing after [param ticks].
func _walk(ticks: int) -> void:
	target.speed = 6.0
	await wait_physics_frames(ticks)
	target.speed = 0.0
