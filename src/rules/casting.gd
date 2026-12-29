class_name Casting
extends RefCounted
## One casting of a spell and what came of it.

## The strongest casting there is.
const MAX_LEVEL: int = 3

## What the d20 showed.
var face: int
var outcome: SkillCheck.Outcome
## The pending hit. Null on a failure or a fumble.
var hit: Hit
## Whether the caster's exerting re-rolled it.
var exerted: bool
## What befell the caster. Null unless the casting fumbled.
var mishap: Mishap


func _init(skill_roll: SkillRoll, pending_hit: Hit) -> void:
	face = skill_roll.face
	outcome = skill_roll.outcome
	exerted = skill_roll.exerted
	hit = pending_hit


## Rolls [param caster]'s skill in the spell's school and, on a success or a critical, the spell's
## damage. The willpower cost is taken whatever the outcome, except on a critical. Nothing is
## taken from [param target] until the hit is applied. A fumble applies one of [param mishaps] to
## the caster at once. [param exert_condition] is the caster's, as
## for [method SkillRoll.roll]; a re-roll is part of the same casting and costs no more willpower.
## [param level], 1 to [constant MAX_LEVEL], pays the spell's cost once a level and adds one
## damage die for each level above the first. Returns null, with no roll and no cost, for a level
## outside that range or when the caster has too few willpower points to pay for it in full.
static func roll(
	caster: Combatant,
	spell: Spell,
	target: Combatant,
	mishaps: MishapTable,
	dice: Dice,
	exert_condition: int = SkillRoll.NOT_EXERTING,
	level: int = 1
) -> Casting:
	var cost: int = spell.willpower_cost_per_level * level
	if level < 1 or level > MAX_LEVEL or caster.willpower_points < cost:
		return null
	var skill_roll: SkillRoll = SkillRoll.roll(caster, spell.skill, dice, exert_condition)
	# Paid after the roll, since the roll that counts decides whether there is anything to pay.
	if skill_roll.outcome != SkillCheck.Outcome.CRITICAL:
		caster.spend_willpower(cost)
	var pending_hit: Hit = null
	var dice_count: int = spell.damage_count + level - 1
	match skill_roll.outcome:
		SkillCheck.Outcome.SUCCESS:
			var damage: int = dice.roll_sum(dice_count, spell.damage_sides)
			pending_hit = Hit.new(target, damage, spell.can_be_defended)
		SkillCheck.Outcome.CRITICAL:
			var damage: int = dice.roll_sum(dice_count * 2, spell.damage_sides)
			pending_hit = Hit.new(target, damage, false)
	var casting: Casting = Casting.new(skill_roll, pending_hit)
	if skill_roll.outcome == SkillCheck.Outcome.FUMBLE:
		casting.mishap = mishaps.strike(caster, spell, dice)
	return casting


## The damage rolled, before armour. Zero on a failure.
func damage_rolled() -> int:
	return hit.damage if hit != null else 0


## The hit points the target has lost to this casting so far.
func damage_taken() -> int:
	return hit.damage_taken if hit != null else 0
