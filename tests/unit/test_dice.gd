extends GutTest


func test_roll_stays_within_the_die() -> void:
	var dice: Dice = Dice.new(1)
	for _i: int in 1000:
		var result: int = dice.roll(20)
		assert_between(result, 1, 20)


func test_same_seed_gives_same_rolls() -> void:
	var first: Dice = Dice.new(42)
	var second: Dice = Dice.new(42)
	for _i: int in 100:
		assert_eq(first.roll(20), second.roll(20))


func test_different_seeds_give_different_sequences() -> void:
	var first: Dice = Dice.new(1)
	var second: Dice = Dice.new(2)
	var differing: int = 0
	for _i: int in 100:
		if first.roll(20) != second.roll(20):
			differing += 1
	assert_gt(differing, 0)


func test_roll_sum_stays_within_its_range() -> void:
	var dice: Dice = Dice.new(7)
	for _i: int in 1000:
		var result: int = dice.roll_sum(2, 8)
		assert_between(result, 2, 16)


func test_roll_sum_of_no_dice_is_zero() -> void:
	var dice: Dice = Dice.new(7)
	assert_eq(dice.roll_sum(0, 8), 0)
