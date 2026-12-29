extends GutTest

const SCHOOL: StringName = &"placeholder_school"
const DICE_COUNT: int = 2
const DICE_SIDES: int = 6
const ARMOUR: int = 1
const HIT_POINTS: int = 40


func test_spell_damage_gives_the_caster_the_spells_dice_less_armour() -> void:
	var caster: Combatant = _combatant()
	var table: MishapTable = MishapTable.new([Mishap.Kind.SPELL_DAMAGE])
	var mishap: Mishap = table.strike(caster, _spell(), Dice.new(5))
	var twin: Dice = Dice.new(5)
	twin.roll(1)
	var damage: int = twin.roll_sum(DICE_COUNT, DICE_SIDES)
	assert_eq(mishap.kind, Mishap.Kind.SPELL_DAMAGE)
	assert_eq(mishap.damage_rolled, damage)
	assert_eq(mishap.damage_taken, damage - ARMOUR)
	assert_eq(mishap.condition, Mishap.NO_CONDITION)
	assert_eq(caster.hit_points, HIT_POINTS - damage + ARMOUR)
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		assert_false(caster.has_condition(attribute))


func test_condition_gives_one_the_caster_lacks_picked_by_a_die() -> void:
	var picked: Dictionary[int, bool] = {}
	for rng_seed: int in 100:
		var caster: Combatant = _combatant()
		caster.gain_condition(Combatant.Attribute.CONSTITUTION)
		var table: MishapTable = MishapTable.new([Mishap.Kind.CONDITION])
		var mishap: Mishap = table.strike(caster, _spell(), Dice.new(rng_seed))
		assert_eq(mishap.kind, Mishap.Kind.CONDITION)
		assert_ne(mishap.condition, int(Combatant.Attribute.CONSTITUTION))
		assert_true(caster.has_condition(mishap.condition as Combatant.Attribute))
		assert_eq(caster.hit_points, HIT_POINTS)
		assert_eq(mishap.damage_rolled, 0)
		picked[mishap.condition] = true
	assert_eq(picked.size(), Combatant.Attribute.size() - 1)


func test_a_die_picks_the_entry() -> void:
	var table: MishapTable = MishapTable.new([Mishap.Kind.SPELL_DAMAGE, Mishap.Kind.CONDITION])
	for rng_seed: int in 20:
		var mishap: Mishap = table.strike(_combatant(), _spell(), Dice.new(rng_seed))
		assert_eq(mishap.kind, table.entries[Dice.new(rng_seed).roll(2) - 1])


func test_a_caster_with_every_condition_gets_a_mishap_that_can_happen() -> void:
	var table: MishapTable = MishapTable.new([Mishap.Kind.SPELL_DAMAGE, Mishap.Kind.CONDITION])
	for rng_seed: int in 20:
		var caster: Combatant = _combatant()
		for attribute: Combatant.Attribute in Combatant.Attribute.values():
			caster.gain_condition(attribute)
		var mishap: Mishap = table.strike(caster, _spell(), Dice.new(rng_seed))
		assert_eq(mishap.kind, Mishap.Kind.SPELL_DAMAGE)


func _spell() -> Spell:
	return Spell.new(SCHOOL, 2, DICE_COUNT, DICE_SIDES, true)


func _combatant() -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 10
	return Combatant.new(
		HIT_POINTS, ARMOUR, attributes, {}, Weapon.new(&"placeholder_swords", 1, 6, 12)
	)
