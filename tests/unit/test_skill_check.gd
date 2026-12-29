extends GutTest

const SEED: int = 42
const CHECKS: int = 1000
const SKILLS: Array[int] = [0, 1, 10, 20, 25]


func test_a_one_is_a_critical_at_any_skill_value() -> void:
	for skill: int in SKILLS:
		_assert_outcome_for_face(1, skill, SkillCheck.Outcome.CRITICAL)


func test_a_twenty_is_a_fumble_at_any_skill_value() -> void:
	for skill: int in SKILLS:
		_assert_outcome_for_face(20, skill, SkillCheck.Outcome.FUMBLE)


func test_success_at_or_under_the_skill_value_and_failure_above_it() -> void:
	for face: int in range(2, 20):
		_assert_outcome_for_face(face, face, SkillCheck.Outcome.SUCCESS)
		_assert_outcome_for_face(face, face + 1, SkillCheck.Outcome.SUCCESS)
		_assert_outcome_for_face(face, face - 1, SkillCheck.Outcome.FAILURE)


func test_a_check_rolls_one_die() -> void:
	var dice: Dice = Dice.new(SEED)
	var twin: Dice = Dice.new(SEED)
	SkillCheck.roll(10, dice)
	twin.roll(20)
	assert_eq(dice.roll(20), twin.roll(20))


func test_worse_of_two_rolls_two_dice() -> void:
	var dice: Dice = Dice.new(SEED)
	var twin: Dice = Dice.new(SEED)
	SkillCheck.roll(10, dice, true)
	twin.roll(20)
	twin.roll(20)
	assert_eq(dice.roll(20), twin.roll(20))


func test_worse_of_two_lets_the_higher_die_decide() -> void:
	var dice: Dice = Dice.new(SEED)
	var twin: Dice = Dice.new(SEED)
	var fumbles_on_one_die: int = 0
	var criticals_on_both: int = 0
	var lone_ones: int = 0
	var wrong: int = 0
	# A critical needs 1 in 400, so the run is long enough to see several.
	for _i: int in CHECKS * 10:
		var outcome: SkillCheck.Outcome = SkillCheck.roll(10, dice, true)
		var first: int = twin.roll(20)
		var second: int = twin.roll(20)
		var higher: int = maxi(first, second)
		var expected: SkillCheck.Outcome = SkillCheck.Outcome.FAILURE
		if higher == 1:
			expected = SkillCheck.Outcome.CRITICAL
			criticals_on_both += 1
		elif higher == 20:
			expected = SkillCheck.Outcome.FUMBLE
			if first != second:
				fumbles_on_one_die += 1
		elif higher <= 10:
			expected = SkillCheck.Outcome.SUCCESS
		if mini(first, second) == 1 and higher > 1:
			lone_ones += 1
		if outcome != expected:
			wrong += 1
	assert_gt(fumbles_on_one_die, 0, "the run never rolled a single 20")
	assert_gt(criticals_on_both, 0, "the run never rolled two 1s")
	assert_gt(lone_ones, 0, "the run never rolled a single 1")
	assert_eq(wrong, 0)


## Checks every roll of [param face] in a seeded run. A second Dice with the same seed tells which
## face each check saw.
func _assert_outcome_for_face(face: int, skill: int, expected: SkillCheck.Outcome) -> void:
	var dice: Dice = Dice.new(SEED)
	var twin: Dice = Dice.new(SEED)
	var seen: int = 0
	var wrong: int = 0
	for _i: int in CHECKS:
		var outcome: SkillCheck.Outcome = SkillCheck.roll(skill, dice)
		if twin.roll(20) != face:
			continue
		seen += 1
		if outcome != expected:
			wrong += 1
	assert_gt(seen, 0, "the run never rolled a %d" % face)
	assert_eq(wrong, 0, "a %d against skill %d" % [face, skill])
