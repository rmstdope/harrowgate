extends GutTest
## The circle on the ground that warns of a monster's blow.

var mark: AttackMark


func before_each() -> void:
	mark = add_child_autofree(AttackMark.new())


func _shader(parameter: StringName) -> Variant:
	return mark.material.get_shader_parameter(parameter)


func test_it_covers_three_metres_from_the_middle_whatever_the_height() -> void:
	var middle: Vector3 = Vector3(2.0, 0.0, -1.0)
	assert_true(AttackMark.covers(middle, middle + Vector3(3.0, 0.5, 0.0)))
	assert_true(AttackMark.covers(middle, middle + Vector3(0.0, 0.0, -2.99)))
	assert_false(AttackMark.covers(middle, middle + Vector3(3.02, 0.0, 0.0)))
	assert_false(AttackMark.covers(middle, middle + Vector3(2.2, 0.0, 2.2)))


func test_it_shows_where_it_began_and_stays_there() -> void:
	assert_false(mark.visible)
	var parent: Node3D = add_child_autofree(Node3D.new())
	mark.reparent(parent)
	mark.begin(Vector3(4.0, 0.0, 5.0))
	parent.position = Vector3(10.0, 0.0, 0.0)
	assert_true(mark.visible)
	assert_true(mark.filling)
	assert_almost_eq(mark.global_position, Vector3(4.0, 0.0, 5.0), Vector3(0.001, 0.02, 0.001))


func test_the_fill_and_the_last_moment_reach_what_is_drawn() -> void:
	mark.begin(Vector3.ZERO)
	mark.fill(0.5, false)
	assert_eq(_shader(&"filling"), true)
	assert_eq(_shader(&"share"), 0.5)
	assert_eq(_shader(&"late"), false)
	mark.fill(0.9, true)
	assert_eq(_shader(&"late"), true)


func test_it_flashes_for_a_quarter_of_a_second_and_is_gone() -> void:
	mark.begin(Vector3.ZERO)
	mark.flash()
	assert_false(mark.filling)
	assert_true(mark.visible)
	assert_eq(_shader(&"flash"), 1.0)
	await wait_physics_frames(8)
	assert_between(_shader(&"flash") as float, 0.3, 0.6)
	await wait_physics_frames(10)
	assert_false(mark.visible)


func test_a_called_off_blow_goes_at_once_and_leaves_a_flash_alone() -> void:
	mark.begin(Vector3.ZERO)
	mark.cancel()
	assert_false(mark.visible)
	mark.begin(Vector3.ZERO)
	mark.flash()
	mark.cancel()
	assert_true(mark.visible)
	mark.clear()
	assert_false(mark.visible)


func test_it_lies_under_the_ring_on_the_floor_only() -> void:
	assert_lt(mark.material.render_priority, -10)
	mark.begin(Vector3.ZERO)
	assert_lt(mark.global_position.y, 0.02)
	mark.floor_half = 18.0
	assert_eq(_shader(&"floor_half"), 18.0)
