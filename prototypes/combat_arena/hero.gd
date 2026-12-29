class_name ArenaHero
extends ArenaPartyMember
## The party member the player controls: direct movement and aiming with either input [D33].

var camera: Camera3D

var _using_gamepad: bool = false


func _init() -> void:
	title = "Hero"


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_using_gamepad = true
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if absf(motion.axis_value) > 0.5:
			_using_gamepad = true
	elif event is InputEventMouse or event is InputEventKey:
		_using_gamepad = false


func _wanted_direction() -> Vector3:
	return _camera_relative(Input.get_vector("move_left", "move_right", "move_up", "move_down"))


func _act(move_direction: Vector3) -> void:
	if _can_defend():
		if Input.is_action_just_pressed("parry"):
			begin_parry()
			return
		if Input.is_action_just_pressed("dodge"):
			begin_dodge(move_direction)
			return
	if Input.is_action_pressed("attack"):
		begin_attack()


func _camera_relative(input: Vector2) -> Vector3:
	var yaw: float = camera.global_rotation.y if camera != null else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


func _update_facing(move_direction: Vector3) -> void:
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
