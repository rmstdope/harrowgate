extends "res://tests/unit/support/aim_test.gd"
## For the tests of the hero's defences: a striker in front of or behind it, and a blow that is
## rolled against.

const STOPS: Array[int] = [5]
const FAILS: Array[int] = [19]

## The hero starts facing down the screen, and the cursor is put there: a button pressed turns it to
## the cursor, which otherwise is wherever the test before left it.
var front: Vector3
var behind: Vector3


func before_each() -> void:
	super()
	front = _screen(Vector2.DOWN) * 2.0
	behind = -front
	_point_at(hero.position + front)


func after_each() -> void:
	super()
	for node: Node in get_children():
		if node is OutcomeWords or node is Spark or node is Afterimage:
			node.free()


func _words() -> Array[String]:
	var said: Array[String] = []
	for node: Node in get_children():
		if node is OutcomeWords and not node.is_queued_for_deletion():
			said.append((node as OutcomeWords).text)
	return said


## A blow of [param damage] from [param from], answered and taken as an enemy gives it.
func _blow(from: Vector3, damage: int = 5, defendable: bool = true) -> Defence:
	var hit: Hit = Hit.new(hero.combatant, damage, defendable)
	var defence: Defence = hero.defend(hit, hero.position + from)
	hero.struck(hit, hero.position + from)
	return defence


## Attacks an enemy in reach and returns on the tick the strike lands, having done
## [param in_windup] while winding up.
func _strike(in_windup: Callable = Callable()) -> void:
	var enemy: Node3D = _target(Vector3(0.0, 0.0, 1.8))
	_point_at(enemy.position)
	await wait_physics_frames(2)
	dice.load_faces([5, 4])
	Play.click(true)
	await wait_physics_frames(2)
	Play.click(false)
	if in_windup.is_valid():
		in_windup.call()
	await _until(func() -> bool: return dice.left() == 0)


func _until(true_now: Callable) -> void:
	for tick: int in 120:
		if true_now.call():
			return
		await wait_physics_frames(1)
	fail_test("never came")


## Degrees the weapon points to the right of the hero's front.
func _weapon_angle() -> float:
	var way: Vector3 = -hero.weapon.blade.basis.z
	return rad_to_deg(atan2(way.x, -way.z))


## Watches every tick until [param done], and returns the furthest to the left the weapon was drawn
## before it.
func _furthest_swept_until(done: Callable) -> float:
	var furthest: float = 0.0
	for tick: int in 60:
		await get_tree().physics_frame
		if done.call():
			return furthest
		furthest = minf(furthest, _weapon_angle())
	fail_test("never came")
	return furthest
