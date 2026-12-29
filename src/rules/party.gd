class_name Party
extends RefCounted
## The hero and companions, and what belongs to them as one.

## Sides of the die each member rolls for a breather.
const BREATHER_DIE: int = 6

var members: Array[Combatant]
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


## For the camp rest and the full rest to call.
func make_breather_available() -> void:
	breather_available = true
