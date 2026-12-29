extends GutTest

const SWORDS: StringName = &"placeholder_swords"


func test_a_combatant_holds_what_it_was_made_with() -> void:
	var weapon: Weapon = Weapon.new(SWORDS, 1, 8, 12)
	var combatant: Combatant = Combatant.new(
		14, 2, _attributes(), {SWORDS: 12, Combatant.EVADE: 9}, weapon
	)
	assert_eq(combatant.max_hit_points, 14)
	assert_eq(combatant.hit_points, 14)
	assert_eq(combatant.armour, 2)
	assert_eq(combatant.attributes[Combatant.Attribute.STRENGTH], 15)
	assert_eq(combatant.attributes[Combatant.Attribute.CHARISMA], 8)
	assert_eq(combatant.skill_value(SWORDS), 12)
	assert_eq(combatant.skill_value(Combatant.EVADE), 9)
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
	var skills: Dictionary[StringName, int] = {SWORDS: 12}
	var combatant: Combatant = Combatant.new(
		14, 2, attributes, skills, Weapon.new(SWORDS, 1, 8, 12)
	)
	attributes[Combatant.Attribute.STRENGTH] = 3
	skills[SWORDS] = 1
	assert_eq(combatant.attributes[Combatant.Attribute.STRENGTH], 15)
	assert_eq(combatant.skill_value(SWORDS), 12)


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


func _combatant(max_hit_points: int, armour: int) -> Combatant:
	return Combatant.new(max_hit_points, armour, _attributes(), {}, Weapon.new(SWORDS, 1, 8, 12))


func _attributes() -> Dictionary[Combatant.Attribute, int]:
	return {
		Combatant.Attribute.STRENGTH: 15,
		Combatant.Attribute.CONSTITUTION: 13,
		Combatant.Attribute.AGILITY: 12,
		Combatant.Attribute.INTELLIGENCE: 10,
		Combatant.Attribute.WILLPOWER: 11,
		Combatant.Attribute.CHARISMA: 8,
	}
