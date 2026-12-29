class_name ArenaHero
extends ArenaPartyMember
## The party member the player controls: direct movement and aiming with either input [D33].

var camera: Camera3D
## Whether the last input came from a gamepad. Decides how the hero aims.
var using_gamepad: bool = false
## The enemy the gamepad's soft lock-on is aiming at, or null.
var locked_on: ArenaEnemy

var _lock_marker: MeshInstance3D


func _init() -> void:
	super()
	title = "Hero"


func _ready() -> void:
	super()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.9
	disc.bottom_radius = 0.9
	disc.height = 0.02
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.2, 0.6)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = material
	_lock_marker = MeshInstance3D.new()
	_lock_marker.mesh = disc
	_lock_marker.top_level = true
	_lock_marker.visible = false
	add_child(_lock_marker)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		using_gamepad = true
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if absf(motion.axis_value) > ArenaTuning.STICK_AIM_DEADZONE:
			using_gamepad = true
	elif event is InputEventMouse or event is InputEventKey:
		using_gamepad = false


func _wanted_direction() -> Vector3:
	return _camera_relative(Input.get_vector("move_left", "move_right", "move_up", "move_down"))


func _act(move_direction: Vector3) -> void:
	var wants_to_exert: bool = Input.is_action_pressed("exert")
	if wants_to_exert != exerting:
		exerting = wants_to_exert
		_show_status()
	# The parry is up for as long as its button is held, and nothing else is done meanwhile but a
	# dodge [D74].
	var holds_parry: bool = Input.is_action_pressed("parry")
	if state == State.PARRY and not holds_parry:
		end_parry()
	if _can_defend() or state == State.PARRY:
		if Input.is_action_just_pressed("dodge"):
			begin_dodge(move_direction)
			return
	if holds_parry:
		# A worn-out weapon says so once per press, not on every frame of the hold.
		var may_say: bool = durability > 0 or Input.is_action_just_pressed("parry")
		if state != State.PARRY and _can_defend() and may_say:
			begin_parry()
		return
	if Input.is_action_pressed("attack"):
		begin_attack()


func _camera_relative(input: Vector2) -> Vector3:
	var yaw: float = camera.global_rotation.y if camera != null else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


func _update_facing(move_direction: Vector3) -> void:
	var wanted: Vector3 = Vector3.ZERO
	locked_on = null
	if using_gamepad:
		var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		var arc: float = ArenaTuning.LOCK_ARC_IDLE
		if stick.length() > ArenaTuning.STICK_AIM_DEADZONE:
			wanted = _camera_relative(stick)
			arc = ArenaTuning.LOCK_ARC_AIMING
		else:
			wanted = move_direction
		locked_on = _enemy_to_lock_on(wanted if wanted.length() > 0.01 else facing, arc)
		if locked_on != null:
			wanted = locked_on.global_position - global_position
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
	_lock_marker.visible = locked_on != null
	if locked_on != null:
		_lock_marker.global_position = locked_on.global_position + Vector3.UP * 0.03


## Soft lock-on [D33]: the nearest enemy within the lock range and within [param arc] degrees
## (full width) around [param towards]. Null when there is none or lock-on is switched off.
func _enemy_to_lock_on(towards: Vector3, arc: float) -> ArenaEnemy:
	if enemies == null or not ArenaTuning.SOFT_LOCK_ON:
		return null
	var nearest: ArenaEnemy = null
	var nearest_distance: float = ArenaTuning.LOCK_RANGE
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child as ArenaEnemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		var distance: float = offset.length()
		if distance > nearest_distance or distance < 0.01:
			continue
		if towards.angle_to(offset) > deg_to_rad(arc) / 2.0:
			continue
		nearest = enemy
		nearest_distance = distance
	return nearest
