extends "res://tests/unit/support/aim_test.gd"
## A monster facing the hero, and what the tests of it ask of it.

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
