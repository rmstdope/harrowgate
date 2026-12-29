extends GutTest

const SCHOOL: StringName = &"placeholder_school"
const SKILL: int = 10
const WILLPOWER: int = 11
const COST: int = 3
const DICE_COUNT: int = 2
const DICE_SIDES: int = 6
const ARMOUR: int = 1
const HIT_POINTS: int = 40


func test_a_success_costs_willpower_and_deals_the_spells_dice_less_armour() -> void:
	for face: int in [2, SKILL]:
		var rng_seed: int = _seed_rolling(face)
		var caster: Combatant = _combatant()
		var target: Combatant = _combatant()
		var casting: Casting = Casting.roll(
			caster, _spell(), target, _mishaps(), Dice.new(rng_seed)
		)
		var damage: int = _damage_after_the_d20(rng_seed, DICE_COUNT)
		assert_eq(casting.face, face)
		assert_eq(casting.outcome, SkillCheck.Outcome.SUCCESS)
		assert_false(casting.exerted)
		assert_eq(caster.willpower_points, WILLPOWER - COST)
		assert_eq(target.willpower_points, WILLPOWER)
		assert_eq(casting.damage_rolled(), damage)
		assert_eq(casting.damage_taken(), 0, "nothing is taken before the hit is applied")
		assert_eq(target.hit_points, HIT_POINTS)
		assert_eq(casting.hit.apply(), damage - ARMOUR)
		assert_eq(casting.damage_taken(), damage - ARMOUR)
		assert_eq(target.hit_points, HIT_POINTS - damage + ARMOUR)


func test_a_hit_can_be_defended_only_if_the_spell_says_so() -> void:
	for defendable: bool in [true, false]:
		var casting: Casting = Casting.roll(
			_combatant(), _spell(defendable), _combatant(), _mishaps(), Dice.new(_seed_rolling(2))
		)
		assert_eq(casting.hit.can_be_defended, defendable)


func test_a_failure_or_a_fumble_costs_willpower_and_makes_no_hit() -> void:
	var expected: Dictionary[int, SkillCheck.Outcome] = {
		SKILL + 1: SkillCheck.Outcome.FAILURE,
		19: SkillCheck.Outcome.FAILURE,
		20: SkillCheck.Outcome.FUMBLE,
	}
	for face: int in expected:
		var rng_seed: int = _seed_rolling(face)
		var dice: Dice = Dice.new(rng_seed)
		var caster: Combatant = _combatant()
		var target: Combatant = _combatant()
		var casting: Casting = Casting.roll(caster, _spell(), target, _mishaps(), dice)
		assert_eq(casting.outcome, expected[face])
		assert_eq(caster.willpower_points, WILLPOWER - COST)
		assert_null(casting.hit)
		assert_eq(casting.damage_rolled(), 0)
		assert_eq(casting.damage_taken(), 0)
		assert_eq(target.hit_points, HIT_POINTS)
		if casting.outcome == SkillCheck.Outcome.FAILURE:
			var twin: Dice = Dice.new(rng_seed)
			twin.roll(20)
			assert_eq(dice.roll(20), twin.roll(20), "a failure rolls only the d20")


func test_a_critical_rolls_the_dice_twice_costs_nothing_and_cannot_be_defended() -> void:
	for defendable: bool in [true, false]:
		var rng_seed: int = _seed_rolling(1)
		var dice: Dice = Dice.new(rng_seed)
		var caster: Combatant = _combatant()
		var casting: Casting = Casting.roll(
			caster, _spell(defendable), _combatant(), _mishaps(), dice
		)
		assert_eq(casting.outcome, SkillCheck.Outcome.CRITICAL)
		assert_eq(caster.willpower_points, WILLPOWER)
		assert_false(casting.hit.can_be_defended)
		assert_eq(casting.damage_rolled(), _damage_after_the_d20(rng_seed, DICE_COUNT * 2))
		var twin: Dice = Dice.new(rng_seed)
		twin.roll(20)
		twin.roll_sum(DICE_COUNT * 2, DICE_SIDES)
		assert_eq(dice.roll(20), twin.roll(20), "a critical rolls every die, not one set doubled")


func test_a_caster_with_just_enough_willpower_can_cast() -> void:
	# A success spends the last points; a critical keeps them.
	for face: int in [1, 2]:
		var caster: Combatant = _combatant()
		caster.spend_willpower(WILLPOWER - COST)
		var casting: Casting = Casting.roll(
			caster, _spell(), _combatant(), _mishaps(), Dice.new(_seed_rolling(face))
		)
		assert_not_null(casting.hit)
		assert_eq(caster.willpower_points, COST if face == 1 else 0)


func test_a_caster_with_too_little_willpower_cannot_cast_and_loses_nothing() -> void:
	# A critical would cost nothing, but the willpower is needed to begin the casting.
	for face: int in [1, 2, 19]:
		var rng_seed: int = _seed_rolling(face)
		var dice: Dice = Dice.new(rng_seed)
		var caster: Combatant = _combatant()
		caster.spend_willpower(WILLPOWER - COST + 1)
		var casting: Casting = Casting.roll(
			caster, _spell(), _combatant(), _mishaps(), dice, Combatant.Attribute.STRENGTH
		)
		assert_null(casting)
		assert_eq(caster.willpower_points, COST - 1)
		assert_false(caster.has_condition(Combatant.Attribute.STRENGTH))
		assert_eq(dice.roll(20), Dice.new(rng_seed).roll(20), "a refusal rolls nothing")
		assert_eq(caster.check_for_improvement(Dice.new(1)).size(), 0, "no skill was rolled")


func test_an_exerted_reroll_gives_a_condition_and_costs_no_more_willpower() -> void:
	for second: int in [2, 19]:
		var caster: Combatant = _combatant()
		var casting: Casting = Casting.roll(
			caster,
			_spell(),
			_combatant(),
			_mishaps(),
			Dice.new(_seed_rolling(19, second)),
			Combatant.Attribute.STRENGTH
		)
		assert_true(casting.exerted)
		assert_eq(casting.face, second)
		assert_true(caster.has_condition(Combatant.Attribute.STRENGTH))
		assert_eq(caster.willpower_points, WILLPOWER - COST)


func test_a_reroll_that_is_a_critical_costs_no_willpower() -> void:
	var caster: Combatant = _combatant()
	var casting: Casting = Casting.roll(
		caster,
		_spell(),
		_combatant(),
		_mishaps(),
		Dice.new(_seed_rolling(19, 1)),
		Combatant.Attribute.STRENGTH
	)
	assert_eq(casting.outcome, SkillCheck.Outcome.CRITICAL)
	assert_false(casting.hit.can_be_defended)
	assert_eq(caster.willpower_points, WILLPOWER)
	assert_true(caster.has_condition(Combatant.Attribute.STRENGTH))


func test_the_casters_condition_worsens_the_school_skill() -> void:
	var caster: Combatant = _combatant()
	caster.gain_condition(Combatant.Attribute.INTELLIGENCE)
	var casting: Casting = Casting.roll(
		caster, _spell(), _combatant(), _mishaps(), Dice.new(_seed_rolling(2, 19))
	)
	assert_eq(casting.face, 19)
	assert_null(casting.hit)


func test_each_level_costs_more_and_adds_one_die() -> void:
	for level: int in [1, 2, 3]:
		for face: int in [2, SKILL + 1, 20]:
			var rng_seed: int = _seed_rolling(face)
			var caster: Combatant = _combatant()
			var casting: Casting = _cast_at(level, caster, Dice.new(rng_seed))
			assert_eq(caster.willpower_points, WILLPOWER - COST * level)
			var dice_count: int = DICE_COUNT + level - 1
			var damage: int = _damage_after_the_d20(rng_seed, dice_count) if face == 2 else 0
			assert_eq(casting.damage_rolled(), damage, "level %d, face %d" % [level, face])


func test_a_critical_at_any_level_doubles_every_die_and_costs_nothing() -> void:
	for level: int in [1, 2, 3]:
		var rng_seed: int = _seed_rolling(1)
		var dice: Dice = Dice.new(rng_seed)
		var caster: Combatant = _combatant()
		var casting: Casting = _cast_at(level, caster, dice)
		var dice_count: int = (DICE_COUNT + level - 1) * 2
		assert_eq(caster.willpower_points, WILLPOWER)
		assert_eq(casting.damage_rolled(), _damage_after_the_d20(rng_seed, dice_count))
		var twin: Dice = Dice.new(rng_seed)
		twin.roll(20)
		twin.roll_sum(dice_count, DICE_SIDES)
		assert_eq(dice.roll(20), twin.roll(20), "level %d rolls every die" % level)


func test_a_level_the_caster_cannot_pay_for_in_full_is_refused() -> void:
	for level: int in [2, 3]:
		# A critical would cost nothing, but the whole cost is needed to begin.
		for face: int in [1, 2]:
			var caster: Combatant = _combatant()
			caster.spend_willpower(WILLPOWER - COST * level + 1)
			_assert_refused(level, caster, _seed_rolling(face))


func test_a_level_outside_one_to_three_is_refused() -> void:
	# Enough willpower for four levels, so only the level can be what refuses it.
	for level: int in [-1, 0, 4]:
		var caster: Combatant = _combatant(COST * 4)
		_assert_refused(level, caster, _seed_rolling(2))


func test_the_highest_level_can_be_paid_with_the_last_points() -> void:
	var caster: Combatant = _combatant()
	caster.spend_willpower(WILLPOWER - COST * 3)
	assert_not_null(_cast_at(3, caster, Dice.new(_seed_rolling(2))))
	assert_eq(caster.willpower_points, 0)


func test_an_exerted_reroll_of_a_stronger_casting_pays_its_level_once() -> void:
	var caster: Combatant = _combatant()
	var rng_seed: int = _seed_rolling(19, 2)
	var casting: Casting = _cast_at(2, caster, Dice.new(rng_seed), Combatant.Attribute.STRENGTH)
	var dice: Dice = Dice.new(rng_seed)
	dice.roll(20)
	dice.roll(20)
	assert_true(casting.exerted)
	assert_eq(casting.damage_rolled(), dice.roll_sum(DICE_COUNT + 1, DICE_SIDES))
	assert_eq(caster.willpower_points, WILLPOWER - COST * 2)


func test_a_fumble_applies_a_mishap_and_reports_it() -> void:
	var rng_seed: int = _seed_rolling(20)
	var caster: Combatant = _combatant()
	var casting: Casting = Casting.roll(
		caster, _spell(), _combatant(), _mishaps(), Dice.new(rng_seed)
	)
	var twin: Dice = Dice.new(rng_seed)
	twin.roll(20)
	var expected: Mishap = _mishaps().strike(_combatant(), _spell(), twin)
	assert_eq(casting.mishap.kind, expected.kind)
	assert_eq(casting.mishap.damage_taken, expected.damage_taken)
	assert_eq(casting.mishap.condition, expected.condition)
	assert_eq(caster.hit_points, HIT_POINTS - expected.damage_taken)


func test_no_other_outcome_causes_a_mishap() -> void:
	for face: int in [1, 2, SKILL + 1, 19]:
		var caster: Combatant = _combatant()
		var casting: Casting = Casting.roll(
			caster, _spell(), _combatant(), _mishaps(), Dice.new(_seed_rolling(face))
		)
		assert_null(casting.mishap)
		assert_eq(caster.hit_points, HIT_POINTS)


func test_a_fumble_rerolled_by_exerting_causes_no_mishap() -> void:
	for second: int in [2, 19]:
		var caster: Combatant = _combatant()
		var casting: Casting = Casting.roll(
			caster,
			_spell(),
			_combatant(),
			_mishaps(),
			Dice.new(_seed_rolling(20, second)),
			Combatant.Attribute.STRENGTH
		)
		assert_null(casting.mishap)
		assert_eq(caster.hit_points, HIT_POINTS)
		assert_eq(_conditions_of(caster), 1, "only the exert condition")


func test_a_rerolled_fumble_causes_one_mishap_after_the_exert_condition() -> void:
	for first: int in [19, 20]:
		var caster: Combatant = _combatant()
		var casting: Casting = Casting.roll(
			caster,
			_spell(),
			_combatant(),
			MishapTable.new([Mishap.Kind.CONDITION]),
			Dice.new(_seed_rolling(first, 20)),
			Combatant.Attribute.STRENGTH
		)
		assert_eq(casting.outcome, SkillCheck.Outcome.FUMBLE)
		assert_ne(casting.mishap.condition, int(Combatant.Attribute.STRENGTH))
		assert_true(caster.has_condition(casting.mishap.condition as Combatant.Attribute))
		assert_eq(_conditions_of(caster), 2, "the exert condition and one mishap")


func test_a_mishap_of_a_stronger_casting_rolls_only_the_spells_own_dice() -> void:
	for level: int in [1, 2, 3]:
		var rng_seed: int = _seed_rolling(20)
		var casting: Casting = Casting.roll(
			_combatant(),
			_spell(),
			_combatant(),
			MishapTable.new([Mishap.Kind.SPELL_DAMAGE]),
			Dice.new(rng_seed),
			SkillRoll.NOT_EXERTING,
			level
		)
		var dice: Dice = Dice.new(rng_seed)
		dice.roll(20)
		dice.roll(1)
		assert_eq(casting.mishap.damage_rolled, dice.roll_sum(DICE_COUNT, DICE_SIDES))


func _cast_at(
	level: int, caster: Combatant, dice: Dice, exert_condition: int = SkillRoll.NOT_EXERTING
) -> Casting:
	return Casting.roll(caster, _spell(), _combatant(), _mishaps(), dice, exert_condition, level)


func _assert_refused(level: int, caster: Combatant, rng_seed: int) -> void:
	var points: int = caster.willpower_points
	var dice: Dice = Dice.new(rng_seed)
	assert_null(_cast_at(level, caster, dice, Combatant.Attribute.STRENGTH), "level %d" % level)
	assert_eq(caster.willpower_points, points)
	assert_false(caster.has_condition(Combatant.Attribute.STRENGTH))
	assert_eq(dice.roll(20), Dice.new(rng_seed).roll(20), "a refusal rolls nothing")
	assert_eq(caster.check_for_improvement(Dice.new(1)).size(), 0, "no skill was rolled")


## The first seed whose first d20 shows [param first], and whose second shows [param second]
## unless that is 0.
func _seed_rolling(first: int, second: int = 0) -> int:
	for rng_seed: int in 100000:
		var dice: Dice = Dice.new(rng_seed)
		if dice.roll(20) == first and (second == 0 or dice.roll(20) == second):
			return rng_seed
	fail_test("no seed rolls %d then %d" % [first, second])
	return 0


func _damage_after_the_d20(rng_seed: int, dice_count: int) -> int:
	var dice: Dice = Dice.new(rng_seed)
	dice.roll(20)
	return dice.roll_sum(dice_count, DICE_SIDES)


func _spell(defendable: bool = true) -> Spell:
	return Spell.new(SCHOOL, COST, DICE_COUNT, DICE_SIDES, defendable)


func _conditions_of(combatant: Combatant) -> int:
	var held: Array = Combatant.Attribute.values().filter(combatant.has_condition)
	return held.size()


func _mishaps() -> MishapTable:
	return MishapTable.new([Mishap.Kind.SPELL_DAMAGE, Mishap.Kind.CONDITION])


func _combatant(willpower: int = WILLPOWER) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	attributes[Combatant.Attribute.WILLPOWER] = willpower
	return Combatant.new(
		HIT_POINTS,
		ARMOUR,
		attributes,
		{SCHOOL: Skill.new(Combatant.Attribute.INTELLIGENCE, SKILL)},
		Weapon.new(&"placeholder_swords", 1, 6, 12)
	)
