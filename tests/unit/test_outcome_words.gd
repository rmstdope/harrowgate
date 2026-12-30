extends GutTest
## The words that rise, one row of the agreed table each.

const LoadedDice := preload("res://tests/unit/support/loaded_dice.gd")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const GREY: Color = Color("b9b9b9")

var dice: LoadedDice


func before_each() -> void:
	dice = LoadedDice.new()


## The hero's d20 and damage dice, against a fresh humanoid: 8 hit points, armour 1.
func _words(faces: Array[int]) -> OutcomeWords:
	dice.load_faces(faces)
	var attack: Attack = Attack.roll(HERO.build(), HUMANOID.build(), dice)
	if attack.hit != null:
		attack.hit.apply()
	return autofree(OutcomeWords.new(attack))


func _assert_words(words: OutcomeWords, text: String, color: Color, size: int) -> void:
	assert_eq(words.text, text)
	assert_eq(words.modulate, color, text)
	assert_eq(words.font_size, size, text)
	assert_eq(words.outline_modulate, Color.BLACK)
	assert_gt(words.outline_size, 0)


func test_a_miss_is_small_and_grey() -> void:
	_assert_words(_words([19]), "Miss", GREY, 52)


func test_a_hit_is_the_damage_past_armour_white() -> void:
	_assert_words(_words([5, 6]), "5", Color.WHITE, 72)


func test_damage_beyond_what_was_left_is_still_shown_in_full() -> void:
	# A critical rolls two dice: 16, less 1, against 8 hit points.
	_assert_words(_words([1, 8, 8]), "Critical 15", Color("ffd933"), 110)


func test_a_hit_armour_takes_whole_says_no_damage_like_a_miss() -> void:
	_assert_words(_words([5, 1]), "No damage", GREY, 52)


func test_a_fumble_is_orange() -> void:
	_assert_words(_words([20]), "Fumble", Color("ffa040"), 72)
	assert_true(OutcomeWords.over_the_striker(SkillCheck.Outcome.FUMBLE))
	assert_false(OutcomeWords.over_the_striker(SkillCheck.Outcome.FAILURE))


func test_what_a_blow_did_to_the_hero_is_told_in_light_red() -> void:
	var red: Color = Color("ff6a55")
	_assert_words(_at_hero([5, 5]), "4", red, 72)
	_assert_words(_at_hero([1, 4, 4]), "Critical 7", red, 110)
	_assert_words(_at_hero([15]), "Miss", GREY, 52)
	_assert_words(_at_hero([5, 1]), "No damage", GREY, 52)
	_assert_words(_at_hero([20]), "Fumble", Color("ffa040"), 72)


## The enemy's d20 and damage dice, against a fresh hero: armour 1.
func _at_hero(faces: Array[int]) -> OutcomeWords:
	dice.load_faces(faces)
	var attack: Attack = Attack.roll(HUMANOID.build(), HERO.build(), dice)
	return autofree(OutcomeWords.new(attack, true))


func test_the_words_rise_fade_in_the_second_half_and_are_gone() -> void:
	var words: OutcomeWords = OutcomeWords.new(_attack_missing())
	words.position = Vector3(1.0, 2.75, 2.0)
	add_child_autofree(words)
	await wait_seconds(0.3)
	assert_gt(words.position.y, 3.0)
	assert_eq(words.position.x, 1.0)
	assert_eq(words.modulate.a, 1.0)
	await wait_seconds(0.4)
	assert_lt(words.modulate.a, 0.8)
	assert_eq(words.outline_modulate.a, words.modulate.a)
	await wait_seconds(0.35)
	assert_false(is_instance_valid(words))


func test_newer_words_are_drawn_in_front_of_older_ones() -> void:
	var older: OutcomeWords = autofree(OutcomeWords.new(_attack_missing()))
	var newer: OutcomeWords = autofree(OutcomeWords.new(_attack_missing()))
	assert_true(older.no_depth_test)
	assert_gt(newer.outline_render_priority, older.render_priority)
	assert_gt(older.render_priority, older.outline_render_priority)


## Also after very many words, with only the last two up at any time.
func test_the_newer_stays_in_front_however_many_words_have_been() -> void:
	var older: OutcomeWords = OutcomeWords.new(_attack_missing())
	for number: int in 150:
		var newer: OutcomeWords = OutcomeWords.new(_attack_missing())
		assert_gt(newer.outline_render_priority, older.render_priority, str(number))
		older.free()
		older = newer
	older.free()


func _attack_missing() -> Attack:
	dice.load_faces([19])
	return Attack.roll(HERO.build(), HUMANOID.build(), dice)


func test_a_blow_with_no_roll_is_its_damage_in_red_or_none() -> void:
	var hurt: OutcomeWords = autofree(OutcomeWords.of_blow(Hit.new(HERO.build(), 6, true)))
	_assert_words(hurt, "5", OutcomeWords.RED, 72)
	var held: OutcomeWords = autofree(OutcomeWords.of_blow(Hit.new(HERO.build(), 1, true)))
	_assert_words(held, "No damage", GREY, 52)


func test_a_defence_that_worked_is_said_in_light_blue() -> void:
	var blue: Color = Color("8fd0ff")
	_assert_words(_defended([5, 5], [3], true), "Parried", blue, 72)
	_assert_words(_defended([5, 5], [3], false), "Dodged", blue, 72)


func test_a_defence_that_failed_is_said_with_the_damage_in_light_red() -> void:
	var red: Color = Color("ff6a55")
	_assert_words(_defended([5, 5], [19], true), "Parry failed 4", red, 72)
	_assert_words(_defended([5, 5], [19], false), "Dodge failed 4", red, 72)


func test_a_failed_defence_against_what_armour_takes_whole_says_no_damage() -> void:
	_assert_words(_defended([5, 1], [19], true), "No damage", GREY, 52)


func test_a_monsters_blow_that_is_dodged_or_not_is_told_the_same_way() -> void:
	var stopped: Hit = Hit.new(HERO.build(), 6, true)
	dice.load_faces([3])
	var dodged: Defence = Defence.dodge(stopped, dice)
	var blue: Color = Color("8fd0ff")
	_assert_words(autofree(OutcomeWords.of_blow(stopped, dodged)), "Dodged", blue, 72)
	var landed: Hit = Hit.new(HERO.build(), 6, true)
	dice.load_faces([19])
	var failed: Defence = Defence.parry(landed, dice)
	var words: OutcomeWords = autofree(OutcomeWords.of_blow(landed, failed, true))
	_assert_words(words, "Parry failed 5", OutcomeWords.RED, 72)


func test_a_parry_up_against_a_blow_that_cannot_be_parried_says_so() -> void:
	var landed: Hit = Hit.telegraphed(HERO.build(), 1, 6, dice_showing([6]))
	var words: OutcomeWords = autofree(OutcomeWords.of_blow(landed, null, true))
	_assert_words(words, "Cannot be parried 5", OutcomeWords.RED, 72)


func dice_showing(faces: Array[int]) -> LoadedDice:
	dice.load_faces(faces)
	return dice


func test_a_worn_out_weapon_is_said_in_orange() -> void:
	_assert_words(autofree(OutcomeWords.worn_out()), "Weapon worn out", Color("ffa040"), 72)


## The enemy's blow at a fresh hero, parried or dodged with [param roll] on the d20.
func _defended(blow: Array[int], roll: Array[int], parried: bool) -> OutcomeWords:
	dice.load_faces(blow)
	var attack: Attack = Attack.roll(HUMANOID.build(), HERO.build(), dice)
	dice.load_faces(roll)
	var defence: Defence = (
		Defence.parry(attack.hit, dice) if parried else Defence.dodge(attack.hit, dice)
	)
	return autofree(OutcomeWords.new(attack, true, null, defence, parried))
