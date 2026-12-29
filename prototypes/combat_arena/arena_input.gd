class_name ArenaInput
extends RefCounted
## Defines the prototype's input actions in code, for keyboard and mouse and for gamepad [D7].

const STICK_DEADZONE: float = 0.2


static func install() -> void:
	_bind("move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_bind("move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_bind("move_up", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_bind("move_down", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_bind("aim_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_bind("aim_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_bind("aim_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_bind("aim_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_bind(
		"attack",
		[_mouse(MOUSE_BUTTON_LEFT), _pad(JOY_BUTTON_X), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)]
	)
	_bind("parry", [_mouse(MOUSE_BUTTON_RIGHT), _pad(JOY_BUTTON_LEFT_SHOULDER)])
	_bind("dodge", [_key(KEY_SPACE), _pad(JOY_BUTTON_A)])
	_bind("exert", [_key(KEY_SHIFT), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_bind("restart", [_key(KEY_R), _pad(JOY_BUTTON_START)])


## Adds the action with its events, unless the action already exists.
static func _bind(action: String, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, STICK_DEADZONE)
	for event: InputEvent in events:
		event.device = -1
		InputMap.action_add_event(action, event)


static func _key(key: Key) -> InputEventKey:
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = key
	return press


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = button
	return click


static func _pad(button: JoyButton) -> InputEventJoypadButton:
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.button_index = button
	return press


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	return motion
