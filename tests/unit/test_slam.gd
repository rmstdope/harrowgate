extends GutTest
## The brute's blow as a movement: what posture it is in, by the seconds before and after the blow
## lands, and after a critical has stopped it.


func test_it_starts_standing_as_the_circle_appears() -> void:
	assert_eq(Slam.warned(Monster.WARNING).share, 0.0)


func test_the_arms_go_up_quickly_at_first() -> void:
	var early: float = Slam.warned(Monster.WARNING - 0.275).share

	assert_gt(early, 0.65, "half way through the raise, well over half way up")
	assert_lt(early, 1.0)


func test_at_the_raise_the_fists_are_over_the_head_and_the_trunk_leans_back_a_little() -> void:
	var pose: BodyPose = Slam.warned(Slam.RAISED_AT)

	assert_eq(pose.share, 1.0)
	assert_lt(pose.lean, 0.0)
	assert_gt(pose.upper.y, 0.7)
	assert_eq(pose.down, 0.0)


func test_before_the_blow_it_leans_further_back_with_the_fists_behind_its_head() -> void:
	var raised: BodyPose = Slam.warned(Slam.RAISED_AT)
	var drawn: BodyPose = Slam.warned(Slam.DRAWN_AT)

	assert_lt(drawn.lean, raised.lean - 5.0)
	assert_lt(drawn.lower.z, -0.5, "the fists go back")


func test_as_the_blow_lands_it_is_bent_over_its_fists() -> void:
	var pose: BodyPose = Slam.warned(0.0)

	assert_eq(pose.down, 1.0)
	assert_gt(pose.lean, 60.0)
	assert_gt(pose.drop, 0.25)


func test_it_stays_down_until_point_eight_and_is_upright_at_one_point_three() -> void:
	var down: BodyPose = Slam.warned(0.0)
	for since: float in [0.0, 0.4, 0.8]:
		var pose: BodyPose = Slam.struck(since)
		assert_eq(pose.share, 1.0, "at %s" % since)
		assert_eq(pose.lean, down.lean, "at %s" % since)
	var slow: float = Slam.struck(0.9).share
	assert_gt(slow, 0.85, "slowly at first")
	assert_lt(Slam.struck(1.1).share, slow)
	assert_eq(Slam.struck(Monster.STILL).share, 0.0)


func test_a_stop_throws_the_arms_wide_from_wherever_they_were() -> void:
	var from: BodyPose = Slam.warned(0.5)

	var start: BodyPose = Slam.stopped(from, 0.0)
	assert_almost_eq(start.upper, from.upper, Vector3.ONE * 0.001)
	assert_almost_eq(start.share, from.share, 0.001)

	var thrown: BodyPose = Slam.stopped(from, 0.15)
	assert_eq(thrown.share, 1.0)
	assert_gt(thrown.upper.x, 0.8, "out to the side")
	assert_gt(thrown.upper.y, 0.0, "above the shoulders")
	assert_lt(thrown.head, -10.0, "the head goes back")
	assert_eq(Slam.stopped(from, 0.9).upper, thrown.upper, "held")
	assert_eq(Slam.stopped(from, Monster.REEL).share, 0.0, "upright as the reeling ends")
