class_name Swing
extends RefCounted
## The timing of the main attack [D16]: ready, winding up, then the strike and the recovery. A
## fumble has the long recovery [D63]. The times are the combat prototype's [D81].

enum State { READY, WINDUP, RECOVERY, FUMBLE }

## Seconds.
const WINDUP: float = 0.12
const RECOVERY: float = 0.28
const FUMBLE_HOLD: float = 1.2
## So that ticks which add up to the sweep end it, whatever their last decimals say.
const _SLACK: float = 0.0001

var state: State = State.READY
## Seconds since the last strike that swept, or INF.
var since_strike: float = INF

var _left: float = 0.0


## Lets [param delta] seconds pass, with attack held or not. True when the strike lands now.
func advance(delta: float, held: bool) -> bool:
	since_strike += delta
	var strikes: bool = false
	if state != State.READY:
		_left -= delta
		if _left <= 0.0:
			if state == State.WINDUP:
				strikes = true
				since_strike = 0.0
				_enter(State.RECOVERY, RECOVERY)
			else:
				state = State.READY
	if state == State.READY and held:
		_enter(State.WINDUP, WINDUP)
	return strikes


## The strike that just landed was a fumble.
func fumble() -> void:
	since_strike = INF
	_enter(State.FUMBLE, FUMBLE_HOLD)


## A parry or a dodge ends the recovery where it is, and the trail goes on fading. A wind-up and a
## fumble it cannot, and nobody asks it to before the sweep is over.
func cut_recovery() -> void:
	if state == State.RECOVERY:
		state = State.READY


## Whether the weapon is still on its way across after a strike.
func is_sweeping() -> bool:
	return since_strike < HeldWeapon.SWEEP - _SLACK


func is_busy() -> bool:
	return state != State.READY


## How far the wind-up has come, from 0 to 1.
func windup_share() -> float:
	return clampf(1.0 - _left / WINDUP, 0.0, 1.0) if state == State.WINDUP else 0.0


## Seconds into a fumble, or 0 outside one.
func fumbled_for() -> float:
	return FUMBLE_HOLD - _left if state == State.FUMBLE else 0.0


func _enter(next: State, seconds: float) -> void:
	state = next
	_left = seconds
