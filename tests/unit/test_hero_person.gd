extends "res://tests/unit/support/defence_test.gd"
## The hero shown as a person, as played: it walks and stands as the hero does, and takes the
## colours that the plain shape tells.

const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"


func test_its_person_walks_while_the_hero_walks_and_stands_when_it_stops() -> void:
	await wait_physics_frames(2)
	assert_eq(_movement(), PersonFigure.STAND)

	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.WALK)

	Play.key(KEY_D, false)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.STAND)


func test_its_person_stands_during_a_hop() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.WALK)

	Play.space(true)
	await wait_physics_frames(3)
	assert_eq(hero.guard.state, Guard.State.HOP)
	assert_eq(_movement(), PersonFigure.STAND)


func test_its_person_stands_when_the_hero_is_beaten() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.WALK)

	_blow(front, 99)
	await wait_physics_frames(3)
	assert_true(hero.is_beaten())
	assert_eq(_movement(), PersonFigure.STAND)


func test_its_person_takes_the_fumble_s_colour_while_the_fumble_holds() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	assert_null(_wash())
	dice.load_faces([20])

	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await _until(func() -> bool: return dice.left() == 0)
	await wait_physics_frames(2)
	assert_eq(_wash().albedo_color, Color(Hero.FUMBLE_COLOR, Hero.FUMBLE_WASH))

	await _until(func() -> bool: return _wash() == null)


func test_its_person_takes_the_spent_guard_s_colour_after_a_hop() -> void:
	Play.space(true)
	await wait_physics_frames(2)
	Play.space(false)
	assert_null(_wash(), "not while it hops")

	await _until(func() -> bool: return hero.guard.state == Guard.State.SPENT)
	await wait_physics_frames(2)
	assert_eq(_wash().albedo_color, Color(Hero.SPENT_COLOR, Hero.SPENT_SHARE))

	await _until(func() -> bool: return hero.guard.state == Guard.State.DOWN)
	await wait_physics_frames(2)
	assert_null(_wash())


func test_its_person_drops_low_at_once_and_stays_on_the_floor() -> void:
	await wait_physics_frames(3)
	var stood: float = _at("Hips").y
	# The trial rig has short legs.
	assert_gt(stood, 0.6)

	Play.space(true)
	await wait_physics_frames(5)
	await wait_process_frames(1)

	assert_eq(hero.guard.state, Guard.State.HOP)
	assert_lt(_at("Hips").y, 0.45)
	assert_eq(hero.body.position, Vector3.ZERO)
	assert_eq(hero.body.scale, Vector3.ONE)
	assert_almost_eq(minf(_at("LeftFoot").y, _at("RightFoot").y), 0.1, 0.08)

	await _until(func() -> bool: return hero.guard.since_hop > 0.24)
	await wait_process_frames(1)
	assert_lt(_at("Hips").y, 0.45, "still down")


func test_standing_it_reaches_back_and_goes_on_facing_its_aim() -> void:
	var aim: Vector3 = hero.facing
	await _slide_down()

	_assert_reaching(-aim, aim)


func test_moving_it_reaches_the_way_it_slides_to_either_side() -> void:
	for code: Key in [KEY_A, KEY_D]:
		Play.key(code, true)
		await wait_physics_frames(3)
		await _slide_down()
		var way: Vector3 = _screen(Vector2.LEFT if code == KEY_A else Vector2.RIGHT)

		_assert_reaching(way, hero.facing)

		Play.key(code, false)
		Play.space(false)
		await _until(func() -> bool: return hero.guard.state == Guard.State.DOWN)


func test_it_rises_without_a_stop_and_stands_as_the_dark_goes() -> void:
	await wait_physics_frames(3)
	var stood: float = _at("Hips").y
	Play.space(true)
	await _until(func() -> bool: return hero.guard.state == Guard.State.SPENT)
	await wait_process_frames(1)
	Play.space(false)
	var low: float = _at("Hips").y
	assert_lt(low, 0.45)

	# Evenly: about as far up as the moment is gone, neither staying down nor up at once.
	var last: float = low
	for share: float in [0.33, 0.5, 0.67, 0.85]:
		var since: float = Guard.HOP_TIME + Guard.SPENT_TIME * share
		await _until(func() -> bool: return hero.guard.since_hop >= since - 0.001)
		await wait_process_frames(1)
		var gone: float = (hero.guard.since_hop - Guard.HOP_TIME) / Guard.SPENT_TIME
		var up: float = (_at("Hips").y - low) / (stood - low)
		assert_almost_eq(up, gone, 0.17, "at %.2f of the moment" % gone)
		assert_gt(_at("Hips").y, last, "still rising at %.2f" % gone)
		last = _at("Hips").y

	await _until(func() -> bool: return hero.guard.state == Guard.State.DOWN)
	await wait_process_frames(1)
	assert_almost_eq(_at("Hips").y, stood, 0.05)


func test_walking_while_spent_it_rises_all_the_same() -> void:
	await wait_physics_frames(3)
	var stood: float = _at("Hips").y
	Play.space(true)
	await _until(func() -> bool: return hero.guard.state == Guard.State.SPENT)
	Play.space(false)
	Play.key(KEY_D, true)
	await _until(func() -> bool: return hero.guard.state == Guard.State.DOWN)
	await wait_process_frames(1)

	assert_eq(_movement(), PersonFigure.WALK)
	assert_almost_eq(_at("Hips").y, stood, 0.1)


func test_it_slides_forwards_too() -> void:
	Play.key(KEY_S, true)
	await wait_physics_frames(3)
	await _slide_down()

	_assert_reaching(hero.facing, hero.facing)


func test_the_aim_turned_during_a_slide_turns_the_hero_and_not_the_legs() -> void:
	var aim: Vector3 = hero.facing
	var way: Vector3 = -aim
	await _slide_down()
	var lead: float = (_at("LeftFoot") - _at("Hips")).dot(way)

	# A quarter turn, which would put the other leg ahead were it chosen again.
	var turned: Vector3 = aim.rotated(Vector3.UP, PI / 2.0)
	_point_at(hero.position + turned * 3.0)
	await wait_physics_frames(3)
	await wait_process_frames(1)

	assert_eq(hero.guard.state, Guard.State.HOP)
	assert_gt(hero.facing.dot(turned), 0.9)
	var blade: Vector3 = -hero.weapon.blade.global_basis.z.normalized()
	assert_gt(blade.dot(hero.facing), 0.8, "the weapon with the aim")
	var feet: Vector3 = _at("LeftFoot") - _at("RightFoot")
	assert_gt(absf(feet.dot(way)), 0.6, "the legs along the way still")
	assert_eq(signf((_at("LeftFoot") - _at("Hips")).dot(way)), signf(lead), "the same leg ahead")


func test_a_parry_held_comes_down_for_the_slide_and_goes_up_after() -> void:
	Play.right_click(true)
	await wait_physics_frames(3)
	await _slide_down()
	assert_false(hero.is_parrying())
	assert_lt(_at("RightHand").y, 0.8)

	await _until(func() -> bool: return hero.is_parrying())
	await wait_physics_frames(8)
	await wait_process_frames(1)
	assert_gt(_at("RightHand").y, 1.0)
	Play.right_click(false)


func test_a_dodge_pressed_during_a_sweep_slides_after_it() -> void:
	await _strike()
	var stood: float = _at("Hips").y
	Play.space(true)
	await wait_physics_frames(2)
	Play.space(false)
	await wait_process_frames(1)
	assert_almost_eq(_at("Hips").y, stood, 0.1, "the sweep is finished first")

	await _until(func() -> bool: return hero.guard.state == Guard.State.HOP)
	await wait_physics_frames(6)
	await wait_process_frames(1)
	assert_lt(_at("Hips").y, 0.45)


func test_stopped_by_a_wall_it_stays_down() -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = -hero.facing * (Hero.RADIUS + 0.1) + Vector3.UP
	wall.rotation.y = atan2(hero.facing.x, hero.facing.z)
	add_child_autofree(wall)

	await _slide_down()
	await _until(func() -> bool: return hero.guard.since_hop > 0.25)
	await wait_process_frames(1)

	assert_lt(_at("Hips").y, 0.45)


func test_the_gamepad_slides_it_the_same() -> void:
	var aim: Vector3 = hero.facing
	Play.pad_a(true)
	await wait_physics_frames(6)
	await wait_process_frames(1)
	Play.pad_a(false)

	assert_lt(_at("Hips").y, 0.45)
	_assert_reaching(-aim, hero.facing)


func test_beaten_or_started_over_nothing_is_left_of_the_slide() -> void:
	await wait_physics_frames(3)
	var stood: float = _at("Hips").y
	await _slide_down()
	_blow(front, 99)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	assert_true(hero.is_beaten())
	assert_almost_eq(_in_body("Hips").y, stood, 0.05, "falls as it stands")

	hero.start_over(Vector3.ZERO)
	await wait_physics_frames(2)
	await _slide_down()
	hero.start_over(Vector3.ZERO)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	assert_almost_eq(_at("Hips").y, stood, 0.05)


## Dodge pressed, and on until the hero is right down.
func _slide_down() -> void:
	Play.space(true)
	await wait_physics_frames(6)
	await wait_process_frames(1)
	Play.space(false)


## One leg reaches along [param way] and the other behind, while the chest, the head and the
## weapon stay towards [param aim] and the free hand is near the floor.
func _assert_reaching(way: Vector3, aim: Vector3) -> void:
	var hips: Vector3 = _at("Hips")
	var left: float = (_at("LeftFoot") - hips).dot(way)
	var right: float = (_at("RightFoot") - hips).dot(way)
	var said: String = "way %s" % way
	assert_gt(maxf(left, right), 0.4, "%s: a leg ahead" % said)
	assert_lt(minf(left, right), -0.5, "%s: a leg behind" % said)
	assert_gt((_at("Neck") - hips).dot(aim), 0.2, "%s: the back leans towards the aim" % said)
	assert_gt(_at("Head").y, _at("UpperChest").y, "%s: the head up" % said)
	assert_lt(_at("LeftHand").y, 0.35, "%s: the free hand near the floor" % said)
	var blade: Vector3 = -hero.weapon.blade.global_basis.z.normalized()
	var tip: Vector3 = hero.weapon.blade.global_position + blade * 0.65
	assert_gt(blade.dot(aim), 0.8, "%s: the weapon towards the aim" % said)
	assert_between(tip.y, 0.05, 0.8, "%s: held low, above the floor" % said)


## Where a bone of its person is in the world.
func _at(bone: String) -> Vector3:
	var skeleton: Skeleton3D = hero.figure.find_child("GeneralSkeleton", true, false)
	var pose: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return skeleton.global_transform * pose.origin


## Where the bone is above the hero's feet, whichever way the body has fallen.
func _in_body(bone: String) -> Vector3:
	return hero.body.global_transform.affine_inverse() * _at(bone)


func _prepare_hero() -> void:
	hero.shown_as = PERSON
	hero.studio_folder = CHOSEN


## The shared movement its person is in.
func _movement() -> StringName:
	return hero.figure.player.current_animation


## What is laid over its person, or null.
func _wash() -> StandardMaterial3D:
	var skin: MeshInstance3D = hero.figure.find_children("*", "MeshInstance3D", true, false)[0]
	return skin.material_overlay as StandardMaterial3D
