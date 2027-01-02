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
## The length of the weapon while ready, which the parry keeps.
const HELD_LENGTH: float = 1.3
## The parry, across the body: which way the blade points, up towards the free hand on the left.
const ACROSS: Vector3 = Vector3(-1.0, 0.14, 0.0)
## Beside the plain shape: metres in front of it and over the floor, of the middle of the weapon.
const GUARD_OUT: float = 0.8
const GUARD_HEIGHT: float = 1.3
## Seconds after a stopped hit during which the weapon is white.
const BLOCK_FLASH: float = 0.15

## Seconds since the last stopped hit, or INF.
var _since_block: float = INF
## Metres of the blade that stick out behind the weapon hand.
var _tail: float = 0.0


func _init() -> void:
	super(BLADE_COLOR, Reach.HALF_ARC, Reach.RANGE)


## A hit was stopped.
func block() -> void:
	_since_block = 0.0


## In a hand, slides the blade back through it until [param tail] metres stick out behind, as far
## as the guard across the body has it. Every pose keeps it so.
func draw_back(tail: float) -> void:
	_tail = tail
	if grip != null:
		_reach_out(_blade_mesh.size.z)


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


## Across the body: the parry. The trail of a strike [param since] seconds ago goes on fading.
## [param recoil] knocks it back where it hangs beside the plain shape; in a hand, the arms do.
func show_guard(since: float, recoil: Recoil = null) -> void:
	_fade_trail(since)
	if grip != null:
		_reach_out(HELD_LENGTH)
		return
	var rocked: float = 0.0 if recoil == null else recoil.amount()
	var turn: Basis = Basis(Vector3.UP, 0.0 if recoil == null else recoil.turn())
	var at: Vector3 = turn * Vector3(0.0, 0.0, -(GUARD_OUT - Recoil.PUSH * rocked))
	at.y = GUARD_HEIGHT - Recoil.SINK * rocked
	if recoil != null:
		at += recoil.away() * Recoil.SWAY
	_blade_mesh.size = Vector3(THICKNESS, THICKNESS, HELD_LENGTH)
	blade.transform = Transform3D(turn * Basis.looking_at(ACROSS.normalized()), at)


func _reach_out(length: float) -> void:
	super(length)
	blade.position.z += _tail


func _paint_blade() -> void:
	var material: StandardMaterial3D = _blade_mesh.material
	material.albedo_color = Color.WHITE if _since_block < BLOCK_FLASH else BLADE_COLOR
	_whiten(_since_block < BLOCK_FLASH)


func show_swing(swing: Swing) -> void:
	var since: float = swing.since_strike
	match swing.state:
		Swing.State.FUMBLE:
			_pose(LOW, HELD_LENGTH, 0.45)
		Swing.State.WINDUP:
			_pose(lerpf(HELD, BACK, swing.windup_share()), 1.5, 1.0)
		Swing.State.RECOVERY when since < RETURN_FROM:
			_pose(lerpf(BACK, THROUGH, minf(since / SWEEP, 1.0)), 1.9, 1.0)
		Swing.State.RECOVERY:
			_pose(lerpf(THROUGH, HELD, minf((since - RETURN_FROM) / RETURN, 1.0)), 1.5, 1.0)
		_:
			_pose(HELD, HELD_LENGTH, 0.85)
	_fade_trail(since)


func _fade_trail(since: float) -> void:
	_show_trail(since)
	if not trail.visible and trail.top_level:
		trail.top_level = false
		trail.transform = Transform3D.IDENTITY
