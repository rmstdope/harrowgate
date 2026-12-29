class_name SkillRoll
extends RefCounted
## One skill check by one combatant, with its conditions and exerting.

## Passed as the exert condition by a combatant that is not exerting.
const NOT_EXERTING: int = -1

## What the d20 that counted showed.
var face: int
var outcome: SkillCheck.Outcome
## Whether the check was re-rolled for a condition.
var exerted: bool


func _init(rolled_face: int, rolled_outcome: SkillCheck.Outcome, was_exerted: bool) -> void:
	face = rolled_face
	outcome = rolled_outcome
	exerted = was_exerted


## Rolls [param combatant]'s [param skill], with the worse of two dice under the condition of the
## skill's attribute. While exerting, [param exert_condition] is a [enum Combatant.Attribute] whose
## condition the combatant does not have: a failure or a fumble is then re-rolled once and the
## condition gained. It burdens later rolls, not the re-roll. With all six there is no re-roll.
static func roll(
	combatant: Combatant, skill: StringName, dice: Dice, exert_condition: int = NOT_EXERTING
) -> SkillRoll:
	# Checked before any die, so that a stale choice does not wait for a failure to be seen. With
	# all six held every choice is held, and there is no re-roll to pay for.
	assert(
		(
			exert_condition == NOT_EXERTING
			or not combatant.can_exert()
			or not combatant.has_condition(exert_condition as Combatant.Attribute)
		),
		"Exerting needs a condition the combatant does not have."
	)
	var based_on: Combatant.Attribute = combatant.skill_attribute(skill)
	combatant.note_skill_rolled(skill)
	var worse_of_two: bool = combatant.has_condition(based_on)
	var target_value: int = combatant.skill_value(skill)
	var rolled_face: int = SkillCheck.roll_face(dice, worse_of_two)
	var rolled_outcome: SkillCheck.Outcome = SkillCheck.outcome_of(rolled_face, target_value)
	var failed: bool = (
		rolled_outcome == SkillCheck.Outcome.FAILURE or rolled_outcome == SkillCheck.Outcome.FUMBLE
	)
	if not failed or exert_condition == NOT_EXERTING or not combatant.can_exert():
		return SkillRoll.new(rolled_face, rolled_outcome, false)
	combatant.gain_condition(exert_condition as Combatant.Attribute)
	rolled_face = SkillCheck.roll_face(dice, worse_of_two)
	return SkillRoll.new(rolled_face, SkillCheck.outcome_of(rolled_face, target_value), true)
