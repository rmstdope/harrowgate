extends "res://tests/unit/support/defence_test.gd"
## The hero shown as a person, as played: it walks and stands as the hero does, and takes the
## colours that the plain shape tells.

const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"


func test_its_person_walks_while_the_hero_walks_and_stands_when_it_stops() -> void:
	await wait_physics_frames(2)
	assert_eq(_movement(), PersonFigure.STAND)

	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.WALK)

	Play.key(KEY_D, false)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.STAND)


func test_its_person_stands_during_a_hop() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.WALK)

	Play.space(true)
	await wait_physics_frames(3)
	assert_eq(hero.guard.state, Guard.State.HOP)
	assert_eq(_movement(), PersonFigure.STAND)


func test_its_person_stands_when_the_hero_is_beaten() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	assert_eq(_movement(), PersonFigure.WALK)

	_blow(front, 99)
	await wait_physics_frames(3)
	assert_true(hero.is_beaten())
	assert_eq(_movement(), PersonFigure.STAND)


func test_its_person_takes_the_fumble_s_colour_while_the_fumble_holds() -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	assert_null(_wash())
	dice.load_faces([20])

	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await _until(func() -> bool: return dice.left() == 0)
	await wait_physics_frames(2)
	assert_eq(_wash().albedo_color, Color(Hero.FUMBLE_COLOR, Hero.FUMBLE_WASH))

	await _until(func() -> bool: return _wash() == null)


func test_its_person_takes_the_spent_guard_s_colour_after_a_hop() -> void:
	Play.space(true)
	await wait_physics_frames(2)
	Play.space(false)
	assert_null(_wash(), "not while it hops")

	await _until(func() -> bool: return hero.guard.state == Guard.State.SPENT)
	await wait_physics_frames(2)
	assert_eq(_wash().albedo_color, Color(Hero.SPENT_COLOR, Hero.SPENT_SHARE))

	await _until(func() -> bool: return hero.guard.state == Guard.State.DOWN)
	await wait_physics_frames(2)
	assert_null(_wash())


func _prepare_hero() -> void:
	hero.shown_as = PERSON
	hero.studio_folder = CHOSEN


## The shared movement its person is in.
func _movement() -> StringName:
	return hero.figure.player.current_animation


## What is laid over its person, or null.
func _wash() -> StandardMaterial3D:
	var skin: MeshInstance3D = hero.figure.find_children("*", "MeshInstance3D", true, false)[0]
	return skin.material_overlay as StandardMaterial3D
