extends GutTest
## A posture laid on a person over the movement it is in: where its fists and feet are.

const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"

var figure: PersonFigure


func before_each() -> void:
	figure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)


func test_as_the_blow_lands_both_fists_are_at_the_floor_in_front_of_the_feet() -> void:
	_lay(null)
	var toes: float = minf(_bone("LeftFoot").z, _bone("RightFoot").z)

	_lay(Slam.warned(0.0))

	for hand: String in ["LeftHand", "RightHand"]:
		assert_lt(_bone(hand).y, 0.25, "%s is at the floor" % hand)
		assert_gt(_bone(hand).y, -0.02, "and not through it")
		assert_lt(_bone(hand).z, toes - 0.15, "%s is in front" % hand)


func test_raised_both_fists_are_over_the_head() -> void:
	_lay(Slam.warned(Slam.RAISED_AT))

	for hand: String in ["LeftHand", "RightHand"]:
		assert_gt(_bone(hand).y, _bone("Head").y + 0.15, hand)
	assert_gt(_bone("RightHand").x - _bone("LeftHand").x, 0.25, "apart")


func test_drawn_back_the_fists_are_behind_the_head() -> void:
	_lay(Slam.warned(Slam.DRAWN_AT))

	for hand: String in ["LeftHand", "RightHand"]:
		assert_gt(_bone(hand).z, _bone("Head").z + 0.05, "%s: forward is -Z" % hand)


func test_the_knees_bend_and_the_feet_stay_on_the_floor_and_the_spot() -> void:
	_lay(null)
	var feet: Array[Vector3] = [_bone("LeftFoot"), _bone("RightFoot")]
	var hips: float = _bone("Hips").y

	for before: float in [0.9, 0.6, Slam.RAISED_AT, Slam.DRAWN_AT, 0.06, 0.0]:
		_lay(Slam.warned(before))
		assert_almost_eq(_bone("LeftFoot"), feet[0], Vector3.ONE * 0.04, "at %s" % before)
		assert_almost_eq(_bone("RightFoot"), feet[1], Vector3.ONE * 0.04, "at %s" % before)
	assert_lt(_bone("Hips").y, hips - 0.2, "bent deep")


func test_thrown_wide_the_fists_are_out_to_the_sides_above_the_shoulders() -> void:
	_lay(Slam.stopped(Slam.warned(0.5), Slam.THROWN_BY))

	assert_gt(_bone("RightHand").x, _bone("RightUpperArm").x + 0.35)
	assert_lt(_bone("LeftHand").x, _bone("LeftUpperArm").x - 0.35)
	for side: String in ["Left", "Right"]:
		assert_gt(_bone(side + "Hand").y, _bone(side + "UpperArm").y, side)


func test_taken_away_it_stands_as_before() -> void:
	_lay(null)
	var bones: PackedStringArray = ["Hips", "Head", "LeftHand", "RightHand", "LeftFoot"]
	var stood: Array[Vector3] = []
	for bone: String in bones:
		stood.append(_bone(bone))

	_lay(Slam.warned(0.0))
	_lay(null)

	for index: int in bones.size():
		assert_almost_eq(_bone(bones[index]), stood[index], Vector3.ONE * 0.01, bones[index])


func test_with_the_arms_held_the_lean_does_not_add_up_from_frame_to_frame() -> void:
	# Held by a shared movement: the parry's guard sets the back afresh, and could not show it.
	figure.strike(1.0)
	figure._process(PersonFigure.ARMS_BLEND * 2.0)
	_lay(Slam.warned(0.0))
	var head: Vector3 = _bone("Head")

	for frame: int in 30:
		_lay(Slam.warned(0.0))

	assert_almost_eq(_bone("Head"), head, Vector3.ONE * 0.01)


func test_a_person_without_a_limb_stays_as_the_movement_has_it() -> void:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	_lay(null)
	var head: Vector3 = _bone("Head")
	skeleton.set_bone_name(skeleton.find_bone("LeftLowerArm"), "SomethingElse")

	_lay(Slam.warned(0.0))

	assert_almost_eq(_bone("Head"), head, Vector3.ONE * 0.01)


## Holds the standing movement where it is, with [param pose] over it.
func _lay(pose: BodyPose) -> void:
	figure.pose = pose
	figure.player.seek(0.0, true)


## Where the bone is, in the space the figure stands in, which has its floor at none.
func _bone(bone: String) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	skeleton.force_update_all_bone_transforms()
	var at: Transform3D = (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	)
	return figure.global_transform.affine_inverse() * at.origin
