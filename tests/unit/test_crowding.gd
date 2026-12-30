extends GutTest
## Both enemies of the real room in a line with the hero: the one behind gets round the other, in
## the open and along a wall.

const LoadedDice := preload("res://tests/unit/support/loaded_dice.gd")
const LOCATION: PackedScene = preload("res://src/game/location.tscn")

var room: Location
var hero: Hero
var foe: HumanoidEnemy
var foe_dice: LoadedDice
var monster: Monster
var monster_dice: LoadedDice


func before_each() -> void:
	room = add_child_autofree(LOCATION.instantiate())
	hero = room.hero
	foe = room.enemies[0]
	foe_dice = LoadedDice.new()
	foe.dice = foe_dice
	monster = room.enemies[1]
	monster_dice = LoadedDice.new()
	monster.dice = monster_dice
	await wait_physics_frames(2)


func after_each() -> void:
	# Lets physics drop this room's bodies before the next is built on top of them.
	await wait_physics_frames(2)


## Both in a line with the hero, the [param rear] one behind the other: it gets round and warns.
func _assert_gets_round(
	front: WalkingEnemy,
	rear: WalkingEnemy,
	aside: float,
	from: Vector3 = Vector3(1.0, 0.0, 3.0),
	gaps: Vector2 = Vector2(4.0, 6.0)
) -> void:
	hero.position = from
	front.position = hero.position + Vector3(gaps.x, 0.0, 0.0)
	rear.position = hero.position + Vector3(gaps.y, 0.0, aside)
	foe_dice.load_faces([15, 15, 15, 15, 15, 15])
	monster_dice.load_faces([1, 1, 1, 1, 1, 1])
	var warned: bool = false
	for tick: int in 300:
		await wait_physics_frames(1)
		warned = rear.behaviour.state == EnemyBehaviour.State.WINDUP
		if warned:
			break
	assert_true(warned, "the one behind warns, %.2f aside" % aside)
	assert_gt(front.position.distance_to(rear.position), 1.38)


func test_the_monster_gets_round_the_humanoid_in_front_of_it() -> void:
	await _assert_gets_round(foe, monster, 0.0)


func test_the_humanoid_gets_round_the_monster_in_front_of_it() -> void:
	await _assert_gets_round(monster, foe, 0.0)


func test_one_a_little_to_one_side_behind_gets_round_too() -> void:
	await _assert_gets_round(foe, monster, -0.2)


func test_one_a_little_to_the_other_side_behind_gets_round_too() -> void:
	await _assert_gets_round(foe, monster, 0.2)


func test_the_humanoid_gets_round_the_monster_along_a_wall() -> void:
	# The hero against the far side wall, the two coming along it.
	var against: Vector3 = Vector3(-6.0, 0.0, 17.4)
	await _assert_gets_round(monster, foe, -0.4, against, Vector2(4.0, 7.0))


func test_the_monster_gets_round_the_humanoid_along_a_wall() -> void:
	await _assert_gets_round(foe, monster, -0.4, Vector3(-6.0, 0.0, 17.4), Vector2(4.0, 7.0))
