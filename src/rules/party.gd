class_name Party
extends RefCounted
## The hero and companions, and what belongs to them as one.

## Sides of the die each member rolls for a breather.
const BREATHER_DIE: int = 6

var members: Array[Combatant]
## The party's one counter, spent on travel and camp rests.
var supplies: int = 0
## A breather can be taken once between longer rests.
var breather_available: bool = true


## The list of members is copied.
func _init(party_members: Array[Combatant]) -> void:
	members = party_members.duplicate()


## Gives each living member 1d6 willpower points of its own. When no breather is available,
## nothing is rolled or restored and the answer is false. Whether the party is out of combat is
## the caller's to judge.
func take_breather(dice: Dice) -> bool:
	if not breather_available:
		return false
	breather_available = false
	for member: Combatant in members:
		if not member.is_dead():
			member.restore_willpower(dice.roll(BREATHER_DIE))
	return true


## Spends one supply to bring each living member back to full hit points and willpower points,
## and makes the breather available again. With no supplies nothing changes and the answer is
## false. Whether the party is at a safe spot is the caller's to judge.
func take_camp_rest() -> bool:
	if supplies <= 0:
		return false
	supplies -= 1
	for member: Combatant in members:
		if not member.is_dead():
			member.recover_fully()
	make_breather_available()
	return true


## Brings each living member back to full hit points and willpower points, heals every
## condition, makes its improvement checks and makes the breather available again. Every weapon and
## shield a member holds or carries is repaired, a dead member's too. It costs no supplies. The checks are
## returned member by member. Whether the party is in town is the caller's to judge.
func take_full_rest(dice: Dice) -> Array[ImprovementCheck]:
	var checks: Array[ImprovementCheck] = []
	for member: Combatant in members:
		_repair_gear(member)
		if not member.is_dead():
			member.recover_fully()
			member.heal_conditions()
			checks.append_array(member.check_for_improvement(dice))
	make_breather_available()
	return checks


func _repair_gear(member: Combatant) -> void:
	var gear: Array[Item] = member.inventory.items()
	gear.append_array([member.weapon, member.shield])
	for item: Item in gear:
		if item is Weapon:
			(item as Weapon).repair()
		elif item is Shield:
			(item as Shield).repair()


## For the camp rest and the full rest to call.
func make_breather_available() -> void:
	breather_available = true
