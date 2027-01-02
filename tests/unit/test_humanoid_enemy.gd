extends "res://tests/unit/support/aim_test.gd"
## The enemy that walks up and strikes: its looks, its way to the hero, the roll and what is told
## of it, and a critical that stops the blow.

## The d20 faces and damage of its rolls: skill 9, a d6, the hero's armour 1.
const HIT: Array[int] = [5, 4]
const FUMBLE: Array[int] = [20]
const MISS: Array[int] = [15]

var foe: HumanoidEnemy
var foe_dice: LoadedDice


## An enemy [param far] metres along -Z from the hero, facing it.
func _foe(far: float) -> void:
	foe_dice = LoadedDice.new()
	foe = HumanoidEnemy.new(HUMANOID)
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


func _critical() -> void:
	foe.struck(Hit.new(foe.combatant, 4, false), hero.position, true)


func test_it_is_a_red_figure_the_heros_size_with_a_weapon_held_out() -> void:
	_foe(10.0)
	await wait_physics_frames(2)
	assert_eq(foe.color(), Color8(190, 62, 54))
	var capsule: CapsuleMesh = (foe.body.get_child(0) as MeshInstance3D).mesh
	assert_almost_eq(capsule.height, Hero.HEIGHT, 0.001)
	assert_almost_eq(capsule.radius, Hero.RADIUS, 0.001)
	assert_true(foe.weapon.blade.visible)
	assert_false(foe.weapon.trail.visible)
	assert_eq(foe.combatant.max_hit_points, 8)
	assert_eq(foe.combatant.armour, 1)


func test_it_stands_until_the_hero_is_near_then_walks_up_facing_it() -> void:
	_foe(8.5)
	await wait_physics_frames(30)
	assert_eq(foe.position, foe.home)
	hero.position = Vector3(0.0, 0.0, -1.0)
	await wait_physics_frames(2)
	var from: Vector3 = foe.position
	await wait_physics_frames(30)
	assert_almost_eq(foe.position.distance_to(from), 1.75, 0.07)
	assert_gt(foe.facing().dot(Vector3.BACK), 0.99)
	await _until(EnemyBehaviour.State.WINDUP)
	var gap: float = foe.position.distance_to(hero.position)
	assert_between(gap, 1.3, 1.41)


func test_a_hero_already_nearer_is_warned_from_where_it_stands() -> void:
	_foe(1.2)
	await _until(EnemyBehaviour.State.WINDUP)
	# One step at most as it notices the hero, and none of them back.
	assert_between(foe.position.distance_to(hero.position), 1.13, 1.2)


func test_the_warning_turns_it_pale_and_draws_the_weapon_back_without_turning() -> void:
	_foe(1.6)
	await _until(EnemyBehaviour.State.WINDUP)
	var way: Vector3 = foe.facing()
	var at: Vector3 = foe.position
	hero.position = Vector3(1.6, 0.0, -1.6)
	await wait_physics_frames(15)
	assert_eq(foe.color(), Color8(190, 62, 54).lerp(Color.WHITE, 0.5))
	var blade: Vector3 = -foe.weapon.blade.basis.z
	assert_almost_eq(rad_to_deg(atan2(blade.x, -blade.z)), 115.0, 0.5)
	assert_almost_eq(foe.facing(), way, NEAR)
	assert_eq(foe.position, at)


func test_a_hero_in_reach_is_rolled_against_and_hurt() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 11)
	assert_eq(_words().size(), 1)
	assert_eq(_words()[0].text, "3")
	assert_almost_eq(_words()[0].position.x, hero.position.x, 0.001)
	assert_between(_words()[0].position.y, 2.7, 3.2)
	await wait_physics_frames(3)
	assert_true(foe.weapon.trail.visible)


func test_a_hero_who_stepped_away_is_not_rolled_against() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	hero.position = Vector3(0.0, 0.0, 1.0)
	await _until(EnemyBehaviour.State.RECOVERY)
	await wait_physics_frames(3)
	assert_true(foe.weapon.trail.visible)
	assert_eq(foe_dice.left(), 2)
	assert_eq(_words().size(), 0)
	assert_eq(hero.combatant.hit_points, 14)


func test_it_does_not_turn_after_a_hero_who_walks_behind_it() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	hero.position = foe.position + Vector3(0.0, 0.0, -1.2)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(foe_dice.left(), 2)


func test_a_fumble_is_told_over_it_and_holds_it_orange_with_the_weapon_low() -> void:
	_foe(1.6)
	foe_dice.load_faces(FUMBLE)
	await _until(EnemyBehaviour.State.FUMBLE)
	await wait_physics_frames(2)
	assert_eq(_words()[0].text, "Fumble")
	assert_almost_eq(_words()[0].position.z, foe.position.z, 0.001)
	assert_eq(foe.color(), Hero.FUMBLE_COLOR)
	assert_lt(foe.weapon.blade.position.y, 0.5)
	await wait_seconds(1.8)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.FUMBLE)
	await wait_seconds(0.3)
	assert_ne(foe.behaviour.state, EnemyBehaviour.State.FUMBLE)
	assert_ne(foe.color(), Hero.FUMBLE_COLOR)


func test_a_miss_is_told_over_the_hero_and_nothing_flashes() -> void:
	_foe(1.6)
	foe_dice.load_faces(MISS)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(_words()[0].text, "Miss")
	assert_eq(hero.color(), Hero.BODY_COLOR)


func test_an_ordinary_hit_in_the_warning_does_not_stop_the_blow() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	foe.struck(Hit.new(foe.combatant, 4, true), hero.position, false)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 11)


func test_a_critical_in_the_warning_stops_the_blow_and_it_reels_back() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	var at: Vector3 = foe.position
	_critical()
	await wait_seconds(0.4)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.REELING)
	assert_almost_eq(foe.position, at + Vector3(0.0, 0.0, -0.5), NEAR)
	assert_eq(foe.color(), Color8(190, 62, 54))
	assert_lt(foe.body.basis.y.y, 0.95, "leaning")
	assert_lt(foe.body.global_basis.y.z, 0.0, "away from the hero")
	assert_lt(foe.weapon.blade.position.y, 0.5)
	await wait_seconds(0.3)
	assert_eq(foe_dice.left(), 2)
	assert_eq(hero.combatant.hit_points, 14)


## The hero strikes by hand during the warning, with [param faces] on its dice.
func _strike_the_warning(faces: Array[int]) -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	_point_at(foe.position)
	await _until(EnemyBehaviour.State.WINDUP)
	dice.load_faces(faces)
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	await wait_physics_frames(15)


func test_a_critical_rolled_by_the_hero_stops_the_blow() -> void:
	await _strike_the_warning([1, 2, 2])
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.REELING)
	await wait_seconds(0.4)
	assert_eq(foe_dice.left(), 2)


func test_a_hit_rolled_by_the_hero_does_not_stop_the_blow() -> void:
	await _strike_the_warning([5, 4])
	assert_eq(foe.combatant.hit_points, 5)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 11)


func test_a_critical_at_any_other_time_only_does_its_damage() -> void:
	_foe(5.0)
	await wait_physics_frames(2)
	_critical()
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.COMING)
	assert_eq(foe.combatant.hit_points, 5)


func test_beaten_in_its_warning_it_falls_and_the_blow_never_comes() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	foe.struck(Hit.new(foe.combatant, 20, true), hero.position)
	await wait_seconds(0.7)
	assert_eq(hero.combatant.hit_points, 14)
	assert_false(foe.weapon.trail.visible)


func test_a_blow_landing_in_the_moment_it_is_beaten_still_counts() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	for tick: int in 60:
		if foe.behaviour.blow_is_due(1.0 / Engine.physics_ticks_per_second):
			break
		await wait_physics_frames(1)
	foe.struck(Hit.new(foe.combatant, 20, false), hero.position, true)
	await wait_physics_frames(2)
	assert_eq(hero.combatant.hit_points, 11)
	assert_true(foe.is_beaten())


func test_a_critical_in_the_moment_the_blow_lands_does_not_stop_it() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	await _until(EnemyBehaviour.State.WINDUP)
	for tick: int in 60:
		if foe.behaviour.blow_is_due(1.0 / Engine.physics_ticks_per_second):
			break
		await wait_physics_frames(1)
	_critical()
	await wait_physics_frames(2)
	assert_eq(hero.combatant.hit_points, 11)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.RECOVERY)


func test_pushed_back_it_stops_at_a_wall() -> void:
	_foe(1.6)
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.0, -2.4)
	add_child_autofree(wall)
	await _until(EnemyBehaviour.State.WINDUP)
	_critical()
	await wait_seconds(0.4)
	assert_almost_eq(foe.position.z, -1.8, 0.02)


func test_given_up_it_walks_home_and_is_whole_and_faces_as_it_did() -> void:
	_foe(4.0)
	foe.struck(Hit.new(foe.combatant, 4, true), hero.position)
	await wait_physics_frames(30)
	hero.position = Vector3(0.0, 0.0, 10.0)
	await wait_physics_frames(3)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.RETURNING)
	assert_gt(foe.facing().dot(Vector3.FORWARD), 0.99)
	assert_true(foe.health_bar.visible)
	await _until(EnemyBehaviour.State.WAITING)
	assert_eq(foe.position, foe.home)
	assert_eq(foe.combatant.hit_points, 8)
	assert_false(foe.health_bar.visible)
	assert_almost_eq(foe.facing(), Vector3.BACK, NEAR)


func test_two_keep_apart() -> void:
	_foe(5.0)
	var first: HumanoidEnemy = foe
	_foe(5.4)
	await wait_seconds(2.0)
	assert_gt(first.position.distance_to(foe.position), 0.98)
