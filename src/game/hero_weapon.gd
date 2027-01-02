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
## The parry: metres in front, height of the middle, and the size of the upright weapon.
const GUARD_OUT: float = 0.85
const GUARD_HEIGHT: float = 1.2
const GUARD_SIZE: Vector3 = Vector3(0.17, 1.7, 0.17)
## Seconds after a stopped hit: the weapon is white, and it is turned towards the blow.
const BLOCK_FLASH: float = 0.15
const BLOCK_TURN: float = 0.22

## Seconds since the last stopped hit, or INF.
var _since_block: float = INF
## Degrees to the right of the front that it came from.
var _block_from: float = 0.0


func _init() -> void:
	super(BLADE_COLOR, Reach.HALF_ARC, Reach.RANGE)


## A hit was stopped that came from [param degrees] to the right of the front.
func block(degrees: float) -> void:
	_since_block = 0.0
	_block_from = degrees


## Forgets the last stopped hit.
func settle() -> void:
	_since_block = INF
	_paint_blade()


func advance(delta: float) -> void:
	_since_block += delta
	_paint_blade()


## Leaves the trail where it lies while the hero hops away from it. It comes back to the weapon when
## it has faded.
func leave_trail() -> void:
	if trail.visible:
		trail.top_level = true


## Upright in front: the parry. The trail of a strike [param since] seconds ago goes on fading.
func show_guard(since: float) -> void:
	_fade_trail(since)
	if grip != null:
		_reach_out(GUARD_SIZE.y)
		return
	var degrees: float = _block_from if _since_block < BLOCK_TURN else 0.0
	var turn: Basis = Basis(Vector3.UP, -deg_to_rad(degrees))
	_blade_mesh.size = GUARD_SIZE
	blade.transform = Transform3D(
		turn, turn * Vector3(0.0, 0.0, -GUARD_OUT) + Vector3.UP * GUARD_HEIGHT
	)


func _paint_blade() -> void:
	var material: StandardMaterial3D = _blade_mesh.material
	material.albedo_color = Color.WHITE if _since_block < BLOCK_FLASH else BLADE_COLOR
	_whiten(_since_block < BLOCK_FLASH)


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
	_fade_trail(since)


func _fade_trail(since: float) -> void:
	_show_trail(since)
	if not trail.visible and trail.top_level:
		trail.top_level = false
		trail.transform = Transform3D.IDENTITY
