extends GutTest

const SEED: int = 7


func test_a_full_rest_repairs_each_weapon_and_shield_to_its_starting_durability() -> void:
	var party: Party = _party_with_worn_gear(2)
	party.take_full_rest(Dice.new(SEED))
	for member: Combatant in party.members:
		assert_eq([member.weapon.durability, member.shield.durability], [12, 15])


func test_a_full_rest_repairs_without_spending_a_supply() -> void:
	var party: Party = _party_with_worn_gear(1)
	party.supplies = 3
	party.take_full_rest(Dice.new(SEED))
	assert_eq([party.members[0].weapon.durability, party.supplies], [12, 3])


func test_a_full_rest_repairs_a_dead_members_gear() -> void:
	var party: Party = _party_with_worn_gear(1)
	var dead: Combatant = party.members[0]
	dead.hit_points = 0
	dead.death_failures = Combatant.DEATH_ROLLS_NEEDED
	party.take_full_rest(Dice.new(SEED))
	assert_eq([dead.weapon.durability, dead.shield.durability], [12, 15])


func test_a_full_rest_takes_a_member_with_no_weapon_or_shield() -> void:
	var party: Party = _party_with_worn_gear(1)
	var member: Combatant = party.members[0]
	member.weapon = null
	member.shield = null
	member.take_damage(5)
	party.take_full_rest(Dice.new(SEED))
	assert_eq(member.hit_points, 14)
	assert_null(member.weapon)
	assert_null(member.shield)


func test_a_camp_rest_with_nothing_named_repairs_nothing() -> void:
	var party: Party = _party_with_worn_gear(1)
	party.supplies = 1
	assert_true(party.take_camp_rest())
	assert_eq([party.members[0].weapon.durability, party.members[0].shield.durability], [3, 0])


func test_a_camp_rest_repairs_the_named_weapon_and_nothing_else() -> void:
	var party: Party = _party_with_worn_gear(2)
	party.supplies = 1
	assert_true(party.take_camp_rest(party.members[1].weapon))
	assert_eq(_durabilities(party), [3, 0, 12, 0])


func test_a_camp_rest_repairs_the_named_shield_and_nothing_else() -> void:
	var party: Party = _party_with_worn_gear(2)
	party.supplies = 1
	assert_true(party.take_camp_rest(party.members[0].shield))
	assert_eq(_durabilities(party), [3, 15, 3, 0])


func test_a_camp_rest_repairs_a_dead_members_named_gear() -> void:
	var party: Party = _party_with_worn_gear(1)
	var dead: Combatant = party.members[0]
	dead.hit_points = 0
	dead.death_failures = Combatant.DEATH_ROLLS_NEEDED
	party.supplies = 1
	assert_true(party.take_camp_rest(dead.weapon))
	assert_eq(_durabilities(party), [12, 0])


func test_a_camp_rest_refuses_gear_the_party_does_not_have() -> void:
	var party: Party = _party_with_worn_gear(1)
	var stranger: Weapon = _party_with_worn_gear(1).members[0].weapon
	party.supplies = 1
	party.breather_available = false
	party.members[0].take_damage(5)
	party.members[0].willpower_points = 0
	assert_false(party.take_camp_rest(stranger))
	assert_eq(stranger.durability, 3)
	assert_eq(_durabilities(party), [3, 0])
	assert_eq([party.supplies, party.members[0].hit_points], [1, 9])
	assert_eq(party.members[0].willpower_points, 0)
	assert_false(party.breather_available)


func test_a_camp_rest_without_supplies_repairs_nothing() -> void:
	var party: Party = _party_with_worn_gear(1)
	assert_false(party.take_camp_rest(party.members[0].weapon))
	assert_eq(_durabilities(party), [3, 0])


## Weapon then shield, member by member.
func _durabilities(party: Party) -> Array[int]:
	var found: Array[int] = []
	for member: Combatant in party.members:
		found.append(member.weapon.durability)
		found.append(member.shield.durability)
	return found


## Each member holds a weapon that started at 12 and is at 3, and a shield that started at 15 and
## is at 0.
func _party_with_worn_gear(size: int) -> Party:
	var members: Array[Combatant] = []
	for _i: int in size:
		var attributes: Dictionary[Combatant.Attribute, int] = {}
		for attribute: Combatant.Attribute in Combatant.Attribute.values():
			attributes[attribute] = 10
		var weapon: Weapon = Weapon.new(&"placeholder_swords", 1, 8, 12)
		var shield: Shield = Shield.new(15)
		weapon.durability = 3
		shield.durability = 0
		members.append(Combatant.new(14, 0, attributes, {}, weapon, shield))
	return Party.new(members)
