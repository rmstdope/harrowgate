extends GutTest

const SKILL_VALUE: int = 10


func test_a_condition_makes_its_attributes_skills_take_the_worse_of_two() -> void:
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		var combatant: Combatant = _combatant()
		combatant.gain_condition(attribute)
		for based_on: Combatant.Attribute in Combatant.Attribute.values():
			var dice: Dice = Dice.new(_seed_rolling(2, 19))
			var twin: Dice = Dice.new(_seed_rolling(2, 19))
			var roll: SkillRoll = SkillRoll.roll(combatant, _skill(based_on), dice)
			var worse: bool = based_on == attribute
			var what: String = "condition %d, skill of %d" % [attribute, based_on]
			assert_eq(roll.face, 19 if worse else 2, what)
			assert_eq(
				roll.outcome,
				SkillCheck.Outcome.FAILURE if worse else SkillCheck.Outcome.SUCCESS,
				what
			)
			twin.roll(20)
			if worse:
				twin.roll(20)
			assert_eq(dice.roll(20), twin.roll(20), what)


func test_exerting_rerolls_a_failure_once_and_gives_the_condition() -> void:
	# A second failure shows there is no third roll; a success shows the re-roll decides.
	for faces: Array in [[19, 2], [19, 18], [20, 1], [19, 20]]:
		var combatant: Combatant = _combatant()
		var rng_seed: int = _seed_rolling(faces[0], faces[1])
		var dice: Dice = Dice.new(rng_seed)
		var roll: SkillRoll = SkillRoll.roll(
			combatant, _skill(Combatant.Attribute.AGILITY), dice, Combatant.Attribute.AGILITY
		)
		assert_true(roll.exerted)
		assert_eq(roll.face, faces[1])
		assert_eq(roll.outcome, SkillCheck.outcome_of(faces[1], SKILL_VALUE))
		assert_true(combatant.has_condition(Combatant.Attribute.AGILITY))
		var twin: Dice = Dice.new(rng_seed)
		twin.roll(20)
		twin.roll(20)
		assert_eq(
			dice.roll(20), twin.roll(20), "the condition it gives does not burden the re-roll"
		)


func test_a_success_is_not_rerolled_and_costs_nothing() -> void:
	for face: int in [1, 2, SKILL_VALUE]:
		var combatant: Combatant = _combatant()
		var roll: SkillRoll = SkillRoll.roll(
			combatant,
			_skill(Combatant.Attribute.AGILITY),
			Dice.new(_seed_rolling(face)),
			Combatant.Attribute.STRENGTH
		)
		assert_false(roll.exerted)
		assert_eq(roll.face, face)
		assert_false(combatant.has_condition(Combatant.Attribute.STRENGTH))


func test_a_failure_stands_when_the_combatant_is_not_exerting() -> void:
	var combatant: Combatant = _combatant()
	var roll: SkillRoll = SkillRoll.roll(
		combatant, _skill(Combatant.Attribute.AGILITY), Dice.new(_seed_rolling(19, 2))
	)
	assert_false(roll.exerted)
	assert_eq(roll.face, 19)
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		assert_false(combatant.has_condition(attribute))


func test_a_reroll_takes_the_worse_of_two_under_a_condition_already_held() -> void:
	var combatant: Combatant = _combatant()
	combatant.gain_condition(Combatant.Attribute.AGILITY)
	var rng_seed: int = _seed_rolling(19)
	var dice: Dice = Dice.new(rng_seed)
	var roll: SkillRoll = SkillRoll.roll(
		combatant, _skill(Combatant.Attribute.AGILITY), dice, Combatant.Attribute.STRENGTH
	)
	var twin: Dice = Dice.new(rng_seed)
	twin.roll(20)
	twin.roll(20)
	var reroll: int = maxi(twin.roll(20), twin.roll(20))
	assert_true(roll.exerted)
	assert_eq(roll.face, reroll)
	assert_eq(dice.roll(20), twin.roll(20))


func test_with_all_six_conditions_there_is_no_reroll() -> void:
	var combatant: Combatant = _combatant()
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		combatant.gain_condition(attribute)
	var rng_seed: int = _seed_rolling(19)
	var dice: Dice = Dice.new(rng_seed)
	var roll: SkillRoll = SkillRoll.roll(
		combatant, _skill(Combatant.Attribute.AGILITY), dice, Combatant.Attribute.AGILITY
	)
	assert_false(roll.exerted)
	var twin: Dice = Dice.new(rng_seed)
	twin.roll(20)
	twin.roll(20)
	assert_eq(dice.roll(20), twin.roll(20))


## The first seed whose first d20 shows [param first], and whose second shows [param second]
## unless that is 0.
func _seed_rolling(first: int, second: int = 0) -> int:
	for rng_seed: int in 100000:
		var dice: Dice = Dice.new(rng_seed)
		if dice.roll(20) == first and (second == 0 or dice.roll(20) == second):
			return rng_seed
	fail_test("no seed rolls %d then %d" % [first, second])
	return 0


func _skill(attribute: Combatant.Attribute) -> StringName:
	return StringName("placeholder_skill_%d" % attribute)


## One skill for each attribute, all of the same value.
func _combatant() -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	var skills: Dictionary[StringName, Skill] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
		skills[_skill(attribute)] = Skill.new(attribute, SKILL_VALUE)
	return Combatant.new(
		10, 0, attributes, skills, Weapon.new(_skill(attributes.keys()[0]), 1, 6, 1)
	)
