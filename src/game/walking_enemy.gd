class_name WalkingEnemy
extends Enemy
## An enemy that walks up to the hero, warns and strikes [D17], round in shape with a dark block
## marking its front. With no prey it stands still. A subclass says what its blow and its warning
## are.

## A stopped blow: how far it is pushed, in metres, how fast, and seconds it takes to lean back
## and to straighten up at the end.
const PUSH: float = 0.5
const PUSH_SPEED: float = 2.5
const LEAN_IN: float = 0.15
const LEAN_OUT: float = 0.25
## Metres a second it steps aside with when it walks into another enemy.
const SIDESTEP: float = 1.5

## Metres a second, and its size in metres. Set by the subclass, as is how far a stopped blow
## leans it back, in radians.
var speed: float
var radius: float
var height: float
var lean: float
## Whom it fights, and what rolls its attacks. Given by whoever put it there.
var prey: Hero
var dice: Dice
## The blocks it walks round, centre to size, both as x and z.
var blocks: Dictionary[Vector2, Vector2] = {}
var behaviour: EnemyBehaviour
## Its place, and its turn around the up axis when it stands there.
var home: Vector3
var home_yaw: float = 0.0

## It was beaten in the very moment its own blow landed, which still counts.
var _last_blow: bool = false
var _push: Vector3 = Vector3.ZERO
var _push_left: float = 0.0
var _lean_axis: Vector3 = Vector3.RIGHT
## The side it has been made to step round on, as 1 or -1, because the other was shut, or 0.
var _side: float = 0.0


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


## A critical stops a blow being warned of, unless the blow lands in that very moment [D84, D87].
func struck(hit: Hit, from: Vector3, critical: bool = false) -> void:
	var landing: bool = behaviour.blow_is_due(get_physics_process_delta_time())
	super(hit, from, critical)
	if is_beaten():
		_last_blow = landing
		if not landing:
			_end_blow()
		return
	if critical and behaviour.state == EnemyBehaviour.State.WINDUP and not landing:
		behaviour.reel()
		_end_blow()
		_push = global_position - from
		_push.y = 0.0
		_push = _push.normalized()
		_push_left = PUSH
		_lean_axis = Topple.axis(self, from)


## A blow stopped, or arms thrown wide by one, are movements a jolt would spoil.
func _takes_jolt(critical: bool) -> bool:
	if behaviour.state == EnemyBehaviour.State.REELING:
		return false
	return not (
		critical
		and behaviour.state == EnemyBehaviour.State.WINDUP
		and not behaviour.blow_is_due(get_physics_process_delta_time())
	)


func stand_again() -> void:
	super()
	behaviour = _new_behaviour()
	_last_blow = false
	_push_left = 0.0
	_side = 0.0
	position = home
	rotation.y = home_yaw
	# Again, now that what it was doing is forgotten: a warning's colour must not stay.
	_paint(0.0, 1.0)


func _physics_process(delta: float) -> void:
	var from: Vector3 = position
	_live(delta)
	if figure != null:
		figure.show_speed(_walked(from, delta))


## Metres a second it has walked of its own will since it was at [param from], [param delta]
## seconds ago. Being pushed is not walking.
func _walked(from: Vector3, delta: float) -> float:
	var walks: bool = (
		behaviour.state == EnemyBehaviour.State.COMING
		or behaviour.state == EnemyBehaviour.State.RETURNING
	)
	if is_beaten() or not walks or delta <= 0.0:
		return 0.0
	return position.distance_to(from) / delta


func _live(delta: float) -> void:
	super._physics_process(delta)
	if is_beaten() and not _last_blow:
		_end_blow()
		return
	if prey != null:
		_act(delta)
	_last_blow = false
	if is_beaten():
		_end_blow()
		return
	_show()


## The numbers of what it does.
func _new_behaviour() -> EnemyBehaviour:
	return EnemyBehaviour.new()


## The warning is over: the blow lands, whether or not there is anyone to hurt.
func _strike() -> void:
	pass


## Takes away what shows of a blow that will not land, or that it cannot go on showing.
func _end_blow() -> void:
	pass


## Poses and colours it from what it is doing.
func _show() -> void:
	pass


## How far back a stopped blow has it leaning now, in radians.
func _lean_now() -> float:
	if behaviour.state != EnemyBehaviour.State.REELING:
		return 0.0
	return lean * minf(behaviour.elapsed / LEAN_IN, 1.0) * minf(behaviour.left() / LEAN_OUT, 1.0)


## The figure and what it collides with, its nose in [param nose_color].
func _build_figure(body_color: Color, nose_color: Color) -> void:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	skin.append(_add_mesh(capsule, body_color, Vector3(0.0, height / 2.0, 0.0)))
	var nose: BoxMesh = BoxMesh.new()
	nose.size = Vector3(0.25, 0.25, 0.5)
	_add_mesh(nose, nose_color, Vector3(0.0, height * 0.75, -radius))

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	add_child(collision)


func _act(delta: float) -> void:
	var beaten: bool = prey.is_beaten()
	var to_prey: Vector3 = prey.global_position - global_position
	to_prey.y = 0.0
	if behaviour.advance(delta, to_prey.length(), beaten):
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
			_side = 0.0
			_face(to_prey)
		EnemyBehaviour.State.COMING when not beaten:
			_face(to_prey)
			var next: Vector3 = WalkingPath.toward(position, prey.position, blocks, radius)
			_stride((next - position).limit_length(speed * delta))
		EnemyBehaviour.State.RETURNING:
			_go_home(delta)


func _go_home(delta: float) -> void:
	var left: Vector3 = home - position
	left.y = 0.0
	if left.length() <= speed * delta:
		position = home
		rotation.y = home_yaw
		combatant = definition.build()
		health_bar.visible = false
		behaviour.arrived()
		return
	var way: Vector3 = WalkingPath.toward(position, home, blocks, radius) - position
	_face(way)
	_stride(way.limit_length(speed * delta))


## A step of its own will. Into another enemy, it also goes round: sliding alone would leave one
## that is dead behind the other standing there for good.
func _stride(motion: Vector3) -> void:
	var met: KinematicCollision3D = _walk(motion)
	if met == null or not met.get_collider() is WalkingEnemy:
		return
	var aside: Vector3 = Vector3.UP.cross(met.get_normal()).normalized()
	# To the side it already leans towards, and dead in line, always the same one.
	var side: float = _side
	if side == 0.0:
		side = -1.0 if aside.dot(motion) < -0.001 * motion.length() else 1.0
	var shut: KinematicCollision3D = _walk(
		aside * side * SIDESTEP * get_physics_process_delta_time()
	)
	# A wall or a block is on that side: go round on the other, and keep to it.
	if shut != null and not shut.get_collider() is WalkingEnemy:
		_side = -side


## Moves by [param motion], sliding along what it meets, which is returned.
func _walk(motion: Vector3) -> KinematicCollision3D:
	motion.y = 0.0
	var hit: KinematicCollision3D = move_and_collide(motion)
	if hit != null:
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	return hit


func _face(way: Vector3) -> void:
	if not is_zero_approx(Vector2(way.x, way.z).length()):
		rotation.y = atan2(-way.x, -way.z)


func _add_mesh(mesh: PrimitiveMesh, color_of: Color, at: Vector3) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color_of
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	body.add_child(instance)
	stand_ins.append(instance)
	return material
