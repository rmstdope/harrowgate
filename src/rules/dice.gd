class_name Dice
extends RefCounted
## The rules core's only source of randomness.
##
## Every roll in the rules core goes through a Dice that was created from a seed, so that the
## same seed and the same sequence of calls always give the same results.

var _rng: RandomNumberGenerator


func _init(rng_seed: int) -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = rng_seed


## Rolls one die with the given number of sides and returns 1 to [param sides].
func roll(sides: int) -> int:
	assert(sides >= 1, "A die needs at least one side.")
	return _rng.randi_range(1, sides)


## Rolls [param count] dice with [param sides] sides and returns their sum.
func roll_sum(count: int, sides: int) -> int:
	var total: int = 0
	for _i: int in count:
		total += roll(sides)
	return total
