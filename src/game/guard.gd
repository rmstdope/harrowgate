class_name Guard
extends RefCounted
## The timing of the two defences: the held parry [D82] and the timed dodge [D18], with its hop and
## the moment after it in which nothing can be done. What is rolled is the rules core's.

enum State { DOWN, PARRY, HOP, SPENT }

## Seconds.
const HOP_TIME: float = 0.3
const SPENT_TIME: float = 0.35
## So that ticks which add up to a time end it, whatever their last decimals say.
const _SLACK: float = 0.0001

var state: State = State.DOWN
## Seconds since the hop began, or INF when there has been none.
var since_hop: float = INF

var _left: float = 0.0


func advance(delta: float) -> void:
	since_hop += delta
	if state != State.HOP and state != State.SPENT:
		return
	_left -= delta
	if _left > _SLACK:
		return
	if state == State.HOP:
		state = State.SPENT
		_left += SPENT_TIME
	else:
		state = State.DOWN


## Hops, if the guard is down or parrying. True when it did.
func dodge() -> bool:
	if state != State.DOWN and state != State.PARRY:
		return false
	state = State.HOP
	since_hop = 0.0
	_left = HOP_TIME
	return true


func raise() -> void:
	if state == State.DOWN:
		state = State.PARRY


func lower() -> void:
	if state == State.PARRY:
		state = State.DOWN


func reset() -> void:
	state = State.DOWN
	since_hop = INF
