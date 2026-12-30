extends "res://tests/unit/support/aim_test.gd"
## The enemy's blow at a hero who parries or dodges it.

## The d20 faces and damage of its rolls: skill 9, a d6, the hero's armour 1.
const HIT: Array[int] = [5, 4]
const FUMBLE: Array[int] = [20]
const MISS: Array[int] = [15]
const CRITICAL: Array[int] = [1, 4, 4]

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


func test_a_blow_at_a_parrying_hero_is_rolled_against_and_told() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	dice.load_faces([5])
	Play.right_click(true)
	_point_at(foe.position)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(hero.combatant.hit_points, 14)
	assert_eq(hero.combatant.weapon.durability, 11)
	assert_eq(_words()[0].text, "Parried")


func test_a_blow_at_a_dodging_hero_in_reach_is_rolled_against() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	dice.load_faces([19])
	await _until(EnemyBehaviour.State.WINDUP)
	# A wall behind keeps the hop from carrying the hero out of reach.
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(6.0, 2.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = hero.position - hero.facing * 0.7 + Vector3.UP
	wall.rotation.y = atan2(hero.facing.x, hero.facing.z)
	add_child_autofree(wall)
	while foe.behaviour.left() > 0.1:
		await wait_physics_frames(1)
	Play.space(true)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(dice.left(), 0)
	assert_eq(_words()[0].text, "Dodge failed 3")


func test_a_hop_out_of_reach_leaves_the_blow_to_the_air() -> void:
	_foe(1.6)
	foe_dice.load_faces(HIT)
	dice.load_faces([5])
	await _until(EnemyBehaviour.State.WINDUP)
	# Away from the striker, which is behind the hero's back.
	hero.facing = (foe.position - hero.position).normalized()
	while foe.behaviour.left() > 0.2:
		await wait_physics_frames(1)
	Play.space(true)
	await _until(EnemyBehaviour.State.RECOVERY)
	assert_eq(dice.left(), 1)
	assert_eq(_words().size(), 0)
	assert_eq(hero.combatant.hit_points, 14)


## A parry held against a foe whose blow rolls [param faces]; one die waits for the hero.
func _parried_blow(faces: Array[int], face_it: bool = true) -> void:
	_foe(1.6)
	foe_dice.load_faces(faces)
	dice.load_faces([5])
	_point_at(foe.position if face_it else -foe.position)
	Play.right_click(true)
	await _until(EnemyBehaviour.State.WINDUP)
	await wait_physics_frames(2)


func _assert_nothing_parried(said: String, hit_points: int) -> void:
	assert_eq(_words().size(), 1)
	assert_eq(_words()[0].text, said)
	assert_eq(dice.left(), 1, "no parry is rolled")
	assert_eq(hero.combatant.weapon.durability, 12)
	assert_eq(hero.combatant.hit_points, hit_points)


func test_a_miss_against_a_parry_is_only_a_miss() -> void:
	await _parried_blow(MISS)
	await _until(EnemyBehaviour.State.RECOVERY)
	_assert_nothing_parried("Miss", 14)


func test_a_fumble_against_a_parry_is_only_a_fumble() -> void:
	await _parried_blow(FUMBLE)
	await _until(EnemyBehaviour.State.FUMBLE)
	_assert_nothing_parried("Fumble", 14)


func test_a_critical_is_told_as_ever_through_a_parry() -> void:
	await _parried_blow(CRITICAL)
	await _until(EnemyBehaviour.State.RECOVERY)
	_assert_nothing_parried("Critical 7", 7)


func test_a_critical_is_told_as_ever_through_a_dodge() -> void:
	_foe(1.6)
	foe_dice.load_faces(CRITICAL)
	dice.load_faces([5])
	await _until(EnemyBehaviour.State.WINDUP)
	while foe.behaviour.left() > 0.05:
		await wait_physics_frames(1)
	# Sideways a little, and still in reach when the blow lands.
	Play.key(KEY_D, true)
	Play.space(true)
	await _until(EnemyBehaviour.State.RECOVERY)
	_assert_nothing_parried("Critical 7", 7)


func test_a_blow_from_behind_a_parry_is_the_plain_number() -> void:
	await _parried_blow(HIT, false)
	await _until(EnemyBehaviour.State.RECOVERY)
	_assert_nothing_parried("3", 11)
