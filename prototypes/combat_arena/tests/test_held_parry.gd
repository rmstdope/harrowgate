extends GutTest
## Tests of the held parry as the player uses it [D74].

const ARENA: PackedScene = preload("res://prototypes/combat_arena/arena.tscn")


func after_each() -> void:
	for action: String in ["parry", "dodge", "move_right"]:
		Input.action_release(action)


func test_dodge_can_be_made_out_of_a_held_parry() -> void:
	var hero: ArenaHero = await _hero_alone()
	Input.action_press("parry")
	await wait_physics_frames(3)
	assert_eq(hero.state, ArenaPartyMember.State.PARRY)
	Input.action_press("dodge")
	await wait_physics_frames(2)
	assert_eq(hero.state, ArenaPartyMember.State.DODGE)


func test_hero_moves_at_the_parry_speed_while_parrying() -> void:
	var hero: ArenaHero = await _hero_alone()
	Input.action_press("parry")
	await wait_physics_frames(3)
	var start: Vector3 = hero.global_position
	Input.action_press("move_right")
	await wait_physics_frames(30)
	var moved: float = hero.global_position.distance_to(start)
	var expected: float = ArenaTuning.HERO_SPEED * ArenaTuning.PARRY_MOVE_FACTOR * 0.5
	assert_almost_eq(moved, expected, 0.3)
	assert_eq(hero.state, ArenaPartyMember.State.PARRY)


## An arena with no enemies in it, so nothing interferes with the hero.
func _hero_alone() -> ArenaHero:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	await wait_physics_frames(2)
	var enemies: Node3D = arena.get("enemies")
	for child: Node in enemies.get_children():
		child.free()
	(arena.get("companion") as Node).free()
	arena.set_process(false)
	return arena.get("hero")
