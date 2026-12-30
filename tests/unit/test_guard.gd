extends GutTest
## The timing of the held parry and the timed dodge.


func test_it_starts_down_and_goes_up_and_down_as_told() -> void:
	var guard: Guard = Guard.new()
	assert_eq(guard.state, Guard.State.DOWN)
	guard.raise()
	assert_eq(guard.state, Guard.State.PARRY)
	guard.lower()
	assert_eq(guard.state, Guard.State.DOWN)


func test_a_dodge_hops_and_then_is_spent() -> void:
	var guard: Guard = Guard.new()
	assert_true(guard.dodge())
	assert_eq(guard.state, Guard.State.HOP)
	guard.advance(0.29)
	assert_eq(guard.state, Guard.State.HOP)
	guard.advance(0.01)
	assert_eq(guard.state, Guard.State.SPENT)
	guard.advance(0.34)
	assert_eq(guard.state, Guard.State.SPENT)
	guard.advance(0.01)
	assert_eq(guard.state, Guard.State.DOWN)


## Eighteen ticks of a sixtieth are 0.3 seconds, whatever the last decimals say.
func test_the_hop_lasts_eighteen_ticks() -> void:
	var guard: Guard = Guard.new()
	guard.dodge()
	for tick: int in 17:
		guard.advance(1.0 / 60.0)
	assert_eq(guard.state, Guard.State.HOP)
	guard.advance(1.0 / 60.0)
	assert_eq(guard.state, Guard.State.SPENT)


func test_a_dodge_drops_the_parry_and_neither_starts_while_hopping_or_spent() -> void:
	var guard: Guard = Guard.new()
	guard.raise()
	assert_true(guard.dodge())
	guard.raise()
	assert_false(guard.dodge())
	assert_eq(guard.state, Guard.State.HOP)
	guard.lower()
	assert_eq(guard.state, Guard.State.HOP)
	guard.advance(0.31)
	guard.raise()
	assert_false(guard.dodge())
	assert_eq(guard.state, Guard.State.SPENT)


func test_reset_is_down_at_once() -> void:
	var guard: Guard = Guard.new()
	guard.dodge()
	guard.reset()
	assert_eq(guard.state, Guard.State.DOWN)
