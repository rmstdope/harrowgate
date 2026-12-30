class_name HumanoidEnemy
extends Enemy
## An enemy that walks up to the hero, warns, and rolls to hit [D17]: a red figure the hero's size
## and shape, a dark block marking its front and a weapon in its hand. With no prey it stands
## still.

## Metres a second.
const SPEED: float = 3.5
const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color8(190, 62, 54)
const NOSE_COLOR: Color = Color8(60, 60, 64)
## How far towards white the warning turns it.
const PALE: float = 0.5
## A stopped blow: how far it is pushed, in metres, how fast, and how far it leans back.
const PUSH: float = 0.5
const PUSH_SPEED: float = 2.5
const LEAN: float = 0.38
## Seconds it takes to lean back, and to straighten up at the end.
const LEAN_IN: float = 0.15
const LEAN_OUT: float = 0.25

## Whom it fights, and what rolls its attacks. Given by whoever put it there.
var prey: Hero
var dice: Dice
## The blocks it walks round, centre to size, both as x and z.
var blocks: Dictionary[Vector2, Vector2] = {}
var behaviour: EnemyBehaviour = EnemyBehaviour.new()
var weapon: EnemyWeapon
## Its place, and its turn around the up axis when it stands there.
var home: Vector3
var home_yaw: float = 0.0

## It was beaten in the very moment its own blow landed, which still counts.
var _last_blow: bool = false
var _push: Vector3 = Vector3.ZERO
var _push_left: float = 0.0
var _lean_axis: Vector3 = Vector3.RIGHT


func _init(built_from: CombatantDefinition) -> void:
	super(built_from)
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	skin.append(_add_mesh(capsule, BODY_COLOR, Vector3(0.0, HEIGHT / 2.0, 0.0)))
	var nose: BoxMesh = BoxMesh.new()
	nose.size = Vector3(0.25, 0.25, 0.5)
	_add_mesh(nose, NOSE_COLOR, Vector3(0.0, HEIGHT * 0.75, -RADIUS))
	weapon = EnemyWeapon.new()
	body.add_child(weapon)

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)


## Puts it in its place, facing [param yaw], and keeps that as the one it goes back to.
func settle(at: Vector3, yaw: float) -> void:
	home = at
	home_yaw = yaw
	position = home
	rotation.y = home_yaw


## The unit vector on the ground its front points along.
func facing() -> Vector3:
	return -global_basis.z


## The colour of its body as it is now.
func color() -> Color:
	return skin[0].albedo_color


## A critical stops a blow being warned of, unless the blow lands in that very moment.
func struck(hit: Hit, from: Vector3, critical: bool = false) -> void:
	var landing: bool = behaviour.blow_is_due(get_physics_process_delta_time())
	super(hit, from, critical)
	if is_beaten():
		_last_blow = landing
		return
	if critical and behaviour.state == EnemyBehaviour.State.WINDUP and not landing:
		behaviour.reel()
		_push = global_position - from
		_push.y = 0.0
		_push = _push.normalized()
		_push_left = PUSH
		_lean_axis = Topple.axis(self, from)


func stand_again() -> void:
	super()
	behaviour = EnemyBehaviour.new()
	_last_blow = false
	_push_left = 0.0
	position = home
	rotation.y = home_yaw
	weapon.show_behaviour(behaviour)


func _physics_process(delta: float) -> void:
	super(delta)
	if is_beaten() and not _last_blow:
		weapon.trail.visible = false
		return
	if prey != null:
		_act(delta)
	_last_blow = false
	if is_beaten():
		weapon.trail.visible = false
		return
	_show()


func _color_of(material: StandardMaterial3D, built: Color) -> Color:
	if material not in skin:
		return built
	match behaviour.state:
		EnemyBehaviour.State.FUMBLE:
			return Hero.FUMBLE_COLOR
		EnemyBehaviour.State.WINDUP:
			return built.lerp(Color.WHITE, PALE)
	return built


func _act(delta: float) -> void:
	var beaten: bool = prey.is_beaten()
	var to_prey: Vector3 = prey.global_position - global_position
	to_prey.y = 0.0
	if behaviour.advance(delta, to_prey.length(), beaten) and not beaten:
		_strike()
	if is_beaten():
		return
	match behaviour.state:
		EnemyBehaviour.State.REELING:
			var step: float = minf(PUSH_SPEED * delta, _push_left)
			_push_left -= step
			_walk(_push * step)
		# The warning's first moment is the last one it turns in.
		EnemyBehaviour.State.WINDUP when behaviour.elapsed == 0.0:
			_face(to_prey)
		EnemyBehaviour.State.COMING when not beaten:
			_face(to_prey)
			var next: Vector3 = Route.toward(position, prey.position, blocks, RADIUS)
			_walk((next - position).limit_length(SPEED * delta))
		EnemyBehaviour.State.RETURNING:
			_go_home(delta)


## The blow lands along the way it faced when the warning began. Outside it nothing is rolled.
func _strike() -> void:
	if not EnemyBehaviour.reaches(global_position, facing(), prey.global_position):
		return
	var attack: Attack = Attack.roll(combatant, prey.combatant, dice)
	var words: OutcomeWords = OutcomeWords.new(attack, true)
	var over: Node3D = self if OutcomeWords.over_the_striker(attack.outcome) else prey
	words.position = over.position + Vector3.UP * Hero.WORDS_HEIGHT
	get_parent().add_child(words)
	if attack.outcome == SkillCheck.Outcome.FUMBLE:
		behaviour.fumble()
	elif attack.hit != null:
		prey.struck(attack.hit, global_position)


func _go_home(delta: float) -> void:
	var left: Vector3 = home - position
	left.y = 0.0
	if left.length() <= SPEED * delta:
		position = home
		rotation.y = home_yaw
		combatant = definition.build()
		health_bar.visible = false
		behaviour.arrived()
		return
	var way: Vector3 = Route.toward(position, home, blocks, RADIUS) - position
	_face(way)
	_walk(way.limit_length(SPEED * delta))


func _walk(motion: Vector3) -> void:
	motion.y = 0.0
	var hit: KinematicCollision3D = move_and_collide(motion)
	if hit != null:
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))


func _face(way: Vector3) -> void:
	if not is_zero_approx(Vector2(way.x, way.z).length()):
		rotation.y = atan2(-way.x, -way.z)


## The lean of a stopped blow, the colour and the weapon.
func _show() -> void:
	var lean: float = 0.0
	if behaviour.state == EnemyBehaviour.State.REELING:
		lean = (
			LEAN * minf(behaviour.elapsed / LEAN_IN, 1.0) * minf(behaviour.left() / LEAN_OUT, 1.0)
		)
	body.basis = Basis(_lean_axis, lean)
	_paint(_flash_left / FLASH, 1.0)
	weapon.show_behaviour(behaviour)


func _add_mesh(mesh: PrimitiveMesh, color_of: Color, at: Vector3) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color_of
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	body.add_child(instance)
	return material
