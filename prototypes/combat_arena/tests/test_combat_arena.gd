extends GutTest
## Smoke tests for the grey-box arena: it starts, the hero moves and an attack can kill.

const ARENA: PackedScene = preload("res://prototypes/combat_arena/arena.tscn")


func after_each() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "attack"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func test_arena_starts_with_a_hero_and_a_pack() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	await wait_physics_frames(2)
	var hero: ArenaHero = arena.get("hero")
	assert_almost_eq(hero.global_position, Vector3.ZERO, Vector3.ONE * 0.01)
	var enemies: Node3D = arena.get("enemies")
	assert_eq(enemies.get_child_count(), _size_of(ArenaTuning.PACKS[0]))


func test_pack_returns_after_all_are_dead() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	for child: Node in enemies.get_children():
		child.free()
	await wait_seconds(ArenaTuning.PACK_RESPAWN_DELAY + 0.3)
	assert_eq(enemies.get_child_count(), _size_of(ArenaTuning.PACKS[0]))


func test_start_over_button_brings_each_pack_in_turn() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	for turn: int in ArenaTuning.PACKS.size() + 1:
		var pack: Vector2i = ArenaTuning.PACKS[(turn + 1) % ArenaTuning.PACKS.size()]
		arena.call("start_over_with_the_next_pack")
		await wait_seconds(ArenaTuning.PACK_RESPAWN_DELAY + 0.3)
		var monsters: int = 0
		for child: Node in enemies.get_children():
			if (child as ArenaEnemy).kind == ArenaEnemy.Kind.MONSTER:
				monsters += 1
		assert_eq(enemies.get_child_count(), _size_of(pack))
		assert_eq(monsters, pack.y)


func test_pack_arrives_inside_the_walls_when_the_hero_is_in_a_corner() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	for child: Node in enemies.get_children():
		child.free()
	var corner: float = -ArenaTuning.ARENA_HALF_SIZE + 1.0
	hero.position = Vector3(corner, 0.0, corner)
	arena.call("_spawn_pack")
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child
		assert_lt(absf(enemy.position.x), ArenaTuning.ARENA_HALF_SIZE - 1.0)
		assert_lt(absf(enemy.position.z), ArenaTuning.ARENA_HALF_SIZE - 1.0)


func test_hero_moves_while_a_direction_is_held() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	await wait_physics_frames(2)
	var start: Vector3 = hero.global_position
	Input.action_press("move_right")
	await wait_physics_frames(30)
	Input.action_release("move_right")
	var moved: float = hero.global_position.distance_to(start)
	assert_almost_eq(moved, ArenaTuning.HERO_SPEED * 0.5, 0.5)
	assert_almost_eq(hero.global_position.y, start.y, 0.01)


func test_strikes_kill_an_enemy_in_reach() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	var enemy: ArenaEnemy = enemies.get_child(0)
	enemy.global_position = hero.global_position + Vector3(0.0, 0.0, -1.5)
	hero.facing = Vector3.FORWARD
	var strikes: int = 0
	while enemy.hit_points > 0 and strikes < 200:
		assert_not_null(hero.strike())
		strikes += 1
	assert_eq(enemy.hit_points, 0)
	assert_true(enemy.is_queued_for_deletion())


func test_strike_reaches_nothing_behind_the_hero() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child
		enemy.global_position = hero.global_position + Vector3(0.0, 0.0, 1.5)
	hero.facing = Vector3.FORWARD
	assert_null(hero.strike())


func test_enemies_close_in_on_the_hero() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	var enemy: ArenaEnemy = enemies.get_child(0)
	var before: float = enemy.global_position.distance_to(hero.global_position)
	await wait_physics_frames(30)
	var after: float = enemy.global_position.distance_to(hero.global_position)
	assert_lt(after, before - 1.0)


func test_enemies_hurt_a_hero_who_stands_still() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	watch_signals(hero)
	var frames: int = 0
	while get_signal_emit_count(hero, "changed") == 0 and frames < 1800:
		await wait_physics_frames(30)
		frames += 30
	assert_signal_emitted(hero, "changed")


func test_telegraphed_attack_hits_a_hero_in_its_area() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	await wait_physics_frames(2)
	var monster: ArenaEnemy = _lone_monster(arena)
	hero.armour = 0
	monster.global_position = hero.global_position + Vector3(0.0, 0.0, 3.0)
	monster.facing = Vector3.FORWARD
	monster.begin_attack()
	monster.land_attack()
	assert_lt(hero.hit_points, hero.max_hit_points)


func test_telegraphed_attack_misses_a_hero_who_left_its_area() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	await wait_physics_frames(2)
	var monster: ArenaEnemy = _lone_monster(arena)
	hero.armour = 0
	monster.global_position = hero.global_position + Vector3(0.0, 0.0, 3.0)
	monster.facing = Vector3.FORWARD
	monster.begin_attack()
	hero.global_position += Vector3(4.0, 0.0, 0.0)
	monster.land_attack()
	assert_eq(hero.hit_points, hero.max_hit_points)


func test_gamepad_locks_on_to_a_near_enemy_and_not_a_far_one() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	await wait_physics_frames(2)
	(arena.get("companion") as Node).free()
	var monster: ArenaEnemy = _lone_monster(arena)
	monster.set_physics_process(false)
	hero.using_gamepad = true
	hero.facing = Vector3.FORWARD

	monster.global_position = hero.global_position + Vector3(1.5, 0.0, -3.0)
	await wait_physics_frames(2)
	assert_eq(hero.locked_on, monster)
	var to_monster: Vector3 = monster.global_position - hero.global_position
	assert_lt(rad_to_deg(hero.facing.angle_to(to_monster)), 1.0)

	hero.facing = Vector3.FORWARD
	monster.global_position = hero.global_position + Vector3(1.5, 0.0, -9.0)
	await wait_physics_frames(2)
	assert_null(hero.locked_on)
	assert_almost_eq(hero.facing, Vector3.FORWARD, Vector3.ONE * 0.01)


## Removes every enemy but one monster and returns it.
func _lone_monster(arena: Node3D) -> ArenaEnemy:
	var enemies: Node3D = arena.get("enemies")
	var monster: ArenaEnemy = null
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child
		if monster == null and enemy.kind == ArenaEnemy.Kind.MONSTER:
			monster = enemy
		else:
			enemy.free()
	return monster


func _size_of(pack: Vector2i) -> int:
	return pack.x + pack.y
