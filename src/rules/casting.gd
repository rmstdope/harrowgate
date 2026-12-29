class_name Casting
extends RefCounted
## One casting of a spell and what came of it.

## What the d20 showed.
var face: int
var outcome: SkillCheck.Outcome
## The pending hit. Null on a failure or a fumble.
var hit: Hit
## Whether the caster's exerting re-rolled it.
var exerted: bool


func _init(skill_roll: SkillRoll, pending_hit: Hit) -> void:
	face = skill_roll.face
	outcome = skill_roll.outcome
	exerted = skill_roll.exerted
	hit = pending_hit


## Rolls [param caster]'s skill in the spell's school and, on a success or a critical, the spell's
## damage. The willpower cost is taken whatever the outcome, except on a critical. Returns null,
## with no roll and no cost, when the caster has too few willpower points to begin. Nothing is
## taken from [param target] until the hit is applied. [param exert_condition] is the caster's, as
## for [method SkillRoll.roll]; a re-roll is part of the same casting and costs no more willpower.
static func roll(
	caster: Combatant,
	spell: Spell,
	target: Combatant,
	dice: Dice,
	exert_condition: int = SkillRoll.NOT_EXERTING
) -> Casting:
	var cost: int = spell.willpower_cost_per_level
	if caster.willpower_points < cost:
		return null
	var skill_roll: SkillRoll = SkillRoll.roll(caster, spell.skill, dice, exert_condition)
	# Paid after the roll, since the roll that counts decides whether there is anything to pay.
	if skill_roll.outcome != SkillCheck.Outcome.CRITICAL:
		caster.spend_willpower(cost)
	var pending_hit: Hit = null
	match skill_roll.outcome:
		SkillCheck.Outcome.SUCCESS:
			var damage: int = dice.roll_sum(spell.damage_count, spell.damage_sides)
			pending_hit = Hit.new(target, damage, spell.can_be_defended)
		SkillCheck.Outcome.CRITICAL:
			var damage: int = dice.roll_sum(spell.damage_count * 2, spell.damage_sides)
			pending_hit = Hit.new(target, damage, false)
	return Casting.new(skill_roll, pending_hit)


## The damage rolled, before armour. Zero on a failure.
func damage_rolled() -> int:
	return hit.damage if hit != null else 0


## The hit points the target has lost to this casting so far.
func damage_taken() -> int:
	return hit.damage_taken if hit != null else 0
