extends GutTest
## A character carries items in as many slots as their strength [D79].


func test_a_character_has_as_many_slots_as_their_strength() -> void:
	var combatant: Combatant = _combatant(7)
	assert_eq(combatant.inventory.slots, 7)
	assert_eq(combatant.inventory.slots_used(), 0)


func test_an_item_that_does_not_fit_is_refused_and_changes_nothing() -> void:
	var combatant: Combatant = _combatant(3)
	for i: int in 3:
		assert_true(combatant.inventory.add(_single()))
	var before: Array[Item] = combatant.inventory.items()
	assert_false(combatant.inventory.add(_single()))
	assert_eq(combatant.inventory.items(), before)
	assert_eq(combatant.inventory.slots_used(), 3)


func test_stacking_items_share_a_slot_up_to_the_stack_size() -> void:
	var combatant: Combatant = _combatant(3)
	for i: int in 5:
		assert_true(combatant.inventory.add(_stacking()))
	assert_eq(combatant.inventory.slots_used(), 1)
	assert_true(combatant.inventory.add(_stacking()))
	assert_eq(combatant.inventory.slots_used(), 2)


func test_a_full_character_still_takes_an_item_that_joins_a_stack() -> void:
	var combatant: Combatant = _combatant(1)
	for i: int in 5:
		assert_true(combatant.inventory.add(_stacking()))
	assert_false(combatant.inventory.add(_stacking()))
	assert_eq(combatant.inventory.items().size(), 5)
	combatant.inventory.remove(combatant.inventory.items()[0])
	assert_true(combatant.inventory.add(_stacking()))


func test_different_items_do_not_share_a_stack() -> void:
	var combatant: Combatant = _combatant(3)
	combatant.inventory.add(_stacking(&"placeholder_first"))
	combatant.inventory.add(_stacking(&"placeholder_second"))
	assert_eq(combatant.inventory.slots_used(), 2)


func test_the_held_weapon_and_shield_take_a_slot_each() -> void:
	var combatant: Combatant = _combatant(3, _weapon(), Shield.new(15))
	assert_eq(combatant.inventory.slots_used(), 2)
	assert_true(combatant.inventory.add(_single()))
	assert_false(combatant.inventory.add(_single()))


func test_carried_weapons_and_shields_take_a_slot_each_and_do_not_stack() -> void:
	var combatant: Combatant = _combatant(4)
	assert_true(combatant.inventory.add(_weapon()))
	assert_true(combatant.inventory.add(_weapon()))
	assert_true(combatant.inventory.add(Shield.new(15)))
	assert_true(combatant.inventory.add(Shield.new(15)))
	assert_eq(combatant.inventory.slots_used(), 4)
	assert_false(combatant.inventory.add(_weapon()))


func test_taking_an_item_out_frees_its_room() -> void:
	var combatant: Combatant = _combatant(1)
	var item: Item = _single()
	combatant.inventory.add(item)
	assert_true(combatant.inventory.remove(item))
	assert_eq(combatant.inventory.slots_used(), 0)
	assert_true(combatant.inventory.add(_single()))


func test_a_stack_frees_its_slot_when_its_last_item_is_taken_out() -> void:
	var combatant: Combatant = _combatant(3)
	var first: Item = _stacking()
	var second: Item = _stacking()
	combatant.inventory.add(first)
	combatant.inventory.add(second)
	combatant.inventory.remove(first)
	assert_eq(combatant.inventory.slots_used(), 1)
	combatant.inventory.remove(second)
	assert_eq(combatant.inventory.slots_used(), 0)


func test_taking_out_what_is_not_carried_changes_nothing() -> void:
	var combatant: Combatant = _combatant(3, _weapon())
	combatant.inventory.add(_single())
	assert_false(combatant.inventory.remove(_single()))
	assert_false(combatant.inventory.remove(combatant.weapon))
	assert_eq(combatant.inventory.slots_used(), 2)


func test_the_returned_list_of_items_is_a_copy() -> void:
	var combatant: Combatant = _combatant(3)
	combatant.inventory.add(_single())
	combatant.inventory.items().clear()
	assert_eq(combatant.inventory.slots_used(), 1)


func test_the_placeholder_items_are_one_that_stacks_and_one_that_does_not() -> void:
	var stacking: ItemDefinition = load("res://data/items/placeholder_stacking_item.tres")
	var single: ItemDefinition = load("res://data/items/placeholder_single_item.tres")
	assert_gt(stacking.build().stack_size, 1)
	assert_eq(single.build().stack_size, 1)


func test_what_is_held_cannot_be_assigned_past_the_limit() -> void:
	var combatant: Combatant = _combatant(1)
	combatant.inventory.add(_single())
	combatant.shield = Shield.new(15)
	combatant.inventory.weapon = _weapon()
	assert_push_error_count(2)
	assert_null(combatant.shield)
	assert_null(combatant.weapon)
	assert_eq(combatant.inventory.slots_used(), 1)


func _combatant(strength: int, weapon: Weapon = null, shield: Shield = null) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	attributes[Combatant.Attribute.STRENGTH] = strength
	return Combatant.new(14, 0, attributes, {}, weapon, shield)


func _weapon() -> Weapon:
	return Weapon.new(&"placeholder_swords", 1, 8, 12)


func _single() -> Item:
	return Item.new(&"placeholder_single", 1)


func _stacking(id: StringName = &"placeholder_stacking") -> Item:
	return Item.new(id, 5)
