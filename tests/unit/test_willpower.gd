extends GutTest


func test_a_combatant_starts_with_willpower_points_equal_to_its_willpower() -> void:
	assert_eq(_combatant(11).willpower_points, 11)


func test_spending_willpower_takes_the_points_away() -> void:
	var combatant: Combatant = _combatant(11)
	assert_true(combatant.spend_willpower(4))
	assert_eq(combatant.willpower_points, 7)


func test_every_willpower_point_can_be_spent() -> void:
	var combatant: Combatant = _combatant(11)
	assert_true(combatant.spend_willpower(11))
	assert_eq(combatant.willpower_points, 0)


func test_a_spend_past_the_points_left_is_refused_and_takes_nothing() -> void:
	var combatant: Combatant = _combatant(11)
	combatant.spend_willpower(4)
	assert_false(combatant.spend_willpower(8))
	assert_eq(combatant.willpower_points, 7)


func test_restored_willpower_comes_back() -> void:
	var combatant: Combatant = _combatant(11)
	combatant.spend_willpower(8)
	combatant.restore_willpower(5)
	assert_eq(combatant.willpower_points, 8)


func test_restored_willpower_never_passes_the_maximum() -> void:
	var combatant: Combatant = _combatant(11)
	combatant.spend_willpower(2)
	combatant.restore_willpower(6)
	assert_eq(combatant.willpower_points, 11)


func _combatant(willpower: int) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {
		Combatant.Attribute.STRENGTH: 15,
		Combatant.Attribute.CONSTITUTION: 13,
		Combatant.Attribute.AGILITY: 12,
		Combatant.Attribute.INTELLIGENCE: 10,
		Combatant.Attribute.WILLPOWER: willpower,
		Combatant.Attribute.CHARISMA: 8,
	}
	return Combatant.new(14, 0, attributes, {}, Weapon.new(&"placeholder_swords", 1, 8, 12))
