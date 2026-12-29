extends GutTest

const SWORDS: StringName = &"placeholder_swords"
const UNUSED: StringName = &"placeholder_unused"


func test_a_noted_skill_rises_by_one_when_the_die_is_above_its_value() -> void:
	var combatant: Combatant = _combatant(9)
	combatant.note_skill_rolled(SWORDS)
	var checks: Array[ImprovementCheck] = combatant.check_for_improvement(_dice_showing(10))
	assert_eq(combatant.skill_value(SWORDS), 10)
	assert_eq(checks.size(), 1)
	assert_eq(checks[0].combatant, combatant)
	assert_eq([checks[0].skill, checks[0].face, checks[0].rose], [SWORDS, 10, true])


func test_a_die_at_or_under_the_value_raises_nothing() -> void:
	for face: int in [1, 8, 9]:
		var combatant: Combatant = _combatant(9)
		combatant.note_skill_rolled(SWORDS)
		var checks: Array[ImprovementCheck] = combatant.check_for_improvement(_dice_showing(face))
		assert_eq(combatant.skill_value(SWORDS), 9)
		assert_eq([checks[0].face, checks[0].rose], [face, false])


func test_a_skill_rises_to_18_and_no_further() -> void:
	var combatant: Combatant = _combatant(17)
	combatant.note_skill_rolled(SWORDS)
	combatant.check_for_improvement(_dice_showing(20))
	assert_eq(combatant.skill_value(SWORDS), 18)
	combatant.note_skill_rolled(SWORDS)
	var checks: Array[ImprovementCheck] = combatant.check_for_improvement(_dice_showing(20))
	assert_eq(combatant.skill_value(SWORDS), 18)
	assert_eq([checks[0].face, checks[0].rose], [20, false])


func test_a_skill_not_rolled_gets_no_check() -> void:
	var combatant: Combatant = _combatant(9)
	var dice: Dice = Dice.new(7)
	assert_eq(combatant.check_for_improvement(dice).size(), 0)
	assert_eq(dice.roll(1000), Dice.new(7).roll(1000), "No die is rolled.")


func test_a_skill_rolled_twice_gets_one_check_and_the_memory_clears() -> void:
	var combatant: Combatant = _combatant(9)
	SkillRoll.roll(combatant, SWORDS, Dice.new(7))
	SkillRoll.roll(combatant, SWORDS, Dice.new(7))
	assert_eq(combatant.check_for_improvement(Dice.new(7)).size(), 1)
	assert_eq(combatant.check_for_improvement(Dice.new(7)).size(), 0)


func test_an_exerted_re_roll_gets_one_check() -> void:
	var combatant: Combatant = _combatant(9)
	var roll: SkillRoll = SkillRoll.roll(
		combatant, SWORDS, _dice_showing(15), Combatant.Attribute.CHARISMA
	)
	assert_true(roll.exerted)
	assert_eq(combatant.check_for_improvement(Dice.new(7)).size(), 1)


func test_an_attack_a_parry_and_a_dodge_are_each_checked() -> void:
	var attacker: Combatant = _combatant(9)
	var parrier: Combatant = _combatant(9)
	var dodger: Combatant = _combatant(9)
	Attack.roll(attacker, parrier, Dice.new(7))
	Defence.parry(Hit.new(parrier, 3, true), Dice.new(7))
	Defence.dodge(Hit.new(dodger, 3, true), Dice.new(7))
	assert_eq(_checked_skills(attacker), [SWORDS])
	assert_eq(_checked_skills(parrier), [SWORDS])
	assert_eq(_checked_skills(dodger), [Combatant.EVADE])


func test_a_death_roll_and_a_refused_parry_are_not_checked() -> void:
	var combatant: Combatant = _combatant(9)
	combatant.weapon.durability = 0
	assert_null(Defence.parry(Hit.new(combatant, 3, true), Dice.new(7)))
	combatant.hit_points = 0
	combatant.death_roll(Dice.new(7))
	assert_eq(_checked_skills(combatant), [])


func test_a_full_rest_reports_each_check_of_each_member() -> void:
	var first: Combatant = _combatant(9)
	var second: Combatant = _combatant(9)
	first.note_skill_rolled(Combatant.EVADE)
	first.note_skill_rolled(SWORDS)
	second.note_skill_rolled(SWORDS)
	var twin: Dice = Dice.new(7)
	var checks: Array[ImprovementCheck] = Party.new([first, second]).take_full_rest(Dice.new(7))
	assert_eq(checks.size(), 3)
	var expected: Array = [[first, Combatant.EVADE], [first, SWORDS], [second, SWORDS]]
	for index: int in checks.size():
		var check: ImprovementCheck = checks[index]
		var face: int = twin.roll(20)
		assert_eq([check.combatant, check.skill], expected[index])
		assert_eq([check.face, check.rose], [face, face > 9])
		assert_eq(check.combatant.skill_value(check.skill), 10 if face > 9 else 9)


func test_a_second_full_rest_with_no_rolls_in_between_makes_no_checks() -> void:
	var member: Combatant = _combatant(9)
	member.note_skill_rolled(SWORDS)
	var party: Party = Party.new([member])
	party.take_full_rest(Dice.new(7))
	assert_eq(party.take_full_rest(Dice.new(7)).size(), 0)


func test_a_dead_member_gets_no_check() -> void:
	var member: Combatant = _combatant(9)
	member.note_skill_rolled(SWORDS)
	member.hit_points = 0
	member.death_failures = Combatant.DEATH_ROLLS_NEEDED
	assert_eq(Party.new([member]).take_full_rest(Dice.new(7)).size(), 0)


func test_a_breather_and_a_camp_rest_keep_the_memory() -> void:
	var member: Combatant = _combatant(9)
	member.note_skill_rolled(SWORDS)
	var party: Party = Party.new([member])
	party.supplies = 1
	party.take_breather(Dice.new(7))
	party.take_camp_rest()
	assert_eq(party.take_full_rest(Dice.new(7)).size(), 1)


func test_a_rise_does_not_reach_a_combatant_made_from_the_same_table() -> void:
	var attributes: Dictionary[Combatant.Attribute, int] = _combatant(9).attributes
	var skills: Dictionary[StringName, Skill] = {SWORDS: Skill.new(Combatant.Attribute.STRENGTH, 9)}
	var weapon: Weapon = Weapon.new(SWORDS, 1, 8, 12)
	var first: Combatant = Combatant.new(14, 0, attributes, skills, weapon)
	var second: Combatant = Combatant.new(14, 0, attributes, skills, weapon)
	first.note_skill_rolled(SWORDS)
	first.check_for_improvement(_dice_showing(10))
	assert_eq(first.skill_value(SWORDS), 10)
	assert_eq(second.skill_value(SWORDS), 9)


func _checked_skills(combatant: Combatant) -> Array[StringName]:
	var skills: Array[StringName] = []
	for check: ImprovementCheck in combatant.check_for_improvement(Dice.new(7)):
		skills.append(check.skill)
	return skills


func _dice_showing(face: int) -> Dice:
	for rng_seed: int in 1000:
		if Dice.new(rng_seed).roll(20) == face:
			return Dice.new(rng_seed)
	fail_test("No seed rolls %d." % face)
	return Dice.new(0)


func _combatant(skill_value: int) -> Combatant:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		attributes[attribute] = 12
	var skills: Dictionary[StringName, Skill] = {
		SWORDS: Skill.new(Combatant.Attribute.STRENGTH, skill_value),
		Combatant.EVADE: Skill.new(Combatant.Attribute.AGILITY, skill_value),
		UNUSED: Skill.new(Combatant.Attribute.CHARISMA, skill_value),
	}
	return Combatant.new(14, 0, attributes, skills, Weapon.new(SWORDS, 1, 8, 12))
