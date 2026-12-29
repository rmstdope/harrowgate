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
	var member: Combatant = _combatant(null, null)
	var party: Party = Party.new([member] as Array[Combatant])
	member.take_damage(5)
	party.take_full_rest(Dice.new(SEED))
	assert_eq(member.hit_points, 14)
	assert_null(member.weapon)
	assert_null(member.shield)


func test_a_full_rest_repairs_a_carried_weapon_and_shield() -> void:
	var party: Party = _party_with_worn_gear(1)
	var weapon: Weapon = Weapon.new(&"placeholder_swords", 1, 8, 12)
	var shield: Shield = Shield.new(15)
	weapon.durability = 3
	shield.durability = 0
	assert_true(party.members[0].inventory.add(weapon))
	assert_true(party.members[0].inventory.add(shield))
	party.take_full_rest(Dice.new(SEED))
	assert_eq([weapon.durability, shield.durability], [12, 15])


func test_a_camp_rest_repairs_nothing() -> void:
	var party: Party = _party_with_worn_gear(1)
	party.supplies = 1
	party.take_camp_rest()
	assert_eq([party.members[0].weapon.durability, party.members[0].shield.durability], [3, 0])


## Each member holds a weapon that started at 12 and is at 3, and a shield that started at 15 and
## is at 0.
func _party_with_worn_gear(size: int) -> Party:
	var members: Array[Combatant] = []
	for _i: int in size:
		var weapon: Weapon = Weapon.new(&"placeholder_swords", 1, 8, 12)
		var shield: Shield = Shield.new(15)
		weapon.durability = 3
		shield.durability = 0
		members.append(_combatant(weapon, shield))
	return Party.new(members)


func _combatant(weapon: Weapon, shield: Shield) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	return Combatant.new(14, 0, attributes, {}, weapon, shield)
