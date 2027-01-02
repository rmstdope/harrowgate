extends "res://tests/unit/support/defence_test.gd"
## The timed dodge, as played: a hop, rolled against from any side while it lasts, and a moment
## after it in which nothing can be done.


func _press() -> void:
	Play.space(true)
	await wait_physics_frames(1)
	Play.space(false)


func _until_down() -> void:
	await wait_seconds(0.8)


func test_it_hops_two_metres_backwards_when_standing_and_a_does_the_same() -> void:
	var facing: Vector3 = hero.facing
	await _press()
	await _until_down()
	assert_almost_eq(hero.position, -facing * 2.0, NEAR)
	var at: Vector3 = hero.position
	Play.pad_a(true)
	await wait_physics_frames(1)
	Play.pad_a(false)
	await _until_down()
	assert_almost_eq(hero.position.distance_to(at), 2.0, 0.02)


func test_it_hops_the_way_it_is_moving() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	var from: Vector3 = hero.position
	Play.space(true)
	await wait_physics_frames(18)
	var went: Vector3 = hero.position - from
	assert_almost_eq(went.length(), 2.0, 0.15)
	assert_gt(went.normalized().dot(_screen(Vector2.RIGHT)), 0.99)
	assert_eq(hero.position.y, 0.0)


func test_it_leaves_the_floor_and_leaves_copies_that_are_gone() -> void:
	await _press()
	await wait_physics_frames(8)
	assert_gt(hero.body.position.y, 0.4)
	var copies: Callable = func() -> int:
		return get_children().filter(func(n: Node) -> bool: return n is Afterimage).size()
	await wait_physics_frames(8)
	assert_between(copies.call(), 3, 4)
	await _until_down()
	assert_eq(hero.body.position.y, 0.0)
	assert_eq(copies.call(), 0)


func test_holding_does_not_dodge_again() -> void:
	var facing: Vector3 = hero.facing
	Play.space(true)
	await wait_physics_frames(2)
	Play.space(true, true)
	await _until_down()
	await _until_down()
	assert_almost_eq(hero.position, -facing * 2.0, NEAR)


func test_it_stops_at_what_it_runs_into_while_the_time_goes_on() -> void:
	var wall: StaticBody3D = _wall(-hero.facing * 1.2, hero.facing)
	await _press()
	await wait_physics_frames(14)
	var middle: Vector3 = wall.position * Vector3(1.0, 0.0, 1.0)
	assert_almost_eq(hero.position.distance_to(middle), Hero.RADIUS + 0.1, 0.05)
	assert_eq(hero.guard.state, Guard.State.HOP)


func test_it_hops_along_a_wall_that_it_touches() -> void:
	_wall(hero.global_basis.x * (Hero.RADIUS + 0.1), hero.global_basis.x)
	await _press()
	await _until_down()
	assert_almost_eq(hero.position.length(), 2.0, 0.05)


## A thin wall standing at [param at], facing along [param normal].
func _wall(at: Vector3, normal: Vector3) -> StaticBody3D:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = at + Vector3.UP
	wall.rotation.y = atan2(normal.x, normal.z)
	add_child_autofree(wall)
	return wall


func test_a_hit_during_the_hop_is_rolled_from_any_side() -> void:
	await _press()
	dice.load_faces(STOPS)
	var defence: Defence = _blow(behind)
	assert_true(defence.stopped_the_hit())
	assert_eq(hero.combatant.hit_points, 14)
	dice.load_faces(FAILS)
	assert_false(_blow(front).stopped_the_hit())
	assert_eq(hero.combatant.hit_points, 10)
	assert_eq(hero.combatant.weapon.durability, 12)


func test_a_critical_is_not_dodged() -> void:
	await _press()
	dice.load_faces(STOPS)
	assert_null(_blow(front, 5, false))
	assert_eq(dice.left(), 1)


func test_after_the_hop_it_is_dark_and_low_and_slow_and_rolls_nothing() -> void:
	await _press()
	await wait_physics_frames(22)
	assert_eq(hero.guard.state, Guard.State.SPENT)
	assert_eq(hero.color(), Hero.BODY_COLOR.lerp(Hero.SPENT_COLOR, Hero.SPENT_SHARE))
	assert_lt(hero.body.scale.y, 0.95)
	dice.load_faces(STOPS)
	assert_null(_blow(front))
	Play.key(KEY_D, true)
	await wait_physics_frames(2)
	assert_almost_eq(hero.velocity.length(), Hero.SPEED * 0.35, 0.05)
	await _until_down()
	assert_eq(hero.body.scale.y, 1.0)


func test_after_the_hop_it_can_neither_attack_parry_nor_dodge() -> void:
	var enemy: Node3D = _target(hero.facing * 3.8)
	_point_at(enemy.position)
	await _press()
	await wait_physics_frames(20)
	dice.load_faces([5, 4])
	Play.click(true)
	Play.right_click(true)
	await wait_physics_frames(2)
	Play.space(true)
	await wait_physics_frames(1)
	assert_false(hero.is_parrying())
	assert_eq(dice.left(), 2)
	assert_eq(hero.guard.state, Guard.State.SPENT)
	await _until_down()
	assert_true(hero.is_parrying(), "up again, the button still held")
	assert_eq(dice.left(), 2)


func test_a_press_in_a_windup_or_a_fumble_is_not_remembered() -> void:
	_target(hero.facing * 1.8)
	dice.load_faces([20])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await _press()
	await wait_physics_frames(10)
	await _press()
	await wait_seconds(1.4)
	assert_eq(hero.position, Vector3.ZERO)


func test_it_cuts_the_recovery_short() -> void:
	_target(hero.facing * 1.8)
	dice.load_faces([19])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await wait_physics_frames(14)
	await _press()
	assert_eq(hero.guard.state, Guard.State.HOP)
	assert_true(hero.weapon.trail.visible)


func test_dodging_while_parrying_hops_and_the_held_parry_comes_back() -> void:
	Play.right_click(true)
	await wait_physics_frames(2)
	await _press()
	assert_false(hero.is_parrying())
	await _until_down()
	assert_true(hero.is_parrying())
	assert_almost_eq(hero.position.length(), 2.0, 0.02)


func test_losing_the_window_finishes_a_hop_begun() -> void:
	await _press()
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _until_down()
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_almost_eq(hero.position.length(), 2.0, 0.02)


func test_without_the_window_a_press_does_not_dodge() -> void:
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Play.pad_a(true)
	await wait_physics_frames(3)
	assert_eq(hero.guard.state, Guard.State.DOWN)
	hero.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait_physics_frames(3)
	assert_eq(hero.position, Vector3.ZERO, "nor is it remembered")


## A copy of the hero's own size shares its surface where the hop has not yet parted them, and the
## two flicker in stripes. So it must lie wholly inside the hero, also with the hero's facets turned
## against its own and as far off as a hop stopped at once settles.
func test_a_copy_that_has_not_parted_from_the_hero_lies_wholly_inside_it() -> void:
	_wall(-hero.facing * (Hero.RADIUS + 0.1), hero.facing)
	await _press()
	await wait_physics_frames(3)
	var copies: Array[Node] = get_children().filter(func(n: Node) -> bool: return n is Afterimage)
	var copy: Afterimage = copies[0]
	var shape: CapsuleMesh = (copy.get_child(0) as MeshInstance3D).mesh as CapsuleMesh
	var off: float = Vector2(copy.position.x, copy.position.z).distance_to(
		Vector2(hero.position.x, hero.position.z)
	)
	# How far inside the radius the middle of one of the capsule's flat facets lies.
	var facet: float = Hero.RADIUS * (1.0 - cos(PI / shape.radial_segments))
	assert_lt(shape.radius + off, Hero.RADIUS - facet)
	# And it looks as agreed: the hero's shape, a centimetre or two smaller at most.
	assert_gt(shape.radius, Hero.RADIUS - 0.02)
	assert_almost_eq(shape.height - 2.0 * shape.radius, Hero.HEIGHT - 2.0 * Hero.RADIUS, 0.001)


## A hop stopped at once goes nowhere to leave copies along.
func test_a_stopped_hop_does_not_pile_its_copies_up() -> void:
	_wall(-hero.facing * (Hero.RADIUS + 0.1), hero.facing)
	await _press()
	await wait_physics_frames(10)
	var copies: Array[Node] = get_children().filter(func(n: Node) -> bool: return n is Afterimage)
	assert_eq(copies.size(), 1)


func test_beaten_in_the_hop_it_falls_from_the_floor() -> void:
	await _press()
	await wait_physics_frames(6)
	_blow(front, 40, false)
	assert_true(hero.is_beaten())
	assert_eq(hero.body.position.y, 0.0)
	await wait_seconds(0.4)
	assert_eq(hero.guard.state, Guard.State.DOWN)
