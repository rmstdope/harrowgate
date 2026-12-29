extends GutTest

const SEED: int = 7


func test_a_breather_restores_each_member_its_own_d6() -> void:
	var party: Party = _party_with_nothing_left(2)
	var twin: Dice = Dice.new(SEED)
	assert_true(party.take_breather(Dice.new(SEED)))
	for member: Combatant in party.members:
		assert_eq(member.willpower_points, twin.roll(6))


func test_a_breather_never_restores_past_the_maximum() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.members[0].restore_willpower(18)
	party.take_breather(Dice.new(SEED))
	assert_eq(party.members[0].willpower_points, 18)


func test_a_dead_member_recovers_nothing_and_rolls_no_die() -> void:
	var party: Party = _party_with_nothing_left(2)
	var dead: Combatant = party.members[0]
	dead.hit_points = 0
	dead.death_failures = Combatant.DEATH_ROLLS_NEEDED
	party.take_breather(Dice.new(SEED))
	assert_eq(dead.willpower_points, 0)
	assert_eq(party.members[1].willpower_points, Dice.new(SEED).roll(6))


func test_a_dying_member_recovers_willpower() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.members[0].hit_points = 0
	party.take_breather(Dice.new(SEED))
	assert_eq(party.members[0].willpower_points, Dice.new(SEED).roll(6))


func test_a_second_breather_is_refused_restores_nothing_and_rolls_nothing() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.take_breather(Dice.new(SEED))
	var points: int = party.members[0].willpower_points
	var dice: Dice = Dice.new(SEED)
	assert_false(party.take_breather(dice))
	assert_eq(party.members[0].willpower_points, points)
	assert_eq(dice.roll(1000), Dice.new(SEED).roll(1000))


func test_a_breather_is_used_up_even_when_nobody_needed_it() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.members[0].restore_willpower(18)
	assert_true(party.take_breather(Dice.new(SEED)))
	assert_false(party.breather_available)


func test_a_breather_is_available_again_after_a_longer_rest() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.take_breather(Dice.new(SEED))
	party.make_breather_available()
	assert_true(party.breather_available)
	assert_true(party.take_breather(Dice.new(SEED)))


func test_a_camp_rest_spends_one_supply() -> void:
	var party: Party = _party_with_nothing_left(2)
	party.supplies = 3
	assert_true(party.take_camp_rest())
	assert_eq(party.supplies, 2)


func test_a_camp_rest_restores_each_living_member_in_full() -> void:
	var party: Party = _party_with_nothing_left(2)
	party.supplies = 1
	party.members[0].take_damage(5)
	party.members[1].take_damage(14)
	party.members[1].death_failures = 2
	party.take_camp_rest()
	for member: Combatant in party.members:
		assert_eq([member.hit_points, member.willpower_points], [14, 18])
		assert_false(member.is_dying())
		assert_eq(member.death_failures, 0)


func test_a_camp_rest_leaves_conditions() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.supplies = 1
	party.members[0].gain_condition(Combatant.Attribute.AGILITY)
	party.take_camp_rest()
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		assert_eq(
			party.members[0].has_condition(attribute), attribute == Combatant.Attribute.AGILITY
		)


func test_a_camp_rest_leaves_a_dead_member_dead() -> void:
	var party: Party = _party_with_nothing_left(2)
	party.supplies = 1
	var dead: Combatant = party.members[0]
	dead.hit_points = 0
	dead.death_failures = Combatant.DEATH_ROLLS_NEEDED
	party.take_camp_rest()
	assert_true(dead.is_dead())
	assert_eq([dead.hit_points, dead.willpower_points], [0, 0])
	assert_eq(party.members[1].willpower_points, 18)


func test_a_breather_is_available_again_after_a_camp_rest() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.supplies = 1
	party.take_breather(Dice.new(SEED))
	party.take_camp_rest()
	assert_true(party.breather_available)


func test_a_camp_rest_without_supplies_is_refused_and_changes_nothing() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.take_breather(Dice.new(SEED))
	var member: Combatant = party.members[0]
	member.take_damage(14)
	member.death_successes = 1
	member.death_failures = 2
	var points: int = member.willpower_points
	assert_false(party.take_camp_rest())
	assert_eq(party.supplies, 0)
	assert_eq([member.hit_points, member.willpower_points], [0, points])
	assert_eq([member.death_successes, member.death_failures], [1, 2])
	assert_false(party.breather_available)


func test_a_full_rest_restores_each_living_member_in_full() -> void:
	var party: Party = _party_with_nothing_left(2)
	party.members[0].take_damage(5)
	party.members[1].take_damage(14)
	party.members[1].death_failures = 2
	party.take_full_rest(Dice.new(SEED))
	for member: Combatant in party.members:
		assert_eq([member.hit_points, member.willpower_points], [14, 18])
		assert_false(member.is_dying())
		assert_eq(member.death_failures, 0)


func test_a_full_rest_heals_every_condition() -> void:
	var party: Party = _party_with_nothing_left(2)
	for member: Combatant in party.members:
		for attribute: Combatant.Attribute in Combatant.Attribute.values():
			member.gain_condition(attribute)
	party.take_full_rest(Dice.new(SEED))
	for member: Combatant in party.members:
		for attribute: Combatant.Attribute in Combatant.Attribute.values():
			assert_false(member.has_condition(attribute))


func test_a_full_rest_spends_no_supply() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.supplies = 3
	party.take_full_rest(Dice.new(SEED))
	assert_eq(party.supplies, 3)


func test_a_full_rest_needs_no_supplies() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.take_full_rest(Dice.new(SEED))
	assert_eq(party.members[0].willpower_points, 18)


func test_a_full_rest_leaves_a_dead_member_dead() -> void:
	var party: Party = _party_with_nothing_left(2)
	var dead: Combatant = party.members[0]
	dead.hit_points = 0
	dead.death_failures = Combatant.DEATH_ROLLS_NEEDED
	party.take_full_rest(Dice.new(SEED))
	assert_true(dead.is_dead())
	assert_eq([dead.hit_points, dead.willpower_points], [0, 0])
	assert_eq(party.members[1].willpower_points, 18)


func test_a_breather_is_available_again_after_a_full_rest() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.take_breather(Dice.new(SEED))
	party.take_full_rest(Dice.new(SEED))
	assert_true(party.breather_available)


func test_a_full_rest_repairs_each_weapon_and_shield_to_its_starting_durability() -> void:
	var party: Party = _party_with_nothing_left(2)
	for member: Combatant in party.members:
		member.shield = Shield.new(15)
		member.shield.durability = 0
		member.weapon.durability = 3
	party.take_full_rest(Dice.new(SEED))
	for member: Combatant in party.members:
		assert_eq([member.weapon.durability, member.shield.durability], [12, 15])


func test_a_full_rest_repairs_a_dead_members_gear() -> void:
	var party: Party = _party_with_nothing_left(1)
	var dead: Combatant = party.members[0]
	dead.hit_points = 0
	dead.death_failures = Combatant.DEATH_ROLLS_NEEDED
	dead.weapon.durability = 3
	party.take_full_rest(Dice.new(SEED))
	assert_eq(dead.weapon.durability, 12)


func test_a_full_rest_takes_a_member_with_no_weapon_or_shield() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.members[0].weapon = null
	party.take_full_rest(Dice.new(SEED))
	assert_eq(party.members[0].willpower_points, 18)
	assert_null(party.members[0].weapon)
	assert_null(party.members[0].shield)


func test_a_camp_rest_repairs_nothing() -> void:
	var party: Party = _party_with_nothing_left(1)
	party.supplies = 1
	var member: Combatant = party.members[0]
	member.shield = Shield.new(15)
	member.shield.durability = 4
	member.weapon.durability = 3
	party.take_camp_rest()
	assert_eq([member.weapon.durability, member.shield.durability], [3, 4])


func _party_with_nothing_left(size: int) -> Party:
	var members: Array[Combatant] = []
	for _i: int in size:
		var member: Combatant = _combatant()
		member.spend_willpower(member.willpower_points)
		members.append(member)
	return Party.new(members)


func _combatant() -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {
		Combatant.Attribute.STRENGTH: 15,
		Combatant.Attribute.CONSTITUTION: 13,
		Combatant.Attribute.AGILITY: 12,
		Combatant.Attribute.INTELLIGENCE: 10,
		Combatant.Attribute.WILLPOWER: 18,
		Combatant.Attribute.CHARISMA: 8,
	}
	return Combatant.new(14, 0, attributes, {}, Weapon.new(&"placeholder_swords", 1, 8, 12))
