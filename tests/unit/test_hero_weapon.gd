extends GutTest
## The weapon in the hero's hand and the trail of its sweep. The hero's front is -Z, its right
## hand +X.

var weapon: HeroWeapon
var swing: Swing


func before_each() -> void:
	weapon = add_child_autofree(HeroWeapon.new())
	swing = Swing.new()


func _run(seconds: float, held: bool = false) -> void:
	for step: int in roundi(seconds / 0.005):
		swing.advance(0.005, held)
	weapon.show_swing(swing)


## Degrees the weapon points to the right of the front.
func _angle() -> float:
	var way: Vector3 = -weapon.blade.basis.z
	return rad_to_deg(atan2(way.x, -way.z))


func _strike() -> void:
	swing.advance(0.005, true)
	while not swing.advance(0.005, false):
		pass
	weapon.show_swing(swing)


func test_ready_it_is_held_out_to_the_right() -> void:
	_run(0.01)
	assert_true(weapon.blade.visible)
	assert_almost_eq(_angle(), 40.0, 0.1)
	assert_false(weapon.trail.visible)


func test_winding_up_it_is_drawn_back_to_that_side() -> void:
	swing.advance(0.005, true)
	_run(0.11)
	assert_gt(_angle(), 65.0)


func test_it_sweeps_to_the_other_side_in_a_tenth_and_comes_back() -> void:
	_strike()
	assert_almost_eq(_angle(), 70.0, 0.1)
	_run(0.1)
	assert_almost_eq(_angle(), -60.0, 0.5)
	_run(0.19)
	assert_almost_eq(_angle(), 40.0, 0.5)


func test_the_trail_covers_the_whole_arc_out_to_the_reach_and_fades_away() -> void:
	_strike()
	_run(0.1)
	assert_true(weapon.trail.visible)
	var vertices: PackedVector3Array = weapon.trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far: float = 0.0
	var leftmost: float = 0.0
	var rightmost: float = 0.0
	for vertex: Vector3 in vertices:
		far = maxf(far, Vector2(vertex.x, vertex.z).length())
		var angle: float = rad_to_deg(atan2(vertex.x, -vertex.z))
		leftmost = minf(leftmost, angle)
		rightmost = maxf(rightmost, angle)
	assert_almost_eq(far, Reach.RANGE, 0.001)
	assert_almost_eq(leftmost, -Reach.HALF_ARC, 0.1)
	assert_almost_eq(rightmost, Reach.HALF_ARC, 0.1)
	var color: Color = (weapon.trail.material_override as StandardMaterial3D).albedo_color
	assert_almost_eq(color.a, 0.55, 0.01)
	_run(0.17)
	assert_false(weapon.trail.visible)


func test_after_a_fumble_it_hangs_low_and_still_with_no_trail() -> void:
	_strike()
	swing.fumble()
	weapon.show_swing(swing)
	var at: Transform3D = weapon.blade.transform
	assert_lt(at.origin.y, 0.5)
	assert_false(weapon.trail.visible)
	_run(0.5)
	assert_eq(weapon.blade.transform, at)


func test_the_trail_goes_on_fading_under_the_parry() -> void:
	_strike()
	_run(0.12)
	weapon.show_guard(swing.since_strike)
	assert_true(weapon.trail.visible)
	_run(0.17)
	weapon.show_guard(swing.since_strike)
	assert_false(weapon.trail.visible)
