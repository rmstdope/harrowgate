extends GutTest

const SWORDS: StringName = &"placeholder_swords"
## At 19, every face but a 20 makes a defence succeed.
const SKILL: int = 19
const DICE_COUNT: int = 2
const DICE_SIDES: int = 6
const ARMOUR: int = 1
const HIT_POINTS: int = 40


func test_a_telegraphed_attack_deals_its_dice_less_armour() -> void:
	var target: Combatant = _target()
	var hit: Hit = Hit.telegraphed(target, DICE_COUNT, DICE_SIDES, Dice.new(1))
	var damage: int = Dice.new(1).roll_sum(DICE_COUNT, DICE_SIDES)
	assert_same(hit.target, target)
	assert_eq(hit.damage, damage)
	assert_eq(target.hit_points, HIT_POINTS, "nothing is taken before the hit is applied")
	assert_eq(hit.apply(), damage - ARMOUR)
	assert_eq(target.hit_points, HIT_POINTS - damage + ARMOUR)


func test_a_telegraphed_attack_rolls_only_its_damage_and_can_always_be_defended() -> void:
	for rng_seed: int in 100:
		var dice: Dice = Dice.new(rng_seed)
		var twin: Dice = Dice.new(rng_seed)
		var hit: Hit = Hit.telegraphed(_target(), DICE_COUNT, DICE_SIDES, dice)
		assert_eq(hit.damage, twin.roll_sum(DICE_COUNT, DICE_SIDES))
		assert_true(hit.can_be_defended)
		assert_eq(dice.roll(20), twin.roll(20), "no d20 is rolled for the attack")


func test_a_telegraphed_attack_cannot_be_parried_and_nothing_is_rolled() -> void:
	var target: Combatant = _target()
	var hit: Hit = Hit.telegraphed(target, DICE_COUNT, DICE_SIDES, Dice.new(1))
	var dice: Dice = Dice.new(7)
	assert_false(hit.can_be_parried)
	assert_null(Defence.parry(hit, dice))
	assert_eq(dice.roll(20), Dice.new(7).roll(20), "no d20 is rolled")
	assert_eq(target.weapon.durability, 12)
	assert_true(hit.is_open_to_defence(), "it can still be dodged")


func test_any_other_hit_can_be_parried() -> void:
	assert_true(Hit.new(_target(), 3, true).can_be_parried)


func test_a_telegraphed_attack_can_be_dodged() -> void:
	_assert_stopped(Defence.dodge)


## What the players are shown: it is not held down to the hit points that were left.
func test_the_damage_past_armour_is_counted_beyond_the_hit_points_left() -> void:
	var target: Combatant = _target()
	assert_eq(Hit.new(target, HIT_POINTS + 7, true).damage_past_armour(), HIT_POINTS + 7 - ARMOUR)
	assert_eq(Hit.new(target, ARMOUR, true).damage_past_armour(), 0)
	assert_eq(Hit.new(target, 0, true).damage_past_armour(), 0)


func _assert_stopped(defend: Callable) -> void:
	var target: Combatant = _target()
	var hit: Hit = Hit.telegraphed(target, DICE_COUNT, DICE_SIDES, Dice.new(1))
	var defence: Defence = defend.call(hit, Dice.new(_seed_rolling(2)))
	assert_true(defence.stopped_the_hit())
	assert_eq(hit.apply(), 0)
	assert_eq(target.hit_points, HIT_POINTS)


## The first seed whose first d20 shows [param face].
func _seed_rolling(face: int) -> int:
	for rng_seed: int in 10000:
		if Dice.new(rng_seed).roll(20) == face:
			return rng_seed
	fail_test("no seed rolls a %d" % face)
	return 0


func _target() -> Combatant:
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
				SWORDS: Skill.new(Combatant.Attribute.STRENGTH, SKILL),
				Combatant.EVADE: Skill.new(Combatant.Attribute.AGILITY, SKILL),
			},
			Weapon.new(SWORDS, 1, 6, 12)
		)
	)
