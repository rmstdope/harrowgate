class_name ArenaInput
extends RefCounted
## Defines the prototype's input actions in code, for keyboard and mouse and for gamepad [D7].

const STICK_DEADZONE: float = 0.2


static func install() -> void:
	_direction("move_left", KEY_A, JOY_AXIS_LEFT_X, -1.0)
	_direction("move_right", KEY_D, JOY_AXIS_LEFT_X, 1.0)
	_direction("move_up", KEY_W, JOY_AXIS_LEFT_Y, -1.0)
	_direction("move_down", KEY_S, JOY_AXIS_LEFT_Y, 1.0)
	_direction("aim_left", KEY_NONE, JOY_AXIS_RIGHT_X, -1.0)
	_direction("aim_right", KEY_NONE, JOY_AXIS_RIGHT_X, 1.0)
	_direction("aim_up", KEY_NONE, JOY_AXIS_RIGHT_Y, -1.0)
	_direction("aim_down", KEY_NONE, JOY_AXIS_RIGHT_Y, 1.0)

	if _add("attack"):
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.device = -1
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", click)
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.device = -1
		button.button_index = JOY_BUTTON_X
		InputMap.action_add_event("attack", button)
		InputMap.action_add_event("attack", _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0))


## Adds the action unless it exists. Returns whether it was added.
static func _add(action: String) -> bool:
	if InputMap.has_action(action):
		return false
	InputMap.add_action(action, STICK_DEADZONE)
	return true


static func _direction(action: String, key: Key, axis: JoyAxis, value: float) -> void:
	if not _add(action):
		return
	if key != KEY_NONE:
		var press: InputEventKey = InputEventKey.new()
		press.device = -1
		press.physical_keycode = key
		InputMap.action_add_event(action, press)
	InputMap.action_add_event(action, _axis(axis, value))


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.device = -1
	motion.axis = axis
	motion.axis_value = value
	return motion
