class_name EnemyBehaviour
extends RefCounted
## What an enemy is doing: waiting, coming, warning of a blow, standing after it, or going back.
## It knows only how far off the hero is, so that it can be tried without a scene. The constants
## are a humanoid's, those not named in the design the combat prototype's [D81]; another kind
## gives its own.

enum State { WAITING, COMING, RETURNING, WINDUP, RECOVERY, FUMBLE, REELING }

## Metres: how near the hero sets it off, how far off makes it give up, and where it stops to
## strike.
const NOTICE: float = 8.0
const LEASH: float = 11.0
## Judged by eye, nearer than the prototype's: farther off, a person seems to stop short.
const STOP_AT: float = 1.4
## The strike's reach in metres, and degrees to either side of the way it faced.
const REACH: float = 2.3
const HALF_ARC: float = 60.0
## Seconds.
const WINDUP: float = 0.45
const RECOVERY: float = 0.9
const FUMBLE_HOLD: float = 2.0
const REEL: float = 0.9

var state: State = State.WAITING
## Seconds spent in [member state].
var elapsed: float = 0.0
## Seconds since the last strike, or INF.
var since_strike: float = INF

## Metres off at which this one stops to strike, and its seconds of warning, of standing after the
## blow and of reeling.
var stop_at: float
var windup: float
var recovery: float
var reeling: float

var _left: float = 0.0


func _init(
	stops_at: float = STOP_AT,
	warns_for: float = WINDUP,
	recovers_for: float = RECOVERY,
	reels_for: float = REEL
) -> void:
	stop_at = stops_at
	windup = warns_for
	recovery = recovers_for
	reeling = reels_for


## Lets [param delta] seconds pass with the hero [param far] metres off. True when the blow lands.
func advance(delta: float, far: float, prey_beaten: bool) -> bool:
	elapsed += delta
	since_strike += delta
	match state:
		State.WINDUP:
			_left -= delta
			if _left > 0.0:
				return false
			since_strike = 0.0
			_enter(State.RECOVERY, recovery)
			return true
		State.RECOVERY, State.FUMBLE, State.REELING:
			_left -= delta
			if _left <= 0.0:
				_enter(State.COMING)
	if prey_beaten:
		return false
	match state:
		State.WAITING, State.RETURNING:
			if far <= NOTICE:
				_enter(State.COMING)
		State.COMING:
			if far > LEASH:
				_enter(State.RETURNING)
			elif far <= stop_at:
				_enter(State.WINDUP, windup)
	return false


## It is back in its place.
func arrived() -> void:
	_enter(State.WAITING)


## The blow that just landed was a fumble.
func fumble() -> void:
	since_strike = INF
	_enter(State.FUMBLE, FUMBLE_HOLD)


## The blow being warned of is stopped.
func reel() -> void:
	since_strike = INF
	_enter(State.REELING, reeling)


## Whether the blow lands within [param delta] seconds.
func blow_is_due(delta: float) -> bool:
	return state == State.WINDUP and _left <= delta


## How far the warning has come, from 0 to 1, or 0 outside one.
func windup_share() -> float:
	return clampf(1.0 - _left / windup, 0.0, 1.0) if state == State.WINDUP else 0.0


## Seconds left of [member state], where it ends by itself.
func left() -> float:
	return maxf(_left, 0.0)


## Whether a strike from [param from], facing [param facing], takes in [param target].
static func reaches(from: Vector3, facing: Vector3, target: Vector3) -> bool:
	var way: Vector3 = target - from
	way.y = 0.0
	return way.length() <= REACH + 0.001 and rad_to_deg(facing.angle_to(way)) <= HALF_ARC + 0.001


func _enter(next: State, seconds: float = 0.0) -> void:
	state = next
	elapsed = 0.0
	_left = seconds
