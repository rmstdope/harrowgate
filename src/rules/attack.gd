class_name Attack
extends RefCounted
## One rolled attack and what came of it, as heroes, companions and humanoid enemies make them.

## What the d20 showed.
var face: int
var outcome: SkillCheck.Outcome
## The pending hit. Null on a failure or a fumble.
var hit: Hit


func _init(rolled_face: int, rolled_outcome: SkillCheck.Outcome, pending_hit: Hit) -> void:
	face = rolled_face
	outcome = rolled_outcome
	hit = pending_hit


## Rolls [param attacker]'s weapon skill and, on a success or a critical, the weapon's damage.
## Nothing is taken from [param target] until the hit is applied.
static func roll(attacker: Combatant, target: Combatant, dice: Dice) -> Attack:
	var weapon: Weapon = attacker.weapon
	var rolled_face: int = SkillCheck.roll_face(dice)
	var rolled_outcome: SkillCheck.Outcome = SkillCheck.outcome_of(
		rolled_face, attacker.skill_value(weapon.skill)
	)
	var pending_hit: Hit = null
	match rolled_outcome:
		SkillCheck.Outcome.SUCCESS:
			var damage: int = dice.roll_sum(weapon.damage_count, weapon.damage_sides)
			pending_hit = Hit.new(target, damage, true)
		SkillCheck.Outcome.CRITICAL:
			var damage: int = dice.roll_sum(weapon.damage_count * 2, weapon.damage_sides)
			pending_hit = Hit.new(target, damage, false)
	return Attack.new(rolled_face, rolled_outcome, pending_hit)


## The damage rolled, before armour. Zero on a miss.
func damage_rolled() -> int:
	return hit.damage if hit != null else 0


## The hit points the target has lost to this attack so far.
func damage_taken() -> int:
	return hit.damage_taken if hit != null else 0
