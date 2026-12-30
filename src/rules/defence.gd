class_name Defence
extends RefCounted
## One rolled parry or dodge against a pending hit. Whether it was timed in time is the caller's to
## judge, and so is applying the hit: a stopped hit takes nothing when it is applied.

## What the d20 showed.
var face: int
var outcome: SkillCheck.Outcome
## Whether the target's exerting re-rolled it.
var exerted: bool


func _init(skill_roll: SkillRoll) -> void:
	face = skill_roll.face
	outcome = skill_roll.outcome
	exerted = skill_roll.exerted


## Rolls the target's weapon skill. A parry that stops the hit costs one point of durability, paid
## by the shield, or by the weapon when there is no shield with any left; one that fails costs
## nothing [D82]. Returns null, with no roll and no cost, when the hit is not open to a defence,
## cannot be parried [D92], or there is nothing left to parry with. [param exert_condition] is the target's, as for
## [method SkillRoll.roll].
static func parry(hit: Hit, dice: Dice, exert_condition: int = SkillRoll.NOT_EXERTING) -> Defence:
	var defender: Combatant = hit.target
	var shield_pays: bool = defender.shield != null and defender.shield.durability > 0
	if not (hit.is_open_to_defence() and hit.can_be_parried):
		return null
	if not (shield_pays or defender.weapon.durability > 0):
		return null
	var defence: Defence = _roll(hit, defender.weapon.skill, dice, exert_condition)
	if not defence.stopped_the_hit():
		return defence
	if shield_pays:
		defender.shield.durability -= 1
	else:
		defender.weapon.durability -= 1
	return defence


## Rolls the target's evade skill, at no cost. Returns null, with no roll, when the hit is not open
## to a defence. [param exert_condition] is as for [method parry].
static func dodge(hit: Hit, dice: Dice, exert_condition: int = SkillRoll.NOT_EXERTING) -> Defence:
	if not hit.is_open_to_defence():
		return null
	return _roll(hit, Combatant.EVADE, dice, exert_condition)


func stopped_the_hit() -> bool:
	return outcome == SkillCheck.Outcome.CRITICAL or outcome == SkillCheck.Outcome.SUCCESS


static func _roll(hit: Hit, skill: StringName, dice: Dice, exert_condition: int) -> Defence:
	var defence: Defence = Defence.new(SkillRoll.roll(hit.target, skill, dice, exert_condition))
	hit.note_defence()
	if defence.stopped_the_hit():
		hit.stop()
	return defence
