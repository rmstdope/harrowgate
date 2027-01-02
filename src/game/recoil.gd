class_name Recoil
extends RefCounted
## How far the upper body is rocked back by a blow the parry stopped, which way, and how far it
## has turned towards the blow: there at once, held for a moment, and eased back. A new blow takes
## it from where it is, and never adds to it.

## Seconds from the blow: when it is right back, when it starts coming forward again, and when it
## is in the stance.
const RISE: float = 0.04
const HOLD: float = 0.09
const END: float = 0.35
## The share of the blow's angle from the front that the body turns towards it.
const TURN_SHARE: float = 0.6
## Right back: the metres the upper body sways, the metres it sinks, and the metres the arms are
## pushed in towards the chest.
const SWAY: float = 0.2
const SINK: float = 0.05
const PUSH: float = 0.1

## Away from the blow on the level, x and z; the turn about the up axis; and how far rocked.
var _from: Vector4 = Vector4.ZERO
var _to: Vector4 = Vector4.ZERO
var _since: float = END
## A jolt is taking the back over, and the rock goes out of it.
var _giving_way: bool = false


## A blow was stopped that came from [param degrees] to the right of the front, which is -Z.
func strike(degrees: float) -> void:
	_from = _now()
	var from: float = deg_to_rad(degrees)
	_to = Vector4(-sin(from), cos(from), -from * TURN_SHARE, 1.0)
	_since = 0.0
	_giving_way = false


## A hit got through: from where it is to nothing as the jolt comes out, so that the jolt takes
## over and the two are never added together.
func give_way() -> void:
	_from = _now()
	_since = 0.0
	_giving_way = true


func advance(delta: float) -> void:
	_since = minf(_since + delta, END)


func reset() -> void:
	_since = END
	_giving_way = false
	_from = Vector4.ZERO
	_to = Vector4.ZERO


## From 0, in the stance, to 1, rocked right back.
func amount() -> float:
	return _now().w


## Level and away from the blow, as long as it is rocked, in the hero's space.
func away() -> Vector3:
	var now: Vector4 = _now()
	return Vector3(now.x, 0.0, now.y)


## Radians about the up axis that the body has turned from the front.
func turn() -> float:
	return _now().z


func _now() -> Vector4:
	if _giving_way:
		return _from * (1.0 - sin(PI / 2.0 * minf(_since / Jolt.TRUNK_OUT, 1.0)))
	if _since >= END:
		return Vector4.ZERO
	if _since < RISE:
		return _from.lerp(_to, _since / RISE)
	return _to * (1.0 - smoothstep(HOLD, END, _since))
