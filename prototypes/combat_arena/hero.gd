class_name ArenaHero
extends CharacterBody3D
## The player's capsule: direct movement, aiming, the main attack, parry and dodge
## [D33, D16, D18].

## Emitted with a line of text for every roll the hero makes.
signal roll_reported(text: String)
## Emitted when hit points or weapon durability change.
signal changed
## Emitted at zero hit points.
signal downed

enum State { READY, WINDUP, RECOVERY, PARRY, DODGE, DEFENCE_RECOVERY }
enum HitResult { LANDED, PARRIED, DODGED }

const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color(0.25, 0.5, 0.8)
const FUMBLE_COLOR: Color = Color(0.9, 0.6, 0.2)
const PARRY_COLOR: Color = Color(0.3, 0.9, 0.9)
const DODGE_COLOR: Color = Color(0.65, 0.9, 0.45)
const SPENT_COLOR: Color = Color(0.2, 0.28, 0.42)
const GOOD_TEXT: Color = Color(0.5, 1.0, 0.6)
const BAD_TEXT: Color = Color(0.9, 0.15, 0.1)

var dice: Dice
var camera: Camera3D
## The node whose children are the enemies an attack can reach.
var enemies: Node3D
## Unit vector on the ground plane that the hero aims along.
var facing: Vector3 = Vector3.FORWARD
var hit_points: int = ArenaTuning.HERO_HIT_POINTS
var armour: int = ArenaTuning.HERO_ARMOUR
var weapon_skill: int = ArenaTuning.HERO_WEAPON_SKILL
var evade_skill: int = ArenaTuning.HERO_EVADE_SKILL
var durability: int = ArenaTuning.HERO_WEAPON_DURABILITY
var state: State = State.READY

var _state_left: float = 0.0
var _fumbled: bool = false
var _dodge_direction: Vector3 = Vector3.ZERO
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
	if state == State.DODGE:
		velocity = _dodge_direction * (ArenaTuning.DODGE_DISTANCE / ArenaTuning.DODGE_WINDOW)
	elif state == State.READY:
		velocity = direction * ArenaTuning.HERO_SPEED
	else:
		velocity = direction * ArenaTuning.HERO_SPEED * ArenaTuning.ATTACK_MOVE_FACTOR
	move_and_slide()
	_aim(direction)
	_tick_state(delta, direction)


## Resolves one attack against the nearest enemy in reach. Returns null when nothing is in reach.
func strike() -> StandInRules.AttackResult:
	var target: ArenaEnemy = _target_in_reach()
	if target == null:
		return null
	var result: StandInRules.AttackResult = StandInRules.attack(
		dice,
		weapon_skill,
		ArenaTuning.HERO_DAMAGE_COUNT,
		ArenaTuning.HERO_DAMAGE_SIDES,
		target.armour
	)
	var above: Vector3 = target.global_position + Vector3.UP * (target.height + 0.8)
	var parent: Node3D = get_parent()
	var outcome: String = ""
	match result.outcome:
		StandInRules.Outcome.CRITICAL:
			outcome = "critical, %d damage" % result.damage
			FloatingText.spawn(parent, above, "Critical %d" % result.damage, Color(1.0, 0.85, 0.2))
		StandInRules.Outcome.SUCCESS:
			outcome = "hit, %d damage" % result.damage
			FloatingText.spawn(parent, above, str(result.damage), Color.WHITE)
		StandInRules.Outcome.FAILURE:
			outcome = "miss"
			FloatingText.spawn(parent, above, "Miss", Color(0.7, 0.7, 0.7))
		StandInRules.Outcome.FUMBLE:
			outcome = "fumble"
			_say("Fumble", FUMBLE_COLOR)
	target.take_damage(result.damage)
	roll_reported.emit("Attack: rolled %d against %d: %s" % [result.roll, weapon_skill, outcome])
	return result


## Opens the parry window. Does nothing when the weapon is worn out.
func begin_parry() -> void:
	if durability <= 0:
		_say("Weapon worn out", BAD_TEXT)
		return
	_enter(State.PARRY, ArenaTuning.PARRY_WINDOW)


## Opens the dodge window and hops along [param direction], or backwards when it is zero.
func begin_dodge(direction: Vector3) -> void:
	_dodge_direction = -facing
	if direction.length() > 0.01:
		_dodge_direction = direction.normalized()
	_enter(State.DODGE, ArenaTuning.DODGE_WINDOW)


## An enemy's hit reaches the hero, with armour already taken off [param damage]. If a parry or
## dodge window is open, the defence is rolled; a failed roll means the hit lands [D18]. A
## critical cannot be defended [D62].
func receive_hit(damage: int, critical: bool = false) -> HitResult:
	if hit_points == 0:
		return HitResult.LANDED
	var prefix: String = "Critical " if critical else ""
	var defending: bool = state == State.PARRY or state == State.DODGE
	if defending and critical:
		prefix = "Cannot be defended "
	elif defending and (state == State.DODGE or durability > 0):
		var parrying: bool = state == State.PARRY
		var skill: int = weapon_skill if parrying else evade_skill
		var check: StandInRules.CheckResult = StandInRules.check(dice, skill)
		if parrying:
			durability -= 1
			changed.emit()
		var defence: String = "Parry" if parrying else "Dodge"
		var report: String = "%s: rolled %d against %d: " % [defence, check.roll, skill]
		if check.succeeded():
			_say("Parried" if parrying else "Dodged", GOOD_TEXT)
			roll_reported.emit(report + "success")
			return HitResult.PARRIED if parrying else HitResult.DODGED
		roll_reported.emit(report + "failure, the hit lands")
		prefix = defence + " failed "
	_say("%s-%d" % [prefix, damage], BAD_TEXT)
	take_damage(damage)
	return HitResult.LANDED


## Takes damage that armour has already been taken off.
func take_damage(amount: int) -> void:
	if amount <= 0 or hit_points == 0:
		return
	hit_points = maxi(hit_points - amount, 0)
	changed.emit()
	if hit_points == 0:
		downed.emit()
		return
	_material.albedo_color = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_material, "albedo_color", _state_color(), 0.2)


## Back to full hit points, with a whole weapon, and ready to act.
func restore() -> void:
	hit_points = ArenaTuning.HERO_HIT_POINTS
	durability = ArenaTuning.HERO_WEAPON_DURABILITY
	_fumbled = false
	_enter(State.READY, 0.0)
	changed.emit()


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


func _tick_state(delta: float, direction: Vector3) -> void:
	if _can_defend():
		if Input.is_action_just_pressed("parry"):
			begin_parry()
			return
		if Input.is_action_just_pressed("dodge"):
			begin_dodge(direction)
			return
	if state == State.READY:
		if Input.is_action_pressed("attack"):
			_enter(State.WINDUP, ArenaTuning.ATTACK_WINDUP)
		return
	_state_left -= delta
	if _state_left > 0.0:
		return
	match state:
		State.WINDUP:
			var result: StandInRules.AttackResult = strike()
			_fumbled = result != null and result.outcome == StandInRules.Outcome.FUMBLE
			var recovery: float = ArenaTuning.ATTACK_RECOVERY
			if _fumbled:
				recovery = ArenaTuning.FUMBLE_RECOVERY
			_enter(State.RECOVERY, recovery)
		State.PARRY, State.DODGE:
			_enter(State.DEFENCE_RECOVERY, ArenaTuning.DEFENCE_RECOVERY)
		_:
			_fumbled = false
			_enter(State.READY, 0.0)


## A defence can start when the hero is ready, or to cut short the recovery of an attack that
## was not fumbled.
func _can_defend() -> bool:
	if state == State.READY:
		return true
	return state == State.RECOVERY and not _fumbled and ArenaTuning.DEFENCE_CANCELS_RECOVERY


func _enter(new_state: State, duration: float) -> void:
	state = new_state
	_state_left = duration
	_material.albedo_color = _state_color()
	_weapon.visible = state in [State.WINDUP, State.RECOVERY, State.PARRY]
	_weapon.rotation.y = 0.0
	if state == State.PARRY:
		# Held across the body.
		_weapon.scale.z = 1.2
		_weapon.rotation.y = PI / 2.0
		_weapon.position = Vector3(0.0, HEIGHT * 0.55, -RADIUS - 0.3)
		return
	# Pulled back while winding up, thrust out to the full reach after the strike.
	var length: float = 0.8 if state == State.WINDUP else ArenaTuning.ATTACK_RANGE
	_weapon.scale.z = length
	_weapon.position = Vector3(0.35, HEIGHT * 0.55, -length / 2.0)


func _state_color() -> Color:
	match state:
		State.PARRY:
			return PARRY_COLOR
		State.DODGE:
			return DODGE_COLOR
		State.DEFENCE_RECOVERY:
			return SPENT_COLOR
		State.RECOVERY:
			return FUMBLE_COLOR if _fumbled else BODY_COLOR
	return BODY_COLOR


func _say(text: String, color: Color) -> void:
	var above: Vector3 = global_position + Vector3.UP * (HEIGHT + 0.8)
	FloatingText.spawn(get_parent(), above, text, color)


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
