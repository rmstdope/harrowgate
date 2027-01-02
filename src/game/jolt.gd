class_name Jolt
extends RefCounted
## The jolt of a hit taken, by the seconds of the fight: the upper body, head last, is thrown the
## way the blow goes, is held there and comes back. It is a turn of the trunk and one of the head
## beyond it, each an axis times its radians, in the space the blow's way was given in. The films in
## docs/ui/hg-7l6.3-*.html are the target.

## Radians the trunk and the head go over.
const TRUNK: float = 0.5
const HEAD: float = 0.35
## Seconds: the trunk is out, the head is out, the way back begins and ends.
const TRUNK_OUT: float = 0.04
const HEAD_OUT: float = 0.06
const BACK_FROM: float = 0.15
const OVER: float = 0.4

## Seconds since the last blow.
var _since: float = OVER
## Where the trunk and the head were as it struck, and where it throws them.
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## A rock of the parry is taking the back over, and the jolt goes out of it.
var _giving_way: bool = false


## A blow that goes [param way], level, throws it [param size] times as far as a person's.
func hit(way: Vector3, size: float = 1.0) -> void:
	_from = [trunk(), head()]
	var axis: Vector3 = Vector3.UP.cross(way).normalized() * size
	_to = [axis * TRUNK, axis * HEAD]
	_since = 0.0
	_giving_way = false


## From where it is to nothing in the seconds a rock takes to come in, so that the rock takes over
## and the two are never added together [hg-rve].
func give_way() -> void:
	_from = [trunk(), head()]
	_since = 0.0
	_giving_way = true


func advance(delta: float) -> void:
	_since += delta


func trunk() -> Vector3:
	return _turn(0, TRUNK_OUT)


func head() -> Vector3:
	return _turn(1, HEAD_OUT)


func clear() -> void:
	_since = OVER
	_giving_way = false
	_from = [Vector3.ZERO, Vector3.ZERO]
	_to = [Vector3.ZERO, Vector3.ZERO]


func _turn(part: int, out_by: float) -> Vector3:
	if _giving_way:
		return _from[part] * maxf(1.0 - _since / Recoil.RISE, 0.0)
	if _since >= OVER:
		return Vector3.ZERO
	if _since < out_by:
		return _from[part].lerp(_to[part], sin(PI / 2.0 * _since / out_by))
	return _to[part] * (1.0 - smoothstep(BACK_FROM, OVER, _since))
