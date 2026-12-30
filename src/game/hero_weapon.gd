class_name HeroWeapon
extends HeldWeapon
## The weapon in the hero's hand, posed from the swing.

## Degrees to the right of the front: drawn back, and swept through to.
const BACK: float = 70.0
const THROUGH: float = -60.0
## Seconds after the strike: when the weapon starts back and how long that takes.
const RETURN_FROM: float = 0.16
const RETURN: float = 0.12
const BLADE_COLOR: Color = Color(0.87, 0.87, 0.67)


func _init() -> void:
	super(BLADE_COLOR, Reach.HALF_ARC, Reach.RANGE)


func show_swing(swing: Swing) -> void:
	var since: float = swing.since_strike
	match swing.state:
		Swing.State.FUMBLE:
			_pose(LOW, 1.3, 0.45)
		Swing.State.WINDUP:
			_pose(lerpf(HELD, BACK, swing.windup_share()), 1.5, 1.0)
		Swing.State.RECOVERY when since < RETURN_FROM:
			_pose(lerpf(BACK, THROUGH, minf(since / SWEEP, 1.0)), 1.9, 1.0)
		Swing.State.RECOVERY:
			_pose(lerpf(THROUGH, HELD, minf((since - RETURN_FROM) / RETURN, 1.0)), 1.5, 1.0)
		_:
			_pose(HELD, 1.3, 0.85)
	_show_trail(since)
