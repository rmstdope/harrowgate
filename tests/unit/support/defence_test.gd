extends "res://tests/unit/support/aim_test.gd"
## For the tests of the hero's defences: a striker in front of or behind it, and a blow that is
## rolled against.

const STOPS: Array[int] = [5]
const FAILS: Array[int] = [19]

## The hero starts facing down the screen.
var front: Vector3
var behind: Vector3


func before_each() -> void:
	super()
	front = _screen(Vector2.DOWN) * 2.0
	behind = -front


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
