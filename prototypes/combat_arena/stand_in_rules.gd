class_name StandInRules
extends RefCounted
## A stand-in for the rules core, so the arena can be played before the rules core exists.
## Replace it with the classes from src/rules/ as beads hg-gpq.1 to hg-gpq.3 land.
## It follows docs/rules.md: roll under the skill, 1 is a critical [D62], 20 a fumble [D63],
## and armour is taken off the damage [D64].

enum Outcome { CRITICAL, SUCCESS, FAILURE, FUMBLE }


class AttackResult:
	extends RefCounted
	var roll: int
	var outcome: Outcome
	## Damage after armour.
	var damage: int


class CheckResult:
	extends RefCounted
	var roll: int
	var outcome: Outcome
	## The failed roll that an exerted re-roll replaced, or 0 when there was no re-roll.
	var first_roll: int = 0
	## The condition the re-roll gave, or empty.
	var gained: String = ""

	func succeeded() -> bool:
		return outcome == Outcome.CRITICAL or outcome == Outcome.SUCCESS


## With [param worse_of_two], two dice are rolled and the higher one counts [D66].
static func check(dice: Dice, skill: int, worse_of_two: bool = false) -> CheckResult:
	var result: CheckResult = CheckResult.new()
	result.roll = dice.roll(20)
	if worse_of_two:
		result.roll = maxi(result.roll, dice.roll(20))
	result.outcome = _outcome(result.roll, skill)
	return result


static func attack(dice: Dice, skill: int, count: int, sides: int, armour: int) -> AttackResult:
	return attack_with(check(dice, skill), dice, count, sides, armour)


## The damage of an attack whose roll to hit has already been made.
static func attack_with(
	rolled_to_hit: CheckResult, dice: Dice, count: int, sides: int, armour: int
) -> AttackResult:
	var result: AttackResult = AttackResult.new()
	result.roll = rolled_to_hit.roll
	result.outcome = rolled_to_hit.outcome
	var rolled: int = 0
	if result.outcome == Outcome.SUCCESS:
		rolled = dice.roll_sum(count, sides)
	elif result.outcome == Outcome.CRITICAL:
		rolled = dice.roll_sum(count * 2, sides)
	result.damage = maxi(rolled - armour, 0) if rolled > 0 else 0
	return result


static func _outcome(roll: int, skill: int) -> Outcome:
	if roll == 1:
		return Outcome.CRITICAL
	if roll == 20:
		return Outcome.FUMBLE
	return Outcome.SUCCESS if roll <= skill else Outcome.FAILURE
