extends GutTest
## Tests of what a party member can do in the arena: parry, dodge, dying and the save.

const ARENA: PackedScene = preload("res://prototypes/combat_arena/arena.tscn")


func test_member_at_zero_hit_points_is_dying_and_enemies_leave_them_alone() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var companion: ArenaCompanion = arena.get("companion")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	hero.take_damage(99)
	assert_eq(hero.state, ArenaPartyMember.State.DYING)
	assert_false(hero.is_up())
	var enemy: ArenaEnemy = enemies.get_child(0)
	assert_eq(enemy.target(), companion)
	companion.take_damage(99)
	assert_null(enemy.target())


func test_three_good_death_rolls_bring_the_member_back_at_one_hit_point() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.dice = _dice_without(20)
	hero.constitution = 19
	hero.take_damage(99)
	for _roll: int in 3:
		hero.death_roll()
	assert_eq(hero.state, ArenaPartyMember.State.READY)
	assert_eq(hero.hit_points, 1)


func test_three_bad_death_rolls_kill_and_the_arena_starts_over() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var companion: ArenaCompanion = arena.get("companion")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	hero.dice = _dice_without(1)
	hero.constitution = 0
	companion.take_damage(99)
	hero.take_damage(99)
	watch_signals(hero)
	for _roll: int in 3:
		hero.death_roll()
	assert_signal_emitted(hero, "died")
	# The hero's death restores the whole party and removes the pack.
	assert_eq(hero.hit_points, hero.max_hit_points)
	assert_true(companion.is_up())
	await wait_physics_frames(2)
	assert_eq(enemies.get_child_count(), 0)


func test_companion_saves_a_dying_hero_by_standing_guard() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	await wait_physics_frames(2)
	for child: Node in (arena.get("enemies") as Node3D).get_children():
		child.free()
	arena.set_process(false)
	hero.take_damage(99)
	# Time to walk over, plus the save itself; less than the first death roll.
	await wait_physics_frames(ceili((ArenaTuning.SAVE_TIME + 0.8) * 60.0))
	assert_eq(hero.state, ArenaPartyMember.State.READY)
	assert_eq(hero.hit_points, 1)
	assert_eq(hero.death_successes + hero.death_failures, 0)


func test_companion_does_not_fight_while_an_ally_is_dying() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var companion: ArenaCompanion = arena.get("companion")
	var enemies: Node3D = arena.get("enemies")
	await wait_physics_frames(2)
	arena.set_process(false)
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child
		enemy.set_physics_process(false)
		enemy.global_position = companion.global_position + Vector3(1.2, 0.0, 0.0)
	hero.take_damage(99)
	await wait_physics_frames(20)
	assert_ne(companion.state, ArenaPartyMember.State.WINDUP)
	assert_ne(companion.state, ArenaPartyMember.State.RECOVERY)


func test_save_starts_over_when_the_guard_is_hit() -> void:
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var companion: ArenaCompanion = arena.get("companion")
	await wait_physics_frames(2)
	for child: Node in (arena.get("enemies") as Node3D).get_children():
		child.free()
	arena.set_process(false)
	hero.take_damage(99)
	await wait_physics_frames(ceili((ArenaTuning.SAVE_TIME * 0.5 + 0.6) * 60.0))
	assert_gt(hero.save_progress, 0.5)
	companion.receive_hit(1)
	await wait_physics_frames(3)
	assert_lt(hero.save_progress, 0.1)
	assert_eq(hero.state, ArenaPartyMember.State.DYING)


func test_hit_outside_a_window_lands() -> void:
	var hero: ArenaHero = await _hero_alone()
	assert_eq(hero.receive_hit(3), ArenaPartyMember.HitResult.LANDED)
	assert_eq(hero.hit_points, hero.max_hit_points - 3 + hero.armour)


func test_parry_rolls_against_the_weapon_skill_and_wears_the_weapon_when_it_stops_a_hit() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.weapon_skill = 19
	hero.armour = 0
	hero.durability = 100
	var parried: int = 0
	hero.begin_parry()
	for _try: int in 40:
		var hit_points: int = hero.hit_points
		var durability: int = hero.durability
		if hero.receive_hit(1) == ArenaPartyMember.HitResult.PARRIED:
			parried += 1
			assert_eq(hero.hit_points, hit_points)
			assert_eq(hero.durability, durability - 1)
		else:
			assert_eq(hero.hit_points, hit_points - 1)
			assert_eq(hero.durability, durability)
		hero.hit_points = hero.max_hit_points
	assert_gt(parried, 30)
	assert_eq(hero.state, ArenaPartyMember.State.PARRY)


func test_parry_holds_while_the_button_is_held_and_keeps_the_hero_from_attacking() -> void:
	var hero: ArenaHero = await _hero_alone()
	Input.action_press("parry")
	Input.action_press("attack")
	# Well past the length of the timed window the parry used to have.
	await wait_physics_frames(60)
	assert_eq(hero.state, ArenaPartyMember.State.PARRY)
	Input.action_release("parry")
	await wait_physics_frames(3)
	assert_true(hero.state in [ArenaPartyMember.State.WINDUP, ArenaPartyMember.State.RECOVERY])
	Input.action_release("attack")


func test_parry_drops_when_it_spends_the_last_durability() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.dice = _dice_without(20)
	hero.weapon_skill = 19
	hero.durability = 1
	hero.begin_parry()
	assert_eq(hero.receive_hit(1), ArenaPartyMember.HitResult.PARRIED)
	assert_eq(hero.durability, 0)
	assert_eq(hero.state, ArenaPartyMember.State.READY)


func test_failed_dodge_lets_the_hit_land() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.evade_skill = 0
	var landed: int = 0
	for _try: int in 40:
		hero.begin_dodge(Vector3.ZERO)
		if hero.receive_hit(1) == ArenaPartyMember.HitResult.LANDED:
			landed += 1
		hero.restore()
	assert_gt(landed, 30)
	assert_eq(hero.durability, hero.definition.weapon.durability)


func test_critical_cannot_be_defended() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.weapon_skill = 19
	hero.begin_parry()
	assert_eq(hero.receive_hit(3, true), ArenaPartyMember.HitResult.LANDED)
	assert_eq(hero.durability, hero.definition.weapon.durability)


func test_worn_out_weapon_cannot_parry() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.durability = 0
	hero.begin_parry()
	assert_eq(hero.state, ArenaPartyMember.State.READY)


func test_dodge_hops_and_then_leaves_the_hero_spent_for_a_moment() -> void:
	var hero: ArenaHero = await _hero_alone()
	var start: Vector3 = hero.global_position
	hero.begin_dodge(Vector3.RIGHT)
	var window_frames: int = ceili(ArenaTuning.DODGE_WINDOW * 60.0)
	await wait_physics_frames(window_frames + 2)
	assert_almost_eq(hero.global_position.x - start.x, ArenaTuning.DODGE_DISTANCE, 0.2)
	assert_eq(hero.state, ArenaPartyMember.State.DEFENCE_RECOVERY)
	await wait_physics_frames(ceili(ArenaTuning.DEFENCE_RECOVERY * 60.0) + 2)
	assert_eq(hero.state, ArenaPartyMember.State.READY)


func test_condition_makes_a_dodge_the_worse_of_two_dice() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.evade_skill = 10
	hero.combatant.gain_condition(Combatant.Attribute.AGILITY)
	for rng_seed: int in 60:
		var plain: Dice = Dice.new(rng_seed)
		var face: int = maxi(plain.roll(20), plain.roll(20))
		hero.dice = Dice.new(rng_seed)
		hero.begin_dodge(Vector3.ZERO)
		var dodged: bool = hero.receive_hit(0) == ArenaPartyMember.HitResult.DODGED
		assert_eq(dodged, face <= 10 and face != 20)


func test_exerting_rerolls_a_failed_parry_and_gives_a_condition() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.dice = _dice_without(1)
	hero.weapon_skill = 0
	hero.exerting = true
	hero.begin_parry()
	hero.receive_hit(1)
	assert_eq(hero.conditions.size(), 1)
	# The re-roll failed too, and a parry that stops nothing costs nothing [D74].
	assert_eq(hero.durability, hero.definition.weapon.durability)


func test_failed_roll_is_not_rerolled_without_exerting() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.dice = _dice_without(1)
	hero.evade_skill = 0
	hero.begin_dodge(Vector3.ZERO)
	assert_eq(hero.receive_hit(1), ArenaPartyMember.HitResult.LANDED)
	assert_eq(hero.conditions.size(), 0)


func test_successful_roll_is_not_rerolled() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.dice = _dice_without(20)
	hero.evade_skill = 19
	hero.exerting = true
	hero.begin_dodge(Vector3.ZERO)
	assert_eq(hero.receive_hit(1), ArenaPartyMember.HitResult.DODGED)
	assert_eq(hero.conditions.size(), 0)


func test_member_with_every_condition_cannot_exert() -> void:
	var hero: ArenaHero = await _hero_alone()
	hero.dice = _dice_without(1)
	hero.evade_skill = 0
	hero.exerting = true
	for _try: int in 10:
		hero.begin_dodge(Vector3.ZERO)
		hero.receive_hit(0)
	assert_eq(hero.conditions.size(), 6)
	assert_eq(hero.hit_points, hero.max_hit_points)
	hero.restore()
	assert_eq(hero.conditions.size(), 0)


func test_hero_exerts_while_the_button_is_held() -> void:
	var hero: ArenaHero = await _hero_alone()
	Input.action_press("exert")
	await wait_physics_frames(2)
	assert_true(hero.exerting)
	Input.action_release("exert")
	await wait_physics_frames(2)
	assert_false(hero.exerting)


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


## A dice whose next rolls of a d20 never show [param face], so a test can rule out the one
## result that would change its outcome.
func _dice_without(face: int) -> Dice:
	for rng_seed: int in 1000:
		var probe: Dice = Dice.new(rng_seed)
		var clean: bool = true
		for _roll: int in 6:
			if probe.roll(20) == face:
				clean = false
		if clean:
			return Dice.new(rng_seed)
	return null
