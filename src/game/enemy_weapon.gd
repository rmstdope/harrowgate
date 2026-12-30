class_name EnemyWeapon
extends HeldWeapon
## The weapon in an enemy's hand, posed from what the enemy is doing.

## Degrees to the right of the front: drawn back in the warning, where the sweep starts, and
## where it ends.
const DRAWN: float = 115.0
const FROM: float = 70.0
const THROUGH: float = -60.0
## Seconds after the strike: when the weapon starts back and how long that takes.
const RETURN_FROM: float = 0.16
const RETURN: float = 0.2
## The draw is done this many times over before the warning is.
const DRAW_PACE: float = 2.2
const BLADE_COLOR: Color = Color8(84, 84, 92)


func _init() -> void:
	super(BLADE_COLOR, EnemyBehaviour.HALF_ARC, EnemyBehaviour.REACH)


func show_behaviour(behaviour: EnemyBehaviour) -> void:
	var since: float = behaviour.since_strike
	match behaviour.state:
		EnemyBehaviour.State.FUMBLE, EnemyBehaviour.State.REELING:
			_pose(LOW, 1.3, 0.45)
		EnemyBehaviour.State.WINDUP:
			var share: float = minf(behaviour.elapsed / EnemyBehaviour.WINDUP * DRAW_PACE, 1.0)
			_pose(lerpf(HELD, DRAWN, share), 1.6, 1.15)
		EnemyBehaviour.State.RECOVERY when since < RETURN_FROM:
			_pose(lerpf(FROM, THROUGH, minf(since / SWEEP, 1.0)), 1.9, 1.0)
		EnemyBehaviour.State.RECOVERY when since < RETURN_FROM + RETURN:
			_pose(lerpf(THROUGH, HELD, (since - RETURN_FROM) / RETURN), 1.5, 1.0)
		_:
			_pose(HELD, 1.3, 0.85)
	_show_trail(since)
