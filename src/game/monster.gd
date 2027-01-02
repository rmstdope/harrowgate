class_name Monster
extends WalkingEnemy
## A monster [D17]: a big purple figure that walks up, marks a circle round itself and slams down
## as the circle has filled. Whoever it covers then is hit, with no attack roll, though the hero
## may dodge it; a parry does not help [D92]. The person it is shown as makes the blow with a
## movement of its own [Slam]; the plain shape rears up and is squeezed.

## Metres a second.
const SPEED: float = 2.4
const RADIUS: float = 0.9
const HEIGHT: float = 2.6
const BODY_COLOR: Color = Color(0.5, 0.25, 0.6)
const NOSE_COLOR: Color = Color8(51, 51, 51)
## How far back a stopped blow leans it, in radians.
const LEAN: float = 0.3
## How far a hit throws it, as a share of how far it throws a person of the hero's size.
const JOLT: float = 0.5
## Metres from the hero, middle to middle, at which it stops to strike.
const STOP_AT: float = 2.2
## Seconds the circle fills, at the end of which it shows brighter, that it stands still after the
## blow, and that a stopped blow holds it.
const WARNING: float = 0.9
const LATE: float = 0.3
const STILL: float = 1.3
const REEL: float = 1.3
## The plain shape reared up: how many times its height, and metres off the ground, reached this
## far into the warning.
const REAR: float = 1.3
const RISE: float = 0.5
const REARED_BY: float = 0.8
## Slammed down: how much of its height is left, and seconds until it is itself again.
const SQUEEZE: float = 0.7
const SQUEEZED_FOR: float = 0.3
## Metres: how high its health bar is, and its lock-on ring from its middle.
const BAR_AT: float = 3.55
const RING: float = 1.3

## The circle of the blow being warned of, or of the one just landed.
var mark: AttackMark = AttackMark.new()

## The posture it was last shown in, and those a stop and its fall found it in.
var _shown: BodyPose = Slam.warned(WARNING)
var _stopped_from: BodyPose
var _dropped_from: BodyPose


func _init(built_from: CombatantDefinition) -> void:
	super(built_from)
	speed = SPEED
	radius = RADIUS
	height = HEIGHT
	lean = LEAN
	ring_radius = RING
	health_bar.position.y = BAR_AT
	behaviour = _new_behaviour()
	_build_figure(BODY_COLOR, NOSE_COLOR)
	add_child(mark)


func stand_again() -> void:
	super()
	mark.clear()
	body.position = Vector3.ZERO
	_dropped_from = null
	_pose(Slam.warned(WARNING))


func _new_behaviour() -> EnemyBehaviour:
	return EnemyBehaviour.new(STOP_AT, WARNING, STILL, REEL)


## Neither while the circle fills nor while it is bent over its fists, which lasts until it may
## move again.
func _takes_jolt(critical: bool) -> bool:
	if behaviour.state in [EnemyBehaviour.State.WINDUP, EnemyBehaviour.State.RECOVERY]:
		return false
	return super(critical)


func _jolt_size() -> float:
	return JOLT


## The circle flashes whether or not anyone is in it. Only the hero is hurt.
func _strike() -> void:
	mark.flash()
	if prey.is_beaten() or not AttackMark.covers(global_position, prey.global_position):
		return
	var hit: Hit = Hit.telegraphed(
		prey.combatant, definition.damage_count, definition.damage_sides, dice
	)
	var defence: Defence = prey.defend(hit, global_position)
	var words: OutcomeWords = OutcomeWords.of_blow(hit, defence, prey.is_parrying())
	words.position = prey.position + Vector3.UP * Hero.WORDS_HEIGHT
	get_parent().add_child(words)
	prey.struck(hit, global_position)


## The circle goes. The movement goes too if it is beaten, as it falls; a stopped blow's arms are
## thrown from where they were.
func _end_blow() -> void:
	mark.cancel()
	body.position = Vector3.ZERO
	if is_beaten():
		if _dropped_from == null:
			_dropped_from = _shown
		_pose(_dropped_from.faded(1.0 - _fallen_for / Topple.FALL))
	else:
		_stopped_from = _shown


## The circle as far as it has filled, and the figure: slamming down or reeling.
func _show() -> void:
	var pose: BodyPose = Slam.warned(WARNING)
	match behaviour.state:
		EnemyBehaviour.State.WINDUP:
			if not mark.filling:
				mark.begin(global_position)
			mark.fill(behaviour.windup_share(), behaviour.left() < LATE)
			pose = Slam.warned(behaviour.left())
		EnemyBehaviour.State.RECOVERY:
			pose = Slam.struck(behaviour.since_strike)
		EnemyBehaviour.State.REELING:
			pose = Slam.stopped(_stopped_from, behaviour.elapsed)
	_pose(pose)
	body.basis = Basis(_lean_axis, _lean_now())
	if figure == null:
		_stretch()
	_paint(_flash_left / FLASH, 1.0)


func _pose(pose: BodyPose) -> void:
	_shown = pose
	if figure != null:
		figure.pose = pose


## The plain shape has no arms: it rears, rises and is squeezed.
func _stretch() -> void:
	var tall: float = 1.0
	var risen: float = 0.0
	if behaviour.state == EnemyBehaviour.State.WINDUP:
		var reared: float = minf(behaviour.windup_share() / REARED_BY, 1.0)
		tall = lerpf(1.0, REAR, reared)
		risen = RISE * reared * reared
	elif behaviour.since_strike < SQUEEZED_FOR:
		tall = lerpf(SQUEEZE, 1.0, behaviour.since_strike / SQUEEZED_FOR)
	body.basis = body.basis * Basis.from_scale(Vector3(1.0, tall, 1.0))
	body.position.y = risen
