extends "res://tests/unit/support/defence_test.gd"
## The hero shown as a person, with the parry up: the weapon across the body in both hands, and
## the upper body rocking back from a blow it stops [hg-rve].

const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"


func test_both_hands_are_in_front_of_the_chest_the_free_one_a_little_higher() -> void:
	await _guard()

	var chest: Vector3 = _at("UpperChest")
	var left: Vector3 = _at("LeftHand")
	var right: Vector3 = _at("RightHand")
	var shoulders: float = _at("LeftUpperArm").distance_to(_at("RightUpperArm"))
	for hand: Vector3 in [left, right]:
		assert_gt((hand - chest).dot(hero.facing), 0.15, "in front")
		assert_between(hand.y, _at("Hips").y + 0.1, _at("Head").y - 0.1, "at the chest")
	assert_between(left.distance_to(right), shoulders * 0.9, shoulders * 1.4)
	assert_between(left.y - right.y, 0.02, 0.15, "the left one slightly higher")
	var aside: Vector3 = hero.global_basis.x
	for side: String in ["Left", "Right"]:
		var out: float = absf((_at(side + "LowerArm") - chest).dot(aside))
		var shoulder: float = absf((_at(side + "UpperArm") - chest).dot(aside))
		assert_gt(out, shoulder, "%s: the elbow out to its side" % side)


func test_the_weapon_lies_through_both_hands_and_out_past_them() -> void:
	var ready: float = _length()
	await _guard()

	var ends: Array[Vector3] = _ends()
	var line: Vector3 = (ends[1] - ends[0]).normalized()
	assert_gt(absf(line.dot(hero.global_basis.x)), 0.9, "across")
	assert_lt(absf(line.y), 0.25, "close to level")
	for side: String in ["Left", "Right"]:
		var hand: Vector3 = _at(side + "Hand")
		var along: float = (hand - ends[0]).dot(line)
		assert_between(along, 0.15, _length() - 0.15, "%s: it sticks out past the hand" % side)
		assert_lt(hand.distance_to(ends[0] + line * along), 0.06, "%s: on the weapon" % side)
	assert_almost_eq(_length(), ready, 0.001, "it does not grow")


## The trial rig and the hero the game shows are built unlike each other.
func test_as_much_of_the_weapon_sticks_out_past_one_hand_as_past_the_other() -> void:
	for shown: StringName in [PERSON, Location.HERO_MESH]:
		if shown != PERSON:
			_show(shown)
		await _guard()

		var ends: Array[Vector3] = _ends()
		var line: Vector3 = (ends[1] - ends[0]).normalized()
		var past_right: float = (_at("RightHand") - ends[0]).dot(line)
		var past_left: float = (ends[1] - _at("LeftHand")).dot(line)
		assert_almost_eq(past_left, past_right, 0.08, "%s" % shown)
		assert_gt(past_right, 0.2, "%s" % shown)


func test_the_weapon_slides_through_the_hand_as_the_arms_move() -> void:
	await _guard()
	var across: float = hero.weapon.blade.position.z
	Play.right_click(false)
	await wait_physics_frames(1)
	hero.figure._process(PersonFigure.ARMS_BLEND / 2.0)
	await _until(func() -> bool: return not hero.is_parrying())
	var half: float = hero.weapon.blade.position.z
	await _until(func() -> bool: return hero.figure.guard_share == 0.0)
	await wait_physics_frames(2)
	var down: float = hero.weapon.blade.position.z

	assert_between(half, down + 0.02, across + 0.001, "not there at once")
	assert_almost_eq(down, -HeroWeapon.HELD_LENGTH / 2.0, 0.001)


func test_dodge_pressed_while_rocking_it_goes_smoothly_on_into_the_slide() -> void:
	await _guard()
	await _stopped(front)
	Play.space(true)
	var last: Vector3 = _at("Neck") - hero.position
	var longest: float = 0.0
	for tick: int in 12:
		await get_tree().physics_frame
		await get_tree().process_frame
		var now: Vector3 = _at("Neck") - hero.position
		longest = maxf(longest, now.distance_to(last))
		last = now
	Play.space(false)

	assert_false(hero.is_parrying())
	assert_lt(longest, 0.35, "no jump")


func test_beaten_while_rocking_the_rock_is_finished() -> void:
	await _guard()
	await _stopped(front)
	_blow(behind, 99)
	await wait_seconds(0.5)

	assert_true(hero.is_beaten())
	assert_eq(hero.recoil.amount(), 0.0)


func test_it_faces_the_way_the_hero_faces_while_the_legs_walk() -> void:
	Play.key(KEY_D, true)
	await _guard()
	var feet: Vector3 = _at("LeftFoot") - _at("RightFoot")
	await wait_physics_frames(8)
	await wait_process_frames(1)

	assert_eq(hero.figure.player.current_animation, PersonFigure.WALK)
	assert_gt((_at("LeftFoot") - _at("RightFoot")).distance_to(feet), 0.05, "the legs walk")
	var chest: Vector3 = _at("LeftUpperArm") - _at("RightUpperArm")
	assert_lt(absf(chest.normalized().dot(hero.facing)), 0.1, "the chest to the front")
	assert_gt((_at("LeftHand") - _at("UpperChest")).dot(hero.facing), 0.15, "the guard stays")


func test_it_is_up_and_down_in_under_a_tenth_of_a_second() -> void:
	await wait_physics_frames(3)
	Play.right_click(true)
	await wait_physics_frames(2)
	hero.figure._process(0.09)
	assert_eq(hero.figure.guard_share, 1.0, "up")

	Play.right_click(false)
	await wait_physics_frames(2)
	hero.figure._process(0.09)
	assert_eq(hero.figure.guard_share, 0.0, "down")


func test_a_blow_stopped_from_the_front_rocks_it_straight_back_and_the_feet_stay() -> void:
	await _guard()
	var neck: Vector3 = _at("Neck")
	var hand: Vector3 = _at("RightHand") - _at("UpperChest")
	var feet: Array[Vector3] = [_at("LeftFoot"), _at("RightFoot")]

	await _stopped(front)

	var moved: Vector3 = _at("Neck") - neck
	assert_between(-moved.dot(hero.facing), 0.14, 0.28, "back by about 0.2 metres")
	assert_between(-moved.y, 0.02, 0.15, "and down a little")
	assert_lt(absf(moved.dot(hero.global_basis.x)), 0.04, "straight")
	var now: Vector3 = _at("RightHand") - _at("UpperChest")
	assert_lt(now.dot(hero.facing), hand.dot(hero.facing) - 0.05, "the arms in to the chest")
	assert_lt(_at("LeftFoot").distance_to(feet[0]), 0.04, "the left foot")
	assert_lt(_at("RightFoot").distance_to(feet[1]), 0.04, "the right foot")

	await _until(func() -> bool: return hero.recoil.amount() == 0.0)
	await wait_physics_frames(2)
	assert_almost_eq(_at("Neck"), neck, Vector3.ONE * 0.03, "in the stance again")


func test_a_blow_stopped_from_the_side_sends_it_away_and_turns_it_towards_it() -> void:
	await _guard()
	var neck: Vector3 = _at("Neck")
	var right: Vector3 = hero.global_basis.x

	await _stopped(right * 2.0)

	assert_between((_at("Neck") - neck).dot(-right), 0.12, 0.28)
	var chest: Vector3 = _at("RightUpperArm") - _at("LeftUpperArm")
	var turned: float = rad_to_deg(chest.normalized().signed_angle_to(right, Vector3.UP))
	assert_between(absf(turned), 40.0, 68.0, "a little over half of the way")
	assert_lt(chest.dot(hero.facing), 0.0, "towards the blow, not from it")


func test_let_go_while_rocking_it_goes_smoothly_back() -> void:
	await wait_physics_frames(3)
	var stood: Vector3 = _at("Neck")
	await _guard()
	await _stopped(front)
	Play.right_click(false)
	var last: Vector3 = _at("Neck")
	var longest: float = 0.0
	for tick: int in 30:
		await get_tree().process_frame
		await get_tree().process_frame
		longest = maxf(longest, _at("Neck").distance_to(last))
		last = _at("Neck")
	await wait_seconds(0.3)

	assert_false(hero.is_parrying())
	assert_lt(longest, 0.12, "no jump")
	assert_almost_eq(_at("Neck"), stood, Vector3.ONE * 0.05)


func test_a_weapon_worn_out_by_the_blow_still_rocks_it() -> void:
	await _guard()
	var neck: Vector3 = _at("Neck")
	hero.combatant.weapon.durability = 1

	await _stopped(front)

	assert_false(hero.is_parrying())
	assert_gt((neck - _at("Neck")).dot(hero.facing), 0.1)


func test_a_blow_through_the_parry_jolts_the_back_and_the_hands_stay() -> void:
	# Failed, from behind, and one that cannot be parried.
	var ways: Dictionary[String, Array] = {
		"failed": [front, true], "behind": [behind, true], "unparried": [front, false]
	}
	await _guard()
	var neck: Vector3 = _at("Neck")
	var hands: Array[Vector3] = [_at("LeftHand"), _at("RightHand")]
	var chest: Vector3 = _at("RightUpperArm") - _at("LeftUpperArm")
	var feet: Array[Vector3] = [_at("LeftFoot"), _at("RightFoot")]
	for way: String in ways:
		var from: Vector3 = ways[way][0]
		hero.restore()
		dice.load_faces(FAILS)
		_blow(from, 2, ways[way][1])
		await _thrown()

		assert_true(hero.is_parrying(), way)
		assert_eq(hero.recoil.amount(), 0.0, "%s: no rock" % way)
		var went: Vector3 = _at("Neck") - neck
		assert_gt(went.dot(-from.normalized()), 0.1, "%s: thrown the way the blow goes" % way)
		assert_lt(_at("LeftHand").distance_to(hands[0]), 0.08, "%s: the left hand stays" % way)
		assert_lt(_at("RightHand").distance_to(hands[1]), 0.08, "%s: the right hand stays" % way)
		var now: Vector3 = _at("RightUpperArm") - _at("LeftUpperArm")
		assert_lt(now.angle_to(chest), deg_to_rad(10.0), "%s: nothing turns" % way)
		assert_lt(_at("LeftFoot").distance_to(feet[0]), 0.04, way)
		assert_lt(_at("RightFoot").distance_to(feet[1]), 0.04, way)

		await _until(func() -> bool: return hero.jolt.head() == Vector3.ZERO)
		await wait_process_frames(2)
		assert_almost_eq(_at("Neck"), neck, Vector3.ONE * 0.03, "%s: back" % way)


func test_on_the_hero_the_game_shows_the_hands_stay_through_a_jolt_too() -> void:
	_show(Location.HERO_MESH)
	await _guard()
	var neck: Vector3 = _at("Neck")
	var hands: Array[Vector3] = [_at("LeftHand"), _at("RightHand")]
	dice.load_faces(FAILS)
	_blow(front, 2)
	await _thrown()

	assert_gt((neck - _at("Neck")).dot(hero.facing), 0.1, "thrown back")
	assert_lt(_at("LeftHand").distance_to(hands[0]), 0.08, "the left hand stays")
	assert_lt(_at("RightHand").distance_to(hands[1]), 0.08, "the right hand stays")


func test_a_blow_armour_takes_whole_leaves_the_stance_still() -> void:
	await _guard()
	var neck: Vector3 = _at("Neck")
	dice.load_faces(FAILS)
	_blow(front, 0)
	await wait_physics_frames(4)
	await wait_process_frames(1)

	assert_almost_eq(_at("Neck"), neck, Vector3.ONE * 0.02)


func test_a_blow_through_while_rocking_takes_over_from_where_the_body_is() -> void:
	await _guard()
	var neck: Vector3 = _at("Neck")
	dice.load_faces(FAILS)
	_blow(front, 2)
	await _thrown()
	var alone: float = (_at("Neck") - neck).length()
	await _until(func() -> bool: return hero.jolt.head() == Vector3.ZERO)
	await _stopped(front)
	var rocked: float = (_at("Neck") - neck).length()

	dice.load_faces(FAILS)
	_blow(front, 2)
	var seen: Array[float] = await _neck_for(8, neck)

	assert_eq(hero.recoil.amount(), 0.0, "the rock is gone")
	assert_lt(seen.max(), maxf(alone, rocked) + 0.04, "not the two added together")
	assert_gt(seen.min(), minf(alone, rocked) - 0.04, "no jump back to the stance")


func test_a_blow_stopped_while_jolted_takes_over_from_where_the_body_is() -> void:
	await _guard()
	var neck: Vector3 = _at("Neck")
	await _stopped(front)
	var rocked: float = (_at("Neck") - neck).length()
	await _until(func() -> bool: return hero.recoil.amount() == 0.0)
	dice.load_faces(FAILS)
	_blow(front, 2)
	await _thrown()
	var alone: float = (_at("Neck") - neck).length()

	dice.load_faces(STOPS)
	_blow(front, 2)
	var seen: Array[float] = await _neck_for(4, neck)

	assert_eq(hero.jolt.trunk(), Vector3.ZERO, "the jolt is gone")
	assert_lt(seen.max(), maxf(alone, rocked) + 0.04, "not the two added together")
	assert_gt(seen.min(), minf(alone, rocked) - 0.04, "no jump back to the stance")


func test_stopped_and_got_through_at_the_same_moment_the_jolt_shows() -> void:
	await _guard()
	for stopped_first: bool in [true, false]:
		await _until(func() -> bool: return hero.jolt.head() == Vector3.ZERO)
		await wait_physics_frames(2)
		for stops: bool in [stopped_first, not stopped_first]:
			dice.load_faces(STOPS if stops else FAILS)
			_blow(front, 2)
		await wait_physics_frames(5)

		assert_eq(hero.recoil.amount(), 0.0, "stopped first: %s" % stopped_first)
		assert_gt(hero.jolt.trunk().length(), 0.4, "stopped first: %s" % stopped_first)


func test_started_over_while_rocking_nothing_is_left_of_it() -> void:
	await _guard()
	await _stopped(front)
	Play.right_click(false)
	hero.start_over(Vector3.ZERO)
	await wait_physics_frames(1)

	assert_eq(hero.recoil.amount(), 0.0)


func _guard() -> void:
	Play.right_click(true)
	# By the figure's own clock, which runs behind the physics one after a slow frame.
	await _until(func() -> bool: return hero.figure.guard_share == 1.0)
	await wait_process_frames(1)


## A blow from [param from] that the parry stops, and on until it is rocked right back.
func _stopped(from: Vector3) -> void:
	dice.load_faces(STOPS)
	_blow(from)
	await _until(func() -> bool: return hero.recoil.amount() > 0.99)
	await wait_process_frames(1)


## Stands in a hero shown as [param listed], in place of the one there.
func _show(listed: StringName) -> void:
	hero.free()
	hero = Hero.new(HERO, dice)
	hero.shown_as = listed
	hero.screen_yaw = camera.rotation.y
	add_child_autofree(hero)
	camera.follow(hero)
	_point_at(hero.position + front)
	Play.right_click(false)


## On until the jolt of a hit is all the way out.
func _thrown() -> void:
	await _until(func() -> bool: return hero.jolt.head().length() > Jolt.HEAD * 0.99)
	await wait_process_frames(1)


## How far the neck is from [param stance] at each of the next [param ticks].
func _neck_for(ticks: int, stance: Vector3) -> Array[float]:
	var seen: Array[float] = []
	for tick: int in ticks:
		await get_tree().physics_frame
		await get_tree().process_frame
		seen.append((_at("Neck") - stance).length())
	return seen


func _length() -> float:
	return (hero.weapon.blade.mesh as BoxMesh).size.z


## The two ends of the weapon, in the world.
func _ends() -> Array[Vector3]:
	var blade: MeshInstance3D = hero.weapon.blade
	# The hand it hangs on is moved at the end of the frame. Here, now.
	(hero.figure.grip.get_parent() as BoneAttachment3D).on_skeleton_update()
	var half: Vector3 = blade.global_basis.z.normalized() * _length() / 2.0
	return [blade.global_position + half, blade.global_position - half]


## Where a bone of its person is in the world.
func _at(bone: String) -> Vector3:
	var skeleton: Skeleton3D = hero.figure.find_child("GeneralSkeleton", true, false)
	var pose: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return skeleton.global_transform * pose.origin


func _prepare_hero() -> void:
	hero.shown_as = PERSON
	hero.studio_folder = CHOSEN
