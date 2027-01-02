extends GutTest
## The rock of the upper body when the parry stops a blow [hg-rve]: sudden, and then eased back.

const STEP: float = 1.0 / 60.0

var recoil: Recoil


func before_each() -> void:
	recoil = Recoil.new()


func _run(seconds: float) -> void:
	for step: int in roundi(seconds / 0.005):
		recoil.advance(0.005)


func test_untouched_it_is_still() -> void:
	assert_eq(recoil.amount(), 0.0)
	assert_eq(recoil.away(), Vector3.ZERO)
	assert_eq(recoil.turn(), 0.0)


func test_from_the_front_it_goes_straight_back() -> void:
	recoil.strike(0.0)
	_run(0.05)

	assert_almost_eq(recoil.amount(), 1.0, 0.001)
	# The front is -Z, so away from it is +Z.
	assert_almost_eq(recoil.away(), Vector3.BACK, Vector3.ONE * 0.001)
	assert_almost_eq(recoil.turn(), 0.0, 0.001)


## A blow from the right sends it left, and turns it a little over half of the way towards the blow.
## A turn to the right is a negative one about the up axis.
func test_from_the_side_it_goes_away_and_turns_towards_it() -> void:
	recoil.strike(90.0)
	_run(0.05)

	assert_almost_eq(recoil.away(), Vector3.LEFT, Vector3.ONE * 0.001)
	assert_almost_eq(rad_to_deg(recoil.turn()), -90.0 * Recoil.TURN_SHARE, 0.01)
	assert_between(Recoil.TURN_SHARE, 0.5, 0.65)


func test_it_is_back_at_once_and_eases_out_by_0_35_seconds() -> void:
	recoil.strike(0.0)
	assert_lt(recoil.amount(), 0.1)
	_run(0.04)
	assert_almost_eq(recoil.amount(), 1.0, 0.001)
	_run(0.14)
	assert_between(recoil.amount(), 0.2, 0.9)
	_run(0.18)
	assert_eq(recoil.amount(), 0.0)
	assert_eq(recoil.away(), Vector3.ZERO)


func test_struck_again_it_goes_from_where_it_is_without_a_jump() -> void:
	recoil.strike(90.0)
	_run(0.2)
	var away: Vector3 = recoil.away()
	var amount: float = recoil.amount()
	var turn: float = recoil.turn()

	recoil.strike(-90.0)

	assert_almost_eq(recoil.away(), away, Vector3.ONE * 0.001)
	assert_almost_eq(recoil.amount(), amount, 0.001)
	assert_almost_eq(recoil.turn(), turn, 0.001)
	_run(0.05)
	assert_almost_eq(recoil.away(), Vector3.RIGHT, Vector3.ONE * 0.001)


func test_two_at_once_are_one_rocking() -> void:
	recoil.strike(0.0)
	recoil.strike(0.0)
	_run(0.05)
	assert_almost_eq(recoil.amount(), 1.0, 0.001)


func test_reset_it_is_still() -> void:
	recoil.strike(30.0)
	_run(0.05)
	recoil.reset()
	assert_eq(recoil.amount(), 0.0)


func test_giving_way_to_a_jolt_it_goes_from_where_it_is_to_nothing_as_the_jolt_comes_out() -> void:
	recoil.strike(90.0)
	_run(0.05)

	recoil.give_way()

	assert_almost_eq(recoil.amount(), 1.0, 0.001, "no jump")
	_run(0.02)
	assert_almost_eq(recoil.amount(), 1.0 - sin(PI / 4.0), 0.001)
	_run(0.02)
	assert_eq(recoil.amount(), 0.0)
	assert_eq(recoil.turn(), 0.0)
	recoil.strike(0.0)
	_run(0.05)
	assert_almost_eq(recoil.amount(), 1.0, 0.001, "and rocks again")
