extends GutTest

const SWORDS: StringName = &"placeholder_swords"
const SKILL: int = 10
const DICE_COUNT: int = 2
const DICE_SIDES: int = 6
const ARMOUR: int = 1
const HIT_POINTS: int = 40
## The target's own weapon and skill, which an attack on it must not use.
const AXES: StringName = &"placeholder_axes"


func test_a_success_deals_the_weapons_dice_less_armour() -> void:
	for face: int in [2, SKILL]:
		var rng_seed: int = _seed_rolling(face)
		var target: Combatant = _target()
		var attack: Attack = Attack.roll(_combatant(), target, Dice.new(rng_seed))
		var damage: int = _damage_after_the_d20(rng_seed, DICE_COUNT)
		assert_eq(attack.face, face)
		assert_eq(attack.outcome, SkillCheck.Outcome.SUCCESS)
		assert_true(attack.hit.can_be_defended)
		assert_eq(attack.damage_rolled(), damage)
		assert_eq(attack.damage_taken(), 0, "nothing is taken before the hit is applied")
		assert_eq(target.hit_points, HIT_POINTS)
		assert_eq(attack.hit.apply(), damage - ARMOUR)
		assert_eq(attack.damage_taken(), damage - ARMOUR)
		assert_eq(target.hit_points, HIT_POINTS - damage + ARMOUR)


func test_a_critical_rolls_the_dice_twice_and_cannot_be_defended() -> void:
	var rng_seed: int = _seed_rolling(1)
	var target: Combatant = _target()
	var dice: Dice = Dice.new(rng_seed)
	var attack: Attack = Attack.roll(_combatant(), target, dice)
	var damage: int = _damage_after_the_d20(rng_seed, DICE_COUNT * 2)
	var twin: Dice = Dice.new(rng_seed)
	twin.roll(20)
	twin.roll_sum(DICE_COUNT * 2, DICE_SIDES)
	assert_eq(dice.roll(20), twin.roll(20), "a critical rolls every die, not one set doubled")
	assert_eq(attack.face, 1)
	assert_eq(attack.outcome, SkillCheck.Outcome.CRITICAL)
	assert_false(attack.hit.can_be_defended)
	assert_eq(attack.damage_rolled(), damage)
	attack.hit.apply()
	assert_eq(attack.damage_taken(), damage - ARMOUR)
	assert_eq(target.hit_points, HIT_POINTS - damage + ARMOUR)


func test_a_failure_deals_nothing() -> void:
	for face: int in [SKILL + 1, 19]:
		_assert_a_miss(face, SkillCheck.Outcome.FAILURE)


func test_a_fumble_deals_nothing_and_is_reported() -> void:
	_assert_a_miss(20, SkillCheck.Outcome.FUMBLE)


func test_a_hit_is_applied_only_once() -> void:
	var target: Combatant = _target()
	var hit: Hit = Hit.new(target, 5, true)
	assert_eq(hit.apply(), 5 - ARMOUR)
	assert_eq(hit.apply(), 5 - ARMOUR)
	assert_eq(target.hit_points, HIT_POINTS - 5 + ARMOUR)


func _assert_a_miss(face: int, outcome: SkillCheck.Outcome) -> void:
	var rng_seed: int = _seed_rolling(face)
	var dice: Dice = Dice.new(rng_seed)
	var twin: Dice = Dice.new(rng_seed)
	var target: Combatant = _target()
	var attack: Attack = Attack.roll(_combatant(), target, dice)
	twin.roll(20)
	assert_eq(attack.face, face)
	assert_eq(attack.outcome, outcome)
	assert_null(attack.hit)
	assert_eq(attack.damage_rolled(), 0)
	assert_eq(attack.damage_taken(), 0)
	assert_eq(target.hit_points, HIT_POINTS)
	assert_eq(dice.roll(20), twin.roll(20), "a miss rolls only the d20")


func test_an_exerted_attack_is_rerolled_by_the_attacker() -> void:
	var attacker: Combatant = _combatant()
	var target: Combatant = _target()
	var dice: Dice = Dice.new(_seed_rolling_both(20, 2))
	var attack: Attack = Attack.roll(attacker, target, dice, Combatant.Attribute.CHARISMA)
	assert_true(attack.exerted)
	assert_eq(attack.face, 2)
	assert_eq(attack.outcome, SkillCheck.Outcome.SUCCESS)
	assert_gt(attack.damage_rolled(), 0)
	assert_true(attacker.has_condition(Combatant.Attribute.CHARISMA))
	assert_false(target.has_condition(Combatant.Attribute.CHARISMA))


func test_the_attackers_condition_worsens_the_attack() -> void:
	var attacker: Combatant = _combatant()
	attacker.gain_condition(Combatant.Attribute.STRENGTH)
	var attack: Attack = Attack.roll(attacker, _target(), Dice.new(_seed_rolling_both(2, 19)))
	assert_false(attack.exerted)
	assert_eq(attack.face, 19)
	assert_null(attack.hit)


## The first seed whose first two d20s show [param first] and [param second].
func _seed_rolling_both(first: int, second: int) -> int:
	for rng_seed: int in 100000:
		var dice: Dice = Dice.new(rng_seed)
		if dice.roll(20) == first and dice.roll(20) == second:
			return rng_seed
	fail_test("no seed rolls %d then %d" % [first, second])
	return 0


## The first seed whose first d20 shows [param face].
func _seed_rolling(face: int) -> int:
	for rng_seed: int in 10000:
		if Dice.new(rng_seed).roll(20) == face:
			return rng_seed
	fail_test("no seed rolls a %d" % face)
	return 0


func _damage_after_the_d20(rng_seed: int, dice_count: int) -> int:
	var dice: Dice = Dice.new(rng_seed)
	dice.roll(20)
	return dice.roll_sum(dice_count, DICE_SIDES)


func _combatant() -> Combatant:
	return _fighter(SWORDS, SKILL, DICE_COUNT, DICE_SIDES, ARMOUR + 2)


## Differs from the attacker in weapon, skill and armour.
func _target() -> Combatant:
	return _fighter(AXES, 3, 1, 4, ARMOUR)


func _fighter(
	skill: StringName, skill_value: int, dice_count: int, dice_sides: int, armour: int
) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	return Combatant.new(
		HIT_POINTS,
		armour,
		attributes,
		{skill: Skill.new(Combatant.Attribute.STRENGTH, skill_value)},
		Weapon.new(skill, dice_count, dice_sides, 12)
	)
