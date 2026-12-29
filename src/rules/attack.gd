class_name Attack
extends RefCounted
## One rolled attack and what came of it, as heroes, companions and humanoid enemies make them.

## What the d20 showed.
var face: int
var outcome: SkillCheck.Outcome
## The pending hit. Null on a failure or a fumble.
var hit: Hit
## Whether the attacker's exerting re-rolled it.
var exerted: bool


func _init(skill_roll: SkillRoll, pending_hit: Hit) -> void:
	face = skill_roll.face
	outcome = skill_roll.outcome
	exerted = skill_roll.exerted
	hit = pending_hit


## Rolls [param attacker]'s weapon skill and, on a success or a critical, the weapon's damage.
## Nothing is taken from [param target] until the hit is applied. [param exert_condition] is the
## attacker's, as for [method SkillRoll.roll].
static func roll(
	attacker: Combatant,
	target: Combatant,
	dice: Dice,
	exert_condition: int = SkillRoll.NOT_EXERTING
) -> Attack:
	var weapon: Weapon = attacker.weapon
	var skill_roll: SkillRoll = SkillRoll.roll(attacker, weapon.skill, dice, exert_condition)
	var pending_hit: Hit = null
	match skill_roll.outcome:
		SkillCheck.Outcome.SUCCESS:
			var damage: int = dice.roll_sum(weapon.damage_count, weapon.damage_sides)
			pending_hit = Hit.new(target, damage, true)
		SkillCheck.Outcome.CRITICAL:
			var damage: int = dice.roll_sum(weapon.damage_count * 2, weapon.damage_sides)
			pending_hit = Hit.new(target, damage, false)
	return Attack.new(skill_roll, pending_hit)


## The damage rolled, before armour. Zero on a miss.
func damage_rolled() -> int:
	return hit.damage if hit != null else 0


## The hit points the target has lost to this attack so far.
func damage_taken() -> int:
	return hit.damage_taken if hit != null else 0
