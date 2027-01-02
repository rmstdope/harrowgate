extends GutTest
## A fumble and a stopped blow as movements of a person, by the seconds of the fight.

const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"
const HERO_HELD: float = Swing.FUMBLE_HOLD
const ENEMY_HELD: float = EnemyBehaviour.FUMBLE_HOLD

var figure: PersonFigure


func before_each() -> void:
	figure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)


func test_it_reels_back_at_once_both_arms_up_and_a_foot_forward() -> void:
	_lay(null)
	var head: Vector3 = _bone("Head")
	var foot: float = _bone("LeftFoot").z

	for held: float in [HERO_HELD, ENEMY_HELD]:
		_lay(Reel.fumbled(0.15, held))

		assert_gt(_bone("Head").z, head.z + 0.15, "leaning back: forward is -Z")
		for side: String in ["Left", "Right"]:
			assert_gt(_bone(side + "Hand").y, _bone(side + "UpperArm").y, side)
		assert_lt(_bone("LeftFoot").z, foot - 0.2, "a foot forward")


func test_it_sways_to_the_other_side_the_weapon_hand_at_the_shoulder() -> void:
	_lay(Reel.fumbled(0.2, HERO_HELD))
	var first: float = _bone("Head").x

	_lay(Reel.fumbled(0.65, HERO_HELD))

	assert_lt(_bone("Head").x, first - 0.2)
	assert_almost_eq(_bone("RightHand").y, _bone("RightUpperArm").y, 0.15)


func test_the_blade_points_back_then_down_and_out_when_stopped() -> void:
	var hand: BoneAttachment3D = figure.grip.get_parent()

	_lay(Reel.fumbled(0.2, HERO_HELD))
	assert_gt(_points(hand).z, 0.5, "back")
	_lay(Reel.fumbled(0.65, HERO_HELD))
	assert_lt(_points(hand).y, -0.7, "down")
	_lay(Reel.stopped(0.3))
	assert_gt(_points(hand).x, 0.7, "out to its side")


## The way a blade held in [param hand] points: the hand's +X.
func _points(hand: BoneAttachment3D) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	var bone: int = skeleton.find_bone(hand.bone_name)
	var turned: Basis = skeleton.global_basis * skeleton.get_bone_global_pose(bone).basis
	return turned.x.normalized()


func test_it_stands_as_it_may_act_again_and_not_before() -> void:
	for held: float in [HERO_HELD, ENEMY_HELD]:
		assert_eq(Reel.fumbled(0.0, held).share, 0.0)
		assert_gt(Reel.fumbled(held - 0.2, held).share, 0.05, str(held))
		assert_almost_eq(Reel.fumbled(held, held).share, 0.0, 0.001, str(held))


func test_held_for_longer_it_sways_once_more() -> void:
	# Back over to the first side, less far than it went at first.
	var first: float = Reel.fumbled(0.2, ENEMY_HELD).roll
	var other: float = Reel.fumbled(0.8, ENEMY_HELD).roll
	var again: float = Reel.fumbled(1.4, ENEMY_HELD).roll

	assert_lt(other, 0.0)
	assert_gt(first, 0.0)
	assert_between(again, 0.0, first - 0.1)


func test_a_stopped_blow_throws_the_arms_wide_held_and_upright_at_the_end() -> void:
	_lay(Reel.stopped(0.13))

	for side: String in ["Left", "Right"]:
		assert_gt(_bone(side + "Hand").y, _bone(side + "UpperArm").y, side)
	assert_gt(_bone("RightHand").x - _bone("LeftHand").x, 1.0, "wide")
	assert_eq(Reel.stopped(0.6).share, 1.0, "held")
	assert_almost_eq(Reel.stopped(EnemyBehaviour.REEL).share, 0.0, 0.001)


func _lay(pose: BodyPose) -> void:
	figure.pose = pose
	figure.player.advance(0.0)


func _bone(bone: String) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	return (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	)
