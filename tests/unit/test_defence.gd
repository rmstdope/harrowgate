extends GutTest

const SWORDS: StringName = &"placeholder_swords"
## Weapon and evade skill differ, so that a defence rolling against the wrong one is seen.
const WEAPON_SKILL: int = 12
const EVADE_SKILL: int = 6
const DURABILITY: int = 5
const ARMOUR: int = 1
const HIT_POINTS: int = 40
const DAMAGE: int = 7


func test_a_successful_dodge_stops_the_hit() -> void:
	for face: int in [1, 2, EVADE_SKILL]:
		var defender: Combatant = _defender(Shield.new(DURABILITY))
		var hit: Hit = Hit.new(defender, DAMAGE, true)
		var defence: Defence = Defence.dodge(hit, Dice.new(_seed_rolling(face)))
		assert_eq(defence.face, face)
		assert_true(defence.stopped_the_hit())
		assert_eq(hit.apply(), 0)
		assert_eq(hit.damage_taken, 0)
		assert_eq(defender.hit_points, HIT_POINTS)
		_assert_durability(defender, DURABILITY, DURABILITY)


func test_a_failed_dodge_lets_the_hit_land_in_full() -> void:
	for face: int in [EVADE_SKILL + 1, WEAPON_SKILL, 20]:
		var defender: Combatant = _defender(Shield.new(DURABILITY))
		var hit: Hit = Hit.new(defender, DAMAGE, true)
		var defence: Defence = Defence.dodge(hit, Dice.new(_seed_rolling(face)))
		assert_false(defence.stopped_the_hit())
		assert_eq(hit.apply(), DAMAGE - ARMOUR)
		assert_eq(defender.hit_points, HIT_POINTS - DAMAGE + ARMOUR)
		_assert_durability(defender, DURABILITY, DURABILITY)


func test_the_outcome_is_reported() -> void:
	var expected: Dictionary[int, SkillCheck.Outcome] = {
		1: SkillCheck.Outcome.CRITICAL,
		2: SkillCheck.Outcome.SUCCESS,
		19: SkillCheck.Outcome.FAILURE,
		20: SkillCheck.Outcome.FUMBLE,
	}
	for face: int in expected:
		var hit: Hit = Hit.new(_defender(), DAMAGE, true)
		var defence: Defence = Defence.dodge(hit, Dice.new(_seed_rolling(face)))
		assert_eq(defence.outcome, expected[face])


func test_a_hit_that_cannot_be_defended_is_refused_without_a_roll_or_a_cost() -> void:
	var defender: Combatant = _defender(Shield.new(DURABILITY))
	var hit: Hit = Hit.new(defender, DAMAGE, false)
	_assert_refused(hit)
	_assert_durability(defender, DURABILITY, DURABILITY)
	assert_eq(hit.apply(), DAMAGE - ARMOUR)


func test_a_hit_is_defended_only_once() -> void:
	for face: int in [2, 19]:
		var defender: Combatant = _defender(Shield.new(DURABILITY))
		var hit: Hit = Hit.new(defender, DAMAGE, true)
		Defence.dodge(hit, Dice.new(_seed_rolling(face)))
		_assert_refused(hit)
		_assert_durability(defender, DURABILITY, DURABILITY)


func test_a_hit_already_applied_cannot_be_defended() -> void:
	var defender: Combatant = _defender(Shield.new(DURABILITY))
	var hit: Hit = Hit.new(defender, DAMAGE, true)
	hit.apply()
	_assert_refused(hit)
	_assert_durability(defender, DURABILITY, DURABILITY)
	assert_eq(hit.damage_taken, DAMAGE - ARMOUR)


func test_a_parry_costs_the_shield_one_durability_only_when_it_stops_the_hit() -> void:
	for face: int in [1, WEAPON_SKILL, WEAPON_SKILL + 1, 20]:
		var defender: Combatant = _defender(Shield.new(DURABILITY))
		var hit: Hit = Hit.new(defender, DAMAGE, true)
		var defence: Defence = Defence.parry(hit, Dice.new(_seed_rolling(face)))
		var stopped: bool = face <= WEAPON_SKILL
		assert_eq(defence.stopped_the_hit(), stopped)
		assert_eq(hit.apply(), 0 if stopped else DAMAGE - ARMOUR)
		_assert_durability(defender, DURABILITY - (1 if stopped else 0), DURABILITY)


func test_a_parry_without_a_shield_costs_the_weapon() -> void:
	for face: int in [2, 19]:
		var defender: Combatant = _defender()
		Defence.parry(Hit.new(defender, DAMAGE, true), Dice.new(_seed_rolling(face)))
		assert_eq(defender.weapon.durability, DURABILITY - (1 if face == 2 else 0))


func test_a_broken_shield_leaves_the_parry_to_the_weapon() -> void:
	var defender: Combatant = _defender(Shield.new(1))
	Defence.parry(Hit.new(defender, DAMAGE, true), Dice.new(_seed_rolling(2)))
	_assert_durability(defender, 0, DURABILITY)
	var second: Dice = Dice.new(_seed_rolling(2))
	assert_not_null(Defence.parry(Hit.new(defender, DAMAGE, true), second))
	_assert_durability(defender, 0, DURABILITY - 1)


func test_a_sound_shield_parries_for_a_broken_weapon() -> void:
	var defender: Combatant = _defender(Shield.new(DURABILITY))
	defender.weapon.durability = 0
	var dice: Dice = Dice.new(_seed_rolling(2))
	assert_not_null(Defence.parry(Hit.new(defender, DAMAGE, true), dice))
	_assert_durability(defender, DURABILITY - 1, 0)


func test_nothing_left_to_parry_with_is_refused_and_a_dodge_is_still_open() -> void:
	for shield: Shield in [null, Shield.new(0)]:
		var defender: Combatant = _defender(shield)
		defender.weapon.durability = 0
		var hit: Hit = Hit.new(defender, DAMAGE, true)
		var dice: Dice = Dice.new(1)
		assert_null(Defence.parry(hit, dice))
		assert_eq(dice.roll(20), Dice.new(1).roll(20), "a refusal rolls nothing")
		assert_eq(defender.weapon.durability, 0)
		if shield != null:
			assert_eq(shield.durability, 0)
		assert_not_null(Defence.dodge(hit, dice))


func test_an_exerted_parry_is_rerolled_and_pays_durability_once() -> void:
	var defender: Combatant = _defender(Shield.new(DURABILITY))
	var hit: Hit = Hit.new(defender, DAMAGE, true)
	var dice: Dice = Dice.new(_seed_rolling_both(19, 2))
	var defence: Defence = Defence.parry(hit, dice, Combatant.Attribute.AGILITY)
	assert_true(defence.exerted)
	assert_eq(defence.face, 2)
	assert_true(defence.stopped_the_hit())
	assert_eq(hit.apply(), 0)
	assert_true(defender.has_condition(Combatant.Attribute.AGILITY))
	_assert_durability(defender, DURABILITY - 1, DURABILITY)


func test_an_exerted_dodge_is_rerolled() -> void:
	var defender: Combatant = _defender()
	var hit: Hit = Hit.new(defender, DAMAGE, true)
	var dice: Dice = Dice.new(_seed_rolling_both(20, 2))
	var defence: Defence = Defence.dodge(hit, dice, Combatant.Attribute.STRENGTH)
	assert_true(defence.exerted)
	assert_true(defence.stopped_the_hit())
	assert_eq(hit.apply(), 0)
	assert_true(defender.has_condition(Combatant.Attribute.STRENGTH))


func test_a_refused_defence_costs_no_condition() -> void:
	var defender: Combatant = _defender()
	var hit: Hit = Hit.new(defender, DAMAGE, false)
	assert_null(Defence.parry(hit, Dice.new(1), Combatant.Attribute.STRENGTH))
	assert_null(Defence.dodge(hit, Dice.new(1), Combatant.Attribute.STRENGTH))
	assert_false(defender.has_condition(Combatant.Attribute.STRENGTH))


## The first seed whose first two d20s show [param first] and [param second].
func _seed_rolling_both(first: int, second: int) -> int:
	for rng_seed: int in 100000:
		var dice: Dice = Dice.new(rng_seed)
		if dice.roll(20) == first and dice.roll(20) == second:
			return rng_seed
	fail_test("no seed rolls %d then %d" % [first, second])
	return 0


func _assert_refused(hit: Hit) -> void:
	var dice: Dice = Dice.new(1)
	assert_null(Defence.parry(hit, dice))
	assert_null(Defence.dodge(hit, dice))
	assert_eq(dice.roll(20), Dice.new(1).roll(20), "a refusal rolls nothing")


func _assert_durability(defender: Combatant, shield: int, weapon: int) -> void:
	assert_eq(defender.shield.durability, shield, "shield")
	assert_eq(defender.weapon.durability, weapon, "weapon")


## The first seed whose first d20 shows [param face].
func _seed_rolling(face: int) -> int:
	for rng_seed: int in 10000:
		if Dice.new(rng_seed).roll(20) == face:
			return rng_seed
	fail_test("no seed rolls a %d" % face)
	return 0


func _defender(shield: Shield = null) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	return (
		Combatant
		. new(
			HIT_POINTS,
			ARMOUR,
			attributes,
			{
				SWORDS: Skill.new(Combatant.Attribute.STRENGTH, WEAPON_SKILL),
				Combatant.EVADE: Skill.new(Combatant.Attribute.AGILITY, EVADE_SKILL),
			},
			Weapon.new(SWORDS, 1, 6, DURABILITY),
			shield
		)
	)
