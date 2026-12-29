class_name Defence
extends RefCounted
## One rolled parry or dodge against a pending hit. Whether it was timed in time is the caller's to
## judge, and so is applying the hit: a stopped hit takes nothing when it is applied.

## What the d20 showed.
var face: int
var outcome: SkillCheck.Outcome


func _init(rolled_face: int, rolled_outcome: SkillCheck.Outcome) -> void:
	face = rolled_face
	outcome = rolled_outcome


## Rolls the target's weapon skill. Whatever the outcome, one point of durability is paid by the
## shield, or by the weapon when there is no shield with any left. Returns null, with no roll and
## no cost, when the hit is not open to a defence or there is nothing left to parry with.
static func parry(hit: Hit, dice: Dice) -> Defence:
	var defender: Combatant = hit.target
	var shield_pays: bool = defender.shield != null and defender.shield.durability > 0
	if not hit.is_open_to_defence() or not (shield_pays or defender.weapon.durability > 0):
		return null
	if shield_pays:
		defender.shield.durability -= 1
	else:
		defender.weapon.durability -= 1
	return _roll(hit, defender.skill_value(defender.weapon.skill), dice)


## Rolls the target's evade skill, at no cost. Returns null, with no roll, when the hit is not open
## to a defence.
static func dodge(hit: Hit, dice: Dice) -> Defence:
	if not hit.is_open_to_defence():
		return null
	return _roll(hit, hit.target.skill_value(Combatant.EVADE), dice)


func stopped_the_hit() -> bool:
	return outcome == SkillCheck.Outcome.CRITICAL or outcome == SkillCheck.Outcome.SUCCESS


static func _roll(hit: Hit, skill: int, dice: Dice) -> Defence:
	var rolled_face: int = SkillCheck.roll_face(dice)
	var defence: Defence = Defence.new(rolled_face, SkillCheck.outcome_of(rolled_face, skill))
	hit.note_defence()
	if defence.stopped_the_hit():
		hit.stop()
	return defence
