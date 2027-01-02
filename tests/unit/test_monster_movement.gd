extends "res://tests/unit/support/monster_test.gd"
## The movement of the person a monster is shown as, through the fight.


func test_the_person_slams_the_floor_with_its_own_movement_and_is_never_stretched() -> void:
	_foe(2.2, CHOSEN)
	foe_dice.load_faces(NOTHING)
	await _until(EnemyBehaviour.State.WINDUP)
	var stood: float = _hand_height()
	var figure: PersonFigure = foe.figure
	await wait_physics_frames(33)
	assert_gt(_hand_height(), stood + 0.7, "fists up")
	assert_almost_eq(figure.global_basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)
	assert_almost_eq(figure.global_position.y, foe.global_position.y, 0.001)

	await _until(EnemyBehaviour.State.RECOVERY)
	assert_lt(_hand_height(), 0.3, "fists at the floor as the blow lands")
	assert_almost_eq(figure.global_basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)

	await wait_physics_frames(40)
	assert_lt(_hand_height(), 0.3, "and stays bent over them")

	await _until(EnemyBehaviour.State.COMING)
	# The standing movement breathes, so the hand is not at quite the same height.
	assert_almost_eq(_hand_height(), stood, 0.1, "upright as it may move again")


func test_a_critical_throws_the_person_s_arms_wide_and_it_is_upright_as_the_reeling_ends() -> void:
	_foe(2.2, CHOSEN)
	await _until(EnemyBehaviour.State.WINDUP)
	var stood: float = _hand_height()
	await wait_physics_frames(30)
	_strike_it(6, true)
	await wait_physics_frames(15)
	assert_gt(_hands_apart(), 1.2, "wide")
	await wait_physics_frames(30)
	assert_gt(_hands_apart(), 1.2, "held")
	await _until(EnemyBehaviour.State.COMING)
	assert_almost_eq(_hand_height(), stood, 0.1)


func test_an_ordinary_hit_leaves_the_movement_going() -> void:
	_foe(2.2, CHOSEN)
	foe_dice.load_faces(NOTHING)
	await _until(EnemyBehaviour.State.WINDUP)
	var stood: float = _hand_height()
	await wait_physics_frames(33)
	_strike_it(6, false)
	await wait_physics_frames(3)
	assert_gt(_hand_height(), stood + 0.7)
	await _until(EnemyBehaviour.State.RECOVERY)
	_strike_it(1, false)
	await wait_physics_frames(3)
	assert_lt(_hand_height(), 0.3)


func test_beaten_mid_slam_the_person_goes_limp_from_where_it_is() -> void:
	_foe(2.2, CHOSEN)
	await _until(EnemyBehaviour.State.WINDUP)
	await wait_physics_frames(33)
	var up: float = _hand_height()
	_strike_it(100, false)
	await wait_physics_frames(1)
	assert_almost_eq(_hand_height(), up, 0.5, "no jump to standing")
	await wait_physics_frames(22)
	assert_eq(foe.body.basis, Basis.IDENTITY, "the whole figure is not tipped")
	assert_lt(_hand_height(), 1.0, "flat")


func test_beaten_in_the_very_moment_of_the_blow_the_person_goes_limp_too() -> void:
	_foe(2.2, CHOSEN)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	await _until_landing()
	_strike_it(100, false)
	await wait_physics_frames(24)
	assert_eq(hero.combatant.hit_points, 9)
	assert_lt(_hand_height(), 1.0, "flat")


func test_stood_again_the_person_has_nothing_left_of_the_movement() -> void:
	_foe(2.2, CHOSEN)
	await _until(EnemyBehaviour.State.WINDUP)
	var stood: float = _hand_height()
	await wait_physics_frames(33)
	foe.prey = null
	foe.stand_again()
	await wait_physics_frames(3)
	assert_eq(foe.figure.pose.share, 0.0)
	assert_almost_eq(_hand_height(), stood, 0.1)


func _hand(side: String) -> Vector3:
	var skeleton: Skeleton3D = foe.figure.find_child("GeneralSkeleton", true, false)
	skeleton.force_update_all_bone_transforms()
	var bone: int = skeleton.find_bone(side + "Hand")
	return (
		foe.global_transform.affine_inverse()
		* (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin
	)


func _hand_height() -> float:
	foe.figure.player.advance(0.0)
	return _hand("Right").y


func _hands_apart() -> float:
	foe.figure.player.advance(0.0)
	return _hand("Right").distance_to(_hand("Left"))
