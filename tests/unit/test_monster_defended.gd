extends "res://tests/unit/support/defence_test.gd"
## The monster's marked blow at a hero who holds a parry or dodges [D17, D92]: there is no attack
## roll, the dodge is rolled all the same, and no parry is.

const MONSTER: CombatantDefinition = preload("res://data/combatants/placeholder_monster.tres")

var monster: Monster
var foe_dice: LoadedDice


## A monster straight ahead of the hero, or behind it, whose damage die shows [param face]; the
## hero's armour takes 1 of it.
func _monster(way: Vector3, face: int = 6) -> void:
	foe_dice = LoadedDice.new()
	foe_dice.load_faces([face])
	monster = Monster.new(MONSTER)
	monster.prey = hero
	monster.dice = foe_dice
	monster.settle(hero.position + way.normalized() * 2.0, 0.0)
	add_child_autofree(monster)


func _until_the_blow() -> void:
	for tick: int in 600:
		if foe_dice.left() == 0:
			return
		await wait_physics_frames(1)
	fail_test("no blow came")


func _parry_up_against(way: Vector3, face: int = 6) -> void:
	_point_at(front)
	Play.right_click(true)
	await wait_physics_frames(2)
	_monster(way, face)


func test_a_held_parry_does_not_stop_the_marked_blow_and_says_why() -> void:
	dice.load_faces(STOPS)
	await _parry_up_against(front)
	await _until_the_blow()
	assert_eq(dice.left(), 1, "no parry is rolled")
	assert_eq(hero.combatant.hit_points, 9)
	assert_eq(hero.combatant.weapon.durability, 12)
	assert_true(hero.is_parrying(), "the parry stays up")
	assert_eq(_words(), ["Cannot be parried 5"] as Array[String])
	assert_eq(_sparks(), 0)


func test_the_words_are_the_same_with_the_back_to_the_monster() -> void:
	dice.load_faces(STOPS)
	await _parry_up_against(behind)
	await _until_the_blow()
	assert_eq(dice.left(), 1)
	assert_eq(_words(), ["Cannot be parried 5"] as Array[String])


func test_a_blow_that_beats_a_parrying_hero_says_why_and_drops_the_parry() -> void:
	hero.combatant.hit_points = 5
	await _parry_up_against(front)
	await _until_the_blow()
	assert_true(hero.is_beaten())
	assert_false(hero.is_parrying())
	assert_eq(_words(), ["Cannot be parried 5"] as Array[String])


func test_a_blow_armour_takes_whole_says_no_damage_to_a_parrying_hero() -> void:
	dice.load_faces(STOPS)
	await _parry_up_against(front, 1)
	await _until_the_blow()
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(_words(), ["No damage"] as Array[String])


func test_a_blow_with_no_parry_up_is_the_plain_number() -> void:
	_monster(front)
	await _until_the_blow()
	assert_eq(_words(), ["5"] as Array[String])


func test_a_hop_that_stays_in_the_circle_is_rolled_against() -> void:
	dice.load_faces(STOPS)
	_monster(front)
	await wait_physics_frames(2)
	while monster.behaviour.state != EnemyBehaviour.State.WINDUP:
		await wait_physics_frames(1)
	while monster.behaviour.left() > 0.05:
		await wait_physics_frames(1)
	Play.space(true)
	await _until_the_blow()
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(_words(), ["Dodged"] as Array[String])


func _sparks() -> int:
	return get_children().filter(func(node: Node) -> bool: return node is Spark).size()
