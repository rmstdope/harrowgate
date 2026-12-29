extends GutTest

const SWORDS: StringName = &"placeholder_swords"


func test_building_gives_a_combatant_with_the_defined_values() -> void:
	var combatant: Combatant = _definition().build()
	assert_eq(combatant.max_hit_points, 14)
	assert_eq(combatant.hit_points, 14)
	assert_eq(combatant.armour, 2)
	assert_eq(_attribute_values(combatant), [15, 13, 12, 9, 11, 8])
	assert_eq(combatant.skill_value(SWORDS), 12)
	assert_eq(combatant.skill_attribute(SWORDS), Combatant.Attribute.AGILITY)
	assert_eq(combatant.weapon.skill, SWORDS)
	assert_null(combatant.shield)


func test_a_defined_shield_is_carried() -> void:
	var definition: CombatantDefinition = _definition()
	definition.shield = ShieldDefinition.new()
	definition.shield.durability = 15
	assert_eq(definition.build().shield.durability, 15)


func test_each_built_combatant_is_its_own() -> void:
	var definition: CombatantDefinition = _definition()
	definition.shield = ShieldDefinition.new()
	definition.shield.durability = 15
	var first: Combatant = definition.build()
	var second: Combatant = definition.build()
	first.take_damage(9)
	first.weapon.durability -= 1
	first.shield.durability -= 1
	first.skills[SWORDS].value += 1
	first.attributes[Combatant.Attribute.STRENGTH] = 3
	assert_eq(second.hit_points, 14)
	assert_eq(second.weapon.durability, 9)
	assert_eq(second.shield.durability, 15)
	assert_eq(second.skill_value(SWORDS), 12)
	assert_eq(second.attributes[Combatant.Attribute.STRENGTH], 15)


func test_a_definition_with_no_weapon_builds_a_combatant_without_one() -> void:
	var definition: CombatantDefinition = _definition()
	definition.weapon = null
	definition.skills = {}
	assert_null(definition.build().weapon)


func test_the_placeholder_hero() -> void:
	var hero: Combatant = _load("hero").build()
	assert_eq([hero.max_hit_points, hero.armour], [14, 1])
	assert_eq(_attribute_values(hero), [12, 12, 12, 12, 12, 12])
	_assert_party_skills(hero, 12)
	assert_eq(hero.skill_value(&"placeholder_school"), 12)
	assert_eq(hero.skill_attribute(&"placeholder_school"), Combatant.Attribute.INTELLIGENCE)
	_assert_weapon(hero, 1, 8, 12)


func test_the_placeholder_companion() -> void:
	var companion: Combatant = _load("companion").build()
	assert_eq([companion.max_hit_points, companion.armour], [12, 1])
	assert_eq(_attribute_values(companion), [12, 11, 12, 12, 12, 12])
	_assert_party_skills(companion, 10)
	_assert_weapon(companion, 1, 8, 12)


func test_the_placeholder_humanoid() -> void:
	var humanoid: Combatant = _load("humanoid").build()
	assert_eq([humanoid.max_hit_points, humanoid.armour], [8, 1])
	assert_eq(_attribute_values(humanoid), [10, 10, 10, 10, 10, 10])
	assert_eq(humanoid.skills.keys(), [&"weapon"])
	assert_eq(humanoid.skill_value(&"weapon"), 9)
	assert_eq(humanoid.skill_attribute(&"weapon"), Combatant.Attribute.STRENGTH)
	_assert_weapon(humanoid, 1, 6, 1)


func test_the_placeholder_monster() -> void:
	var definition: CombatantDefinition = _load("monster")
	var monster: Combatant = definition.build()
	assert_eq([monster.max_hit_points, monster.armour], [16, 2])
	assert_eq(_attribute_values(monster), [10, 10, 10, 10, 10, 10])
	assert_true(monster.skills.is_empty())
	assert_null(monster.weapon)
	assert_eq([definition.damage_count, definition.damage_sides], [1, 10])


func _definition() -> CombatantDefinition:
	var definition: CombatantDefinition = CombatantDefinition.new()
	definition.max_hit_points = 14
	definition.armour = 2
	definition.strength = 15
	definition.constitution = 13
	definition.agility = 12
	definition.intelligence = 9
	definition.willpower = 11
	definition.charisma = 8
	var swords: SkillDefinition = SkillDefinition.new()
	swords.attribute = Combatant.Attribute.AGILITY
	swords.value = 12
	definition.skills = {SWORDS: swords}
	definition.weapon = WeaponDefinition.new()
	definition.weapon.skill = SWORDS
	definition.weapon.damage_count = 1
	definition.weapon.damage_sides = 8
	definition.weapon.durability = 9
	return definition


func _load(who: String) -> CombatantDefinition:
	return load("res://data/combatants/placeholder_%s.tres" % who)


## In the order of Combatant.Attribute.
func _attribute_values(combatant: Combatant) -> Array[int]:
	var values: Array[int] = []
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		values.append(combatant.attributes[attribute])
	return values


func _assert_party_skills(member: Combatant, weapon_skill: int) -> void:
	assert_eq(member.skill_value(&"weapon"), weapon_skill)
	assert_eq(member.skill_attribute(&"weapon"), Combatant.Attribute.STRENGTH)
	assert_eq(member.skill_value(Combatant.EVADE), 11)
	assert_eq(member.skill_attribute(Combatant.EVADE), Combatant.Attribute.AGILITY)


func _assert_weapon(combatant: Combatant, count: int, sides: int, durability: int) -> void:
	assert_eq(combatant.weapon.skill, &"weapon")
	assert_eq(combatant.weapon.damage_count, count)
	assert_eq(combatant.weapon.damage_sides, sides)
	assert_eq(combatant.weapon.durability, durability)
