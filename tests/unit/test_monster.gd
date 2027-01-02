extends "res://tests/unit/support/aim_test.gd"
## The monster: its looks and numbers, the circle it warns with, the blow that needs no roll, and
## what a critical or its own death does to it.

const MONSTER: CombatantDefinition = preload("res://data/combatants/placeholder_monster.tres")
const PURPLE: Color = Color(0.5, 0.25, 0.6)
## Its one die, against the hero's armour of 1.
const FIVE: Array[int] = [6]
const NOTHING: Array[int] = [1]
const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"

var foe: Monster
var foe_dice: LoadedDice


## A monster [param far] metres along -Z from the hero, facing it.
func _foe(far: float, studio_folder: String = "") -> void:
	foe_dice = LoadedDice.new()
	foe = Monster.new(MONSTER)
	if studio_folder != "":
		foe.show_as(PERSON, studio_folder)
	foe.prey = hero
	foe.dice = foe_dice
	foe.settle(hero.position + Vector3(0.0, 0.0, -far), PI)
	add_child_autofree(foe)
	hero.targets.append(foe)


func after_each() -> void:
	super()
	for node: Node in get_children():
		if node is OutcomeWords:
			node.free()


func _words() -> Array[OutcomeWords]:
	var up: Array[OutcomeWords] = []
	for node: Node in get_children():
		if node is OutcomeWords and not node.is_queued_for_deletion():
			up.append(node)
	return up


func _until(state: EnemyBehaviour.State) -> void:
	for tick: int in 600:
		if foe.behaviour.state == state:
			return
		await wait_physics_frames(1)
	fail_test("never got to state %d" % state)


func _until_landing() -> void:
	for tick: int in 120:
		if foe.behaviour.blow_is_due(1.0 / Engine.physics_ticks_per_second):
			return
		await wait_physics_frames(1)
	fail_test("the blow never came due")


func _strike_it(damage: int, critical: bool) -> void:
	foe.struck(Hit.new(foe.combatant, damage, not critical), hero.position, critical)


func _tall() -> float:
	return foe.body.basis.get_scale().y


func test_it_is_a_big_purple_figure_with_the_monsters_numbers_and_no_weapon() -> void:
	_foe(10.0)
	await wait_physics_frames(2)
	assert_eq(foe.color(), PURPLE)
	var capsule: CapsuleMesh = (foe.body.get_child(0) as MeshInstance3D).mesh
	assert_almost_eq(capsule.height, 2.6, 0.001)
	assert_almost_eq(capsule.radius, 0.9, 0.001)
	assert_eq(foe.body.get_child_count(), 2, "the figure and the block that marks its front")
	assert_eq(foe.combatant.max_hit_points, 16)
	assert_eq(foe.combatant.armour, 2)
	assert_almost_eq(foe.health_bar.position.y, 3.55, 0.001)
	assert_eq(foe.ring_radius, 1.3)
	assert_false(foe.mark.visible)


func test_the_ring_fits_whom_it_marks() -> void:
	_foe(4.0)
	foe.prey = null
	Play.right_stick(Vector2(0.0, -1.0).rotated(camera.rotation.y))
	await wait_physics_frames(3)
	assert_eq(hero.locked, foe)
	assert_eq(hero.mark.radius, 1.3)
	var other: Enemy = _target(Vector3(0.0, 0.0, -2.0))
	await wait_physics_frames(3)
	assert_eq(hero.locked, other)
	assert_eq(hero.mark.radius, LockMark.RADIUS)


func test_it_walks_up_at_its_own_pace_and_stops_two_point_two_metres_off() -> void:
	_foe(6.0)
	await wait_physics_frames(2)
	var from: Vector3 = foe.position
	await wait_physics_frames(30)
	assert_almost_eq(foe.position.distance_to(from), 1.2, 0.05)
	assert_gt(foe.facing().dot(Vector3.BACK), 0.99)
	await _until(EnemyBehaviour.State.WINDUP)
	assert_between(foe.position.distance_to(hero.position), 2.1, 2.21)


func test_the_whole_circle_shows_at_once_and_fills_where_it_stays() -> void:
	_foe(2.2)
	await _until(EnemyBehaviour.State.WINDUP)
	assert_true(foe.mark.filling)
	assert_almost_eq(foe.mark.global_position, foe.position, Vector3(0.001, 0.02, 0.001))
	assert_lt(foe.mark.share, 0.05)
	var at: Vector3 = foe.position
	var way: Vector3 = foe.facing()
	hero.position = Vector3(6.0, 0.0, 0.0)
	await wait_physics_frames(27)
	assert_almost_eq(foe.mark.share, 0.5, 0.04)
	assert_false(foe.mark.late)
	await wait_physics_frames(12)
	assert_true(foe.mark.late)
	assert_eq(foe.position, at)
	assert_almost_eq(foe.facing(), way, NEAR)


func test_it_rears_up_slams_down_and_is_itself_again() -> void:
	_foe(2.2)
	await _until(EnemyBehaviour.State.WINDUP)
	await _until_landing()
	assert_almost_eq(_tall(), 1.3, 0.01)
	assert_almost_eq(foe.body.position.y, 0.5, 0.01)
	await wait_physics_frames(2)
	assert_lt(_tall(), 0.85)
	assert_eq(foe.body.position.y, 0.0)
	await wait_physics_frames(20)
	assert_almost_eq(_tall(), 1.0, 0.001)


func test_a_hero_behind_it_is_hit_without_a_roll_and_told_in_red() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	hero.position = foe.position + Vector3(0.0, 0.0, -2.0)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 9)
	assert_eq(foe_dice.left(), 0)
	assert_eq(_words().size(), 1)
	assert_eq(_words()[0].text, "5")
	assert_eq(_words()[0].modulate, OutcomeWords.RED)
	assert_eq(_words()[0].font_size, OutcomeWords.MIDDLE)
	assert_almost_eq(_words()[0].position.x, hero.position.x, 0.001)
	assert_ne(hero.color(), Hero.BODY_COLOR)
	assert_false(foe.mark.filling)
	assert_true(foe.mark.visible, "flashing")


func test_a_hero_who_walked_out_gets_no_word_and_the_ground_still_flashes() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	hero.position = foe.position + Vector3(3.1, 0.0, 0.0)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(foe_dice.left(), 1)
	assert_eq(_words().size(), 0)
	assert_true(foe.mark.visible)
	await wait_physics_frames(20)
	assert_false(foe.mark.visible)


func test_a_hero_who_walks_in_before_it_is_full_is_hit() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	var inside: Vector3 = hero.position
	hero.position = foe.position + Vector3(5.0, 0.0, 0.0)
	await wait_physics_frames(30)
	hero.position = inside
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 9)


func test_armour_taking_it_all_is_said_and_nothing_flashes() -> void:
	_foe(2.2)
	foe_dice.load_faces(NOTHING)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(_words()[0].text, "No damage")
	assert_eq(_words()[0].font_size, OutcomeWords.SMALL)
	assert_eq(hero.color(), Hero.BODY_COLOR)


func test_more_than_was_left_is_told_whole_and_a_beaten_hero_is_left_alone() -> void:
	_foe(2.2)
	hero.combatant.hit_points = 2
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(_words()[0].text, "5")
	assert_eq(hero.combatant.hit_points, 0)


func test_a_hero_beaten_while_it_fills_gets_a_blow_that_does_nothing() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	hero.struck(Hit.new(hero.combatant, 100, true), Vector3.ZERO)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_true(foe.mark.visible)
	assert_eq(_words().size(), 0)
	assert_eq(foe_dice.left(), 1)


func test_it_stands_still_after_the_blow() -> void:
	_foe(2.2)
	await _until(EnemyBehaviour.State.RECOVERY)
	var at: Vector3 = foe.position
	hero.position = Vector3(6.0, 0.0, 0.0)
	await wait_physics_frames(74)
	assert_eq(foe.position, at)
	await wait_physics_frames(12)
	assert_ne(foe.position, at)


func test_an_ordinary_hit_leaves_the_mark_filling() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	_strike_it(6, false)
	assert_eq(foe.combatant.hit_points, 12)
	assert_true(foe.mark.filling)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 9)


func test_a_critical_takes_the_mark_away_and_it_reels_at_its_own_height() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	await wait_physics_frames(30)
	var at: Vector3 = foe.position
	_strike_it(6, true)
	assert_false(foe.mark.visible, "at once, with no flash")
	await wait_physics_frames(24)
	assert_almost_eq(foe.position, at + Vector3(0.0, 0.0, -0.5), NEAR)
	assert_almost_eq(_tall(), 1.0, 0.001)
	assert_eq(foe.body.position.y, 0.0)
	assert_lt(foe.body.global_basis.y.z, -0.1, "leaning away from the hero")
	await wait_physics_frames(48)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.REELING)
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(foe_dice.left(), 1)
	await wait_physics_frames(12)
	assert_ne(foe.behaviour.state, EnemyBehaviour.State.REELING)


func test_beaten_while_it_fills_the_mark_goes_and_the_blow_never_comes() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	await wait_physics_frames(30)
	_strike_it(100, false)
	assert_false(foe.mark.visible)
	assert_eq(foe.body.position.y, 0.0)
	await wait_physics_frames(60)
	assert_eq(hero.combatant.hit_points, 14)
	assert_false(foe.mark.visible)
	assert_false(foe.visible)


func test_beaten_in_the_very_moment_of_the_blow_it_still_lands() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	await _until(EnemyBehaviour.State.WINDUP)
	await _until_landing()
	_strike_it(100, false)
	await wait_physics_frames(2)
	assert_eq(hero.combatant.hit_points, 9)
	assert_true(foe.mark.visible, "flashing")
	assert_eq(foe.body.position.y, 0.0)


func test_given_up_it_walks_home_whole_and_stood_again_it_is_as_built() -> void:
	_foe(6.0)
	_strike_it(6, false)
	await wait_physics_frames(30)
	hero.position = Vector3(0.0, 0.0, 10.0)
	await _until(EnemyBehaviour.State.WAITING)
	assert_eq(foe.position, foe.home)
	assert_eq(foe.combatant.hit_points, 16)
	hero.position = foe.home + Vector3(0.0, 0.0, 2.2)
	await _until(EnemyBehaviour.State.WINDUP)
	await wait_physics_frames(20)
	foe.stand_again()
	assert_false(foe.mark.visible)
	assert_eq(foe.body.position, Vector3.ZERO)
	assert_almost_eq(_tall(), 1.0, 0.001)


func test_the_person_it_is_shown_as_rears_up_and_slams_down_with_it() -> void:
	_foe(2.2, CHOSEN)
	foe_dice.load_faces(NOTHING)
	await _until_landing()
	var figure: PersonFigure = foe.figure
	assert_almost_eq(figure.global_basis.get_scale().y, Monster.REAR, 0.01, "reared up")
	assert_almost_eq(figure.global_position.y - foe.global_position.y, Monster.RISE, 0.01)

	await _until(EnemyBehaviour.State.RECOVERY)
	assert_lt(figure.global_basis.get_scale().y, 0.8, "slammed down")
	assert_almost_eq(figure.global_position.y, foe.global_position.y, 0.001)

	await wait_physics_frames(30)
	assert_almost_eq(figure.global_basis.get_scale().y, 1.0, 0.001)


func test_a_hero_hit_in_a_fumble_stays_in_it() -> void:
	_foe(2.2)
	foe_dice.load_faces(FIVE)
	_point_at(foe.position)
	await _until(EnemyBehaviour.State.WINDUP)
	dice.load_faces([20])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 9)
	await wait_physics_frames(15)
	assert_eq(hero.color(), Hero.FUMBLE_COLOR)
