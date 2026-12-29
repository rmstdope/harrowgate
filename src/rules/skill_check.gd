class_name SkillCheck
extends RefCounted
## The core roll: a d20 equal to or under a skill value succeeds.

enum Outcome { CRITICAL, SUCCESS, FAILURE, FUMBLE }


## Rolls against [param skill]. A 1 is always a critical and a 20 always a fumble.
## With [param worse_of_two], two dice are rolled and the higher one counts.
static func roll(skill: int, dice: Dice, worse_of_two: bool = false) -> Outcome:
	return outcome_of(roll_face(dice, worse_of_two), skill)


## The d20 face a check is judged by, for a caller that reports what was rolled.
static func roll_face(dice: Dice, worse_of_two: bool = false) -> int:
	var face: int = dice.roll(20)
	if worse_of_two:
		face = maxi(face, dice.roll(20))
	return face


## What [param face] means against [param skill].
static func outcome_of(face: int, skill: int) -> Outcome:
	if face == 1:
		return Outcome.CRITICAL
	if face == 20:
		return Outcome.FUMBLE
	return Outcome.SUCCESS if face <= skill else Outcome.FAILURE
