extends GutTest
## The timing of the main attack: wind-up, strike, recovery, and the long hold of a fumble [D63].

const TICK: float = 0.01

var swing: Swing


func before_each() -> void:
	swing = Swing.new()


func test_it_starts_ready_and_stays_so_with_attack_let_go() -> void:
	assert_false(swing.advance(1.0, false))
	assert_eq(swing.state, Swing.State.READY)
	assert_false(swing.is_busy())


func test_a_single_press_makes_one_strike_after_the_windup() -> void:
	assert_false(swing.advance(TICK, true))
	assert_eq(swing.state, Swing.State.WINDUP)
	assert_true(swing.is_busy())
	# Let go during the wind-up: the strike still comes.
	assert_eq(_strikes_in(0.11), 0)
	assert_eq(_strikes_in(0.02), 1)
	assert_eq(swing.state, Swing.State.RECOVERY)
	assert_eq(_strikes_in(1.0), 0)
	assert_eq(swing.state, Swing.State.READY)


func test_the_recovery_takes_twenty_eight_hundredths() -> void:
	swing.advance(TICK, true)
	_strikes_in(0.125)
	_strikes_in(0.27)
	assert_true(swing.is_busy())
	_strikes_in(0.02)
	assert_false(swing.is_busy())


func test_holding_strikes_again_and_again() -> void:
	# Each round is 0.4 seconds, and the first strike comes after 0.12.
	assert_eq(_strikes_in(2.05, true), 5)


func test_a_fumble_holds_for_one_point_two_seconds_and_then_a_held_attack_goes_on() -> void:
	swing.advance(TICK, true)
	_strikes_in(0.125)
	swing.fumble()
	assert_eq(swing.state, Swing.State.FUMBLE)
	assert_eq(swing.since_strike, INF, "nothing was swept")
	assert_eq(_strikes_in(1.19, true), 0)
	assert_eq(swing.state, Swing.State.FUMBLE)
	_strikes_in(0.02, true)
	assert_eq(swing.state, Swing.State.WINDUP)


func test_it_counts_the_time_since_the_strike_and_the_share_of_the_windup() -> void:
	assert_eq(swing.since_strike, INF)
	swing.advance(TICK, true)
	swing.advance(0.06, false)
	assert_almost_eq(swing.windup_share(), 0.5, 0.001)
	swing.advance(0.07, false)
	assert_eq(swing.since_strike, 0.0)
	swing.advance(0.1, false)
	assert_almost_eq(swing.since_strike, 0.1, 0.001)


## Runs [param seconds] in small steps and counts the strikes.
func _strikes_in(seconds: float, held: bool = false) -> int:
	var strikes: int = 0
	for step: int in roundi(seconds / 0.005):
		if swing.advance(0.005, held):
			strikes += 1
	return strikes


func test_the_recovery_can_be_cut_short_and_nothing_else_can() -> void:
	var swing: Swing = Swing.new()
	swing.advance(0.0, true)
	swing.cut_recovery()
	assert_eq(swing.state, Swing.State.WINDUP)
	swing.advance(Swing.WINDUP, false)
	swing.cut_recovery()
	assert_eq(swing.state, Swing.State.READY)
	assert_eq(swing.since_strike, 0.0, "the trail goes on fading")
	swing.fumble()
	swing.cut_recovery()
	assert_eq(swing.state, Swing.State.FUMBLE)


func test_the_sweep_lasts_a_tenth_from_the_strike() -> void:
	assert_false(swing.is_sweeping())
	swing.advance(TICK, true)
	assert_false(swing.is_sweeping(), "winding up")
	swing.advance(Swing.WINDUP, false)
	assert_true(swing.is_sweeping())
	for tick: int in 5:
		swing.advance(1.0 / 60.0, false)
	assert_true(swing.is_sweeping())
	swing.advance(1.0 / 60.0, false)
	assert_false(swing.is_sweeping(), "six ticks add up to the tenth")


func test_a_fumble_sweeps_nothing() -> void:
	swing.advance(TICK, true)
	swing.advance(Swing.WINDUP, false)
	swing.fumble()
	assert_false(swing.is_sweeping())
