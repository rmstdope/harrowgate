class_name EnemyBehaviour
extends RefCounted
## What a humanoid enemy is doing: waiting, coming, warning of a blow, standing after it, or going
## back. It knows only how far off the hero is, so that it can be tried without a scene. The
## numbers not named in the design are the combat prototype's [D81].

enum State { WAITING, COMING, RETURNING, WINDUP, RECOVERY, FUMBLE, REELING }

## Metres: how near the hero sets it off, how far off makes it give up, and where it stops to
## strike.
const NOTICE: float = 8.0
const LEASH: float = 11.0
const STOP_AT: float = 1.7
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

var _left: float = 0.0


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
			_enter(State.RECOVERY, RECOVERY)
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
			elif far <= STOP_AT:
				_enter(State.WINDUP, WINDUP)
	return false


## Whether it is to move its feet now.
func is_walking(prey_beaten: bool) -> bool:
	return state == State.RETURNING or (state == State.COMING and not prey_beaten)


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
	_enter(State.REELING, REEL)


## Whether the blow lands within [param delta] seconds.
func blow_is_due(delta: float) -> bool:
	return state == State.WINDUP and _left <= delta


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
