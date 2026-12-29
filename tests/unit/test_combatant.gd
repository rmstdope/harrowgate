extends GutTest

const SWORDS: StringName = &"placeholder_swords"


func test_a_combatant_holds_what_it_was_made_with() -> void:
	var weapon: Weapon = Weapon.new(SWORDS, 1, 8, 12)
	var skills: Dictionary[StringName, Skill] = {
		SWORDS: Skill.new(Combatant.Attribute.STRENGTH, 12),
		Combatant.EVADE: Skill.new(Combatant.Attribute.AGILITY, 9),
	}
	var combatant: Combatant = Combatant.new(14, 2, _attributes(), skills, weapon)
	assert_eq(combatant.max_hit_points, 14)
	assert_eq(combatant.hit_points, 14)
	assert_eq(combatant.armour, 2)
	assert_eq(combatant.attributes[Combatant.Attribute.STRENGTH], 15)
	assert_eq(combatant.attributes[Combatant.Attribute.CHARISMA], 8)
	assert_eq(combatant.skill_value(SWORDS), 12)
	assert_eq(combatant.skill_value(Combatant.EVADE), 9)
	assert_eq(combatant.skill_attribute(Combatant.EVADE), Combatant.Attribute.AGILITY)
	assert_eq(combatant.weapon.skill, SWORDS)
	assert_eq(combatant.weapon.damage_count, 1)
	assert_eq(combatant.weapon.damage_sides, 8)
	assert_eq(combatant.weapon.durability, 12)
	assert_null(combatant.shield)


func test_a_combatant_may_carry_a_shield() -> void:
	var combatant: Combatant = Combatant.new(
		14, 2, _attributes(), {}, Weapon.new(SWORDS, 1, 8, 12), Shield.new(15)
	)
	assert_eq(combatant.shield.durability, 15)


func test_combatants_made_from_one_table_do_not_share_it() -> void:
	var attributes: Dictionary[Combatant.Attribute, int] = _attributes()
	var skills: Dictionary[StringName, Skill] = {
		SWORDS: Skill.new(Combatant.Attribute.STRENGTH, 12)
	}
	var combatant: Combatant = Combatant.new(
		14, 2, attributes, skills, Weapon.new(SWORDS, 1, 8, 12)
	)
	attributes[Combatant.Attribute.STRENGTH] = 3
	skills[SWORDS] = Skill.new(Combatant.Attribute.STRENGTH, 1)
	assert_eq(combatant.attributes[Combatant.Attribute.STRENGTH], 15)
	assert_eq(combatant.skill_value(SWORDS), 12)


func test_a_combatant_has_the_conditions_it_gains() -> void:
	var combatant: Combatant = _combatant(14, 2)
	assert_false(combatant.has_condition(Combatant.Attribute.WILLPOWER))
	combatant.gain_condition(Combatant.Attribute.WILLPOWER)
	assert_true(combatant.has_condition(Combatant.Attribute.WILLPOWER))
	assert_false(combatant.has_condition(Combatant.Attribute.STRENGTH))


func test_a_combatant_can_exert_until_it_has_all_six_conditions() -> void:
	var combatant: Combatant = _combatant(14, 2)
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		assert_true(combatant.can_exert())
		combatant.gain_condition(attribute)
	assert_false(combatant.can_exert())


func test_damage_is_lowered_by_armour() -> void:
	var combatant: Combatant = _combatant(14, 2)
	assert_eq(combatant.take_damage(7), 5)
	assert_eq(combatant.hit_points, 9)


func test_armour_can_reduce_a_hit_to_zero() -> void:
	var combatant: Combatant = _combatant(14, 4)
	for damage: int in [0, 3, 4]:
		assert_eq(combatant.take_damage(damage), 0, "damage %d" % damage)
		assert_eq(combatant.hit_points, 14, "damage %d" % damage)


func test_hit_points_never_go_below_zero() -> void:
	var combatant: Combatant = _combatant(10, 1)
	assert_eq(combatant.take_damage(30), 10)
	assert_eq(combatant.hit_points, 0)
	assert_eq(combatant.take_damage(30), 0)
	assert_eq(combatant.hit_points, 0)


func test_a_combatant_is_dying_at_zero_hit_points_and_not_before() -> void:
	var combatant: Combatant = _combatant(10, 0)
	combatant.take_damage(9)
	assert_false(combatant.is_dying())
	combatant.take_damage(1)
	assert_true(combatant.is_dying())


func test_a_death_roll_counts_a_success_or_a_failure() -> void:
	# Constitution is 13, so a 13 is the last success and a 14 the first failure.
	var combatant: Combatant = _dying()
	assert_eq(combatant.death_roll(_dice_showing(13)), SkillCheck.Outcome.SUCCESS)
	assert_eq([combatant.death_successes, combatant.death_failures], [1, 0])
	assert_eq(combatant.death_roll(_dice_showing(14)), SkillCheck.Outcome.FAILURE)
	assert_eq([combatant.death_successes, combatant.death_failures], [1, 1])
	assert_true(combatant.is_dying())


func test_a_death_roll_rolls_one_die() -> void:
	var dice: Dice = _dice_showing(13)
	var twin: Dice = _dice_showing(13)
	_dying().death_roll(dice)
	twin.roll(20)
	assert_eq(dice.roll(20), twin.roll(20))


func test_a_one_counts_two_successes_and_a_twenty_two_failures() -> void:
	var combatant: Combatant = _dying()
	combatant.death_roll(_dice_showing(1))
	assert_eq([combatant.death_successes, combatant.death_failures], [2, 0])
	combatant.death_roll(_dice_showing(20))
	assert_eq([combatant.death_successes, combatant.death_failures], [2, 2])


func test_three_successes_return_the_combatant_at_one_hit_point() -> void:
	var combatant: Combatant = _dying()
	combatant.death_roll(_dice_showing(14))
	for _i: int in 2:
		combatant.death_roll(_dice_showing(13))
	assert_true(combatant.is_dying())
	combatant.death_roll(_dice_showing(13))
	_assert_revived(combatant)


func test_a_critical_past_the_third_success_still_revives() -> void:
	var combatant: Combatant = _dying()
	for _i: int in 2:
		combatant.death_roll(_dice_showing(1))
	_assert_revived(combatant)


func test_three_failures_kill() -> void:
	var combatant: Combatant = _dying()
	for _i: int in 2:
		combatant.death_roll(_dice_showing(14))
	assert_false(combatant.is_dead())
	combatant.death_roll(_dice_showing(14))
	_assert_dead(combatant)


func test_a_fumble_past_the_third_failure_counts_three() -> void:
	var combatant: Combatant = _dying()
	for _i: int in 2:
		combatant.death_roll(_dice_showing(20))
	_assert_dead(combatant)


func test_an_allys_save_returns_the_combatant_and_clears_the_counts() -> void:
	var combatant: Combatant = _dying()
	combatant.death_roll(_dice_showing(13))
	combatant.death_roll(_dice_showing(14))
	combatant.save_by_ally()
	_assert_revived(combatant)


func test_a_revived_combatant_who_falls_again_starts_from_no_counts() -> void:
	var combatant: Combatant = _dying()
	combatant.death_roll(_dice_showing(20))
	combatant.save_by_ally()
	combatant.take_damage(1)
	assert_true(combatant.is_dying())
	assert_eq([combatant.death_successes, combatant.death_failures], [0, 0])


func test_full_recovery_ends_dying_at_full_hit_points() -> void:
	var combatant: Combatant = _dying()
	combatant.death_roll(_dice_showing(20))
	combatant.recover_fully()
	assert_eq(combatant.hit_points, 10)
	assert_false(combatant.is_dying())
	assert_eq([combatant.death_successes, combatant.death_failures], [0, 0])


func test_full_recovery_restores_hit_points_and_willpower() -> void:
	var combatant: Combatant = _combatant(10, 0)
	combatant.take_damage(4)
	combatant.spend_willpower(5)
	combatant.recover_fully()
	assert_eq(combatant.hit_points, 10)
	assert_eq(combatant.willpower_points, 11)


func _combatant(max_hit_points: int, armour: int) -> Combatant:
	return Combatant.new(max_hit_points, armour, _attributes(), {}, Weapon.new(SWORDS, 1, 8, 12))


func _dying() -> Combatant:
	var combatant: Combatant = _combatant(10, 0)
	combatant.take_damage(10)
	return combatant


## A Dice whose next d20 shows [param face]; a twin with the same seed finds it.
func _dice_showing(face: int) -> Dice:
	for rng_seed: int in 1000:
		if Dice.new(rng_seed).roll(20) == face:
			return Dice.new(rng_seed)
	fail_test("no seed rolls a %d" % face)
	return Dice.new(0)


func _assert_revived(combatant: Combatant) -> void:
	assert_eq(combatant.hit_points, 1)
	assert_false(combatant.is_dying())
	assert_false(combatant.is_dead())
	assert_eq([combatant.death_successes, combatant.death_failures], [0, 0])


func _assert_dead(combatant: Combatant) -> void:
	assert_true(combatant.is_dead())
	assert_false(combatant.is_dying())
	assert_eq(combatant.hit_points, 0)
	assert_eq(combatant.death_failures, 3)


func _attributes() -> Dictionary[Combatant.Attribute, int]:
	return {
		Combatant.Attribute.STRENGTH: 15,
		Combatant.Attribute.CONSTITUTION: 13,
		Combatant.Attribute.AGILITY: 12,
		Combatant.Attribute.INTELLIGENCE: 10,
		Combatant.Attribute.WILLPOWER: 11,
		Combatant.Attribute.CHARISMA: 8,
	}
