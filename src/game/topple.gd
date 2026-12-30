class_name Topple
extends RefCounted
## How a fighter falls.

## Seconds, and how far over, in radians.
const FALL: float = 0.35
const FALLEN: float = 1.45


## The level axis, in [param body]'s own space, to tip it about so that it falls away from
## [param from].
static func axis(body: Node3D, from: Vector3) -> Vector3:
	var away: Vector3 = body.global_position - from
	away.y = 0.0
	if away.is_zero_approx():
		away = Vector3.FORWARD
	return (body.global_basis.inverse() * Vector3.UP.cross(away)).normalized()


## The tilt [param seconds] after the blow, about [param about]: slow to start, as a thing falls.
static func tilt(about: Vector3, seconds: float) -> Basis:
	var share: float = minf(seconds / FALL, 1.0)
	return Basis(about, FALLEN * share * share)
