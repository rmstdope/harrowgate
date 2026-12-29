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
