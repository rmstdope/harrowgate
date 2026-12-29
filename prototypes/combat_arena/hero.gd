class_name ArenaHero
extends CharacterBody3D
## The player's capsule: direct movement, aiming and the main attack [D33, D16].

## Emitted when an attack reached a target and was rolled.
signal struck(result: StandInRules.AttackResult)
signal hit_points_changed
## Emitted at zero hit points.
signal downed

enum State { READY, WINDUP, RECOVERY }

const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color(0.25, 0.5, 0.8)
const FUMBLE_COLOR: Color = Color(0.9, 0.6, 0.2)

var dice: Dice
var camera: Camera3D
## The node whose children are the enemies an attack can reach.
var enemies: Node3D
## Unit vector on the ground plane that the hero aims along.
var facing: Vector3 = Vector3.FORWARD
var hit_points: int = ArenaTuning.HERO_HIT_POINTS
var armour: int = ArenaTuning.HERO_ARMOUR

var _state: State = State.READY
var _state_left: float = 0.0
var _using_gamepad: bool = false
var _material: StandardMaterial3D
var _weapon: MeshInstance3D


func _ready() -> void:
	axis_lock_linear_y = true
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_material = StandardMaterial3D.new()
	_material.albedo_color = BODY_COLOR
	capsule.material = _material
	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = capsule
	body.position.y = HEIGHT / 2.0
	add_child(body)

	# A nose, so the facing can be read from above.
	var nose: MeshInstance3D = _box(Vector3(0.25, 0.25, 0.5), Color(0.9, 0.9, 0.95))
	nose.position = Vector3(0.0, HEIGHT * 0.75, -RADIUS)
	add_child(nose)

	_weapon = _box(Vector3(0.15, 0.15, 1.0), Color(0.85, 0.85, 0.6))
	_weapon.visible = false
	add_child(_weapon)

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_using_gamepad = true
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if absf(motion.axis_value) > 0.5:
			_using_gamepad = true
	elif event is InputEventMouse or event is InputEventKey:
		_using_gamepad = false


func _physics_process(delta: float) -> void:
	var direction: Vector3 = _camera_relative(
		Input.get_vector("move_left", "move_right", "move_up", "move_down")
	)
	var speed: float = ArenaTuning.HERO_SPEED
	if _state != State.READY:
		speed *= ArenaTuning.ATTACK_MOVE_FACTOR
	velocity = direction * speed
	move_and_slide()
	_aim(direction)
	_tick_attack(delta)


## Resolves one attack against the nearest enemy in reach. Returns null when nothing is in reach.
func strike() -> StandInRules.AttackResult:
	var target: ArenaEnemy = _target_in_reach()
	if target == null:
		return null
	var result: StandInRules.AttackResult = StandInRules.attack(
		dice,
		ArenaTuning.HERO_WEAPON_SKILL,
		ArenaTuning.HERO_DAMAGE_COUNT,
		ArenaTuning.HERO_DAMAGE_SIDES,
		target.armour
	)
	var above: Vector3 = target.global_position + Vector3.UP * (target.height + 0.8)
	var parent: Node3D = get_parent()
	match result.outcome:
		StandInRules.Outcome.CRITICAL:
			FloatingText.spawn(parent, above, "Critical %d" % result.damage, Color(1.0, 0.85, 0.2))
		StandInRules.Outcome.SUCCESS:
			FloatingText.spawn(parent, above, str(result.damage), Color.WHITE)
		StandInRules.Outcome.FAILURE:
			FloatingText.spawn(parent, above, "Miss", Color(0.7, 0.7, 0.7))
		StandInRules.Outcome.FUMBLE:
			var over_hero: Vector3 = global_position + Vector3.UP * (HEIGHT + 0.8)
			FloatingText.spawn(parent, over_hero, "Fumble", FUMBLE_COLOR)
	target.take_damage(result.damage)
	struck.emit(result)
	return result


## Takes damage that armour has already been taken off.
func take_damage(amount: int) -> void:
	if amount <= 0 or hit_points == 0:
		return
	hit_points = maxi(hit_points - amount, 0)
	hit_points_changed.emit()
	if hit_points == 0:
		downed.emit()
		return
	_material.albedo_color = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_material, "albedo_color", BODY_COLOR, 0.2)


## Back to full hit points and ready to act.
func restore() -> void:
	hit_points = ArenaTuning.HERO_HIT_POINTS
	_material.albedo_color = BODY_COLOR
	_enter(State.READY, 0.0)
	hit_points_changed.emit()


func _camera_relative(input: Vector2) -> Vector3:
	var yaw: float = camera.global_rotation.y if camera != null else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


func _aim(move_direction: Vector3) -> void:
	var wanted: Vector3 = Vector3.ZERO
	if _using_gamepad:
		var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if stick.length() > ArenaTuning.STICK_AIM_DEADZONE:
			wanted = _camera_relative(stick)
		else:
			wanted = move_direction
	elif camera != null:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var ground: Plane = Plane(Vector3.UP, global_position.y)
		var hit: Variant = ground.intersects_ray(
			camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)
		)
		if hit != null:
			var point: Vector3 = hit
			wanted = point - global_position
	wanted.y = 0.0
	if wanted.length() > 0.01:
		facing = wanted.normalized()
	rotation.y = atan2(-facing.x, -facing.z)


func _tick_attack(delta: float) -> void:
	if _state == State.READY:
		if Input.is_action_pressed("attack"):
			_enter(State.WINDUP, ArenaTuning.ATTACK_WINDUP)
		return
	_state_left -= delta
	if _state_left > 0.0:
		return
	if _state == State.WINDUP:
		var result: StandInRules.AttackResult = strike()
		var fumbled: bool = result != null and result.outcome == StandInRules.Outcome.FUMBLE
		_material.albedo_color = FUMBLE_COLOR if fumbled else BODY_COLOR
		var recovery: float = ArenaTuning.ATTACK_RECOVERY
		if fumbled:
			recovery = ArenaTuning.FUMBLE_RECOVERY
		_enter(State.RECOVERY, recovery)
	else:
		_material.albedo_color = BODY_COLOR
		_enter(State.READY, 0.0)


func _enter(state: State, duration: float) -> void:
	_state = state
	_state_left = duration
	_weapon.visible = state != State.READY
	# Pulled back while winding up, thrust out to the full reach after the strike.
	var length: float = 0.8 if state == State.WINDUP else ArenaTuning.ATTACK_RANGE
	_weapon.scale.z = length
	_weapon.position = Vector3(0.35, HEIGHT * 0.55, -length / 2.0)


func _target_in_reach() -> ArenaEnemy:
	if enemies == null:
		return null
	var nearest: ArenaEnemy = null
	var nearest_distance: float = INF
	var half_arc: float = deg_to_rad(ArenaTuning.ATTACK_ARC) / 2.0
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child as ArenaEnemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		# Measured to the enemy's surface, as if it were as thin as the hero.
		var distance: float = maxf(offset.length() - (enemy.radius - RADIUS), 0.0)
		if distance > ArenaTuning.ATTACK_RANGE or distance >= nearest_distance:
			continue
		if distance > 0.01 and facing.angle_to(offset) > half_arc:
			continue
		nearest = enemy
		nearest_distance = distance
	return nearest


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	return instance
