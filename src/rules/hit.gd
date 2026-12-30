class_name Hit
extends RefCounted
## A hit that has landed but not yet hurt. It takes its hit points when it is applied, unless a
## defence stopped it first.

var target: Combatant
## The damage rolled, before armour.
var damage: int
var can_be_defended: bool
## Whether a parry is among the defences it can take. A dodge is not held to this.
var can_be_parried: bool = true
## The hit points the target lost. Zero until the hit is applied, and for a stopped hit.
var damage_taken: int = 0

## Set once the hit has been applied or stopped, after which it takes nothing more.
var _settled: bool = false
var _defence_rolled: bool = false


func _init(hit_target: Combatant, rolled_damage: int, defendable: bool) -> void:
	target = hit_target
	damage = rolled_damage
	can_be_defended = defendable


## The hit of a monster's or boss's telegraphed attack, which lands without an attack roll and so
## is never a critical or a fumble. It can be dodged but not parried [D92], which is decided for
## monsters; a boss's is open. Whether the target walked out of it is the caller's to judge.
static func telegraphed(hit_target: Combatant, dice_count: int, dice_sides: int, dice: Dice) -> Hit:
	var hit: Hit = Hit.new(hit_target, dice.roll_sum(dice_count, dice_sides), true)
	hit.can_be_parried = false
	return hit


## A hit takes one parry or dodge at most, and only before it has been applied.
func is_open_to_defence() -> bool:
	return can_be_defended and not _defence_rolled and not _settled


func note_defence() -> void:
	_defence_rolled = true


func stop() -> void:
	_settled = true


## The damage that gets past the target's armour, also beyond the hit points it has left. What
## the players are shown; what is lost is [member damage_taken].
func damage_past_armour() -> int:
	return maxi(damage - target.armour, 0)


## Gives the target the damage, less armour, and returns the hit points lost. Only the first call
## does anything, and none does once the hit is stopped.
func apply() -> int:
	if not _settled:
		_settled = true
		damage_taken = target.take_damage(damage)
	return damage_taken
