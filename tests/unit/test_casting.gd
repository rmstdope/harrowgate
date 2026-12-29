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
		var casting: Casting = Casting.roll(caster, _spell(), target, Dice.new(rng_seed))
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
			_combatant(), _spell(defendable), _combatant(), Dice.new(_seed_rolling(2))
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
		var casting: Casting = Casting.roll(caster, _spell(), target, dice)
		assert_eq(casting.outcome, expected[face])
		assert_eq(caster.willpower_points, WILLPOWER - COST)
		assert_null(casting.hit)
		assert_eq(casting.damage_rolled(), 0)
		assert_eq(casting.damage_taken(), 0)
		assert_eq(target.hit_points, HIT_POINTS)
		var twin: Dice = Dice.new(rng_seed)
		twin.roll(20)
		assert_eq(dice.roll(20), twin.roll(20), "a failure rolls only the d20")


func test_a_critical_rolls_the_dice_twice_costs_nothing_and_cannot_be_defended() -> void:
	for defendable: bool in [true, false]:
		var rng_seed: int = _seed_rolling(1)
		var dice: Dice = Dice.new(rng_seed)
		var caster: Combatant = _combatant()
		var casting: Casting = Casting.roll(caster, _spell(defendable), _combatant(), dice)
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
			caster, _spell(), _combatant(), Dice.new(_seed_rolling(face))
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
			caster, _spell(), _combatant(), dice, Combatant.Attribute.STRENGTH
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
		caster, _spell(), _combatant(), Dice.new(_seed_rolling(19, 1)), Combatant.Attribute.STRENGTH
	)
	assert_eq(casting.outcome, SkillCheck.Outcome.CRITICAL)
	assert_false(casting.hit.can_be_defended)
	assert_eq(caster.willpower_points, WILLPOWER)
	assert_true(caster.has_condition(Combatant.Attribute.STRENGTH))


func test_the_casters_condition_worsens_the_school_skill() -> void:
	var caster: Combatant = _combatant()
	caster.gain_condition(Combatant.Attribute.INTELLIGENCE)
	var casting: Casting = Casting.roll(
		caster, _spell(), _combatant(), Dice.new(_seed_rolling(2, 19))
	)
	assert_eq(casting.face, 19)
	assert_null(casting.hit)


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


func _combatant() -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	attributes[Combatant.Attribute.WILLPOWER] = WILLPOWER
	return Combatant.new(
		HIT_POINTS,
		ARMOUR,
		attributes,
		{SCHOOL: Skill.new(Combatant.Attribute.INTELLIGENCE, SKILL)},
		Weapon.new(&"placeholder_swords", 1, 6, 12)
	)
