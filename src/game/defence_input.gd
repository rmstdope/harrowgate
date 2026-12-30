class_name DefenceInput
extends RefCounted
## The input actions for the parry and the dodge, on keyboard, mouse and gamepad [D7].

# The combat prototype has actions named "parry" and "dodge".
const _PARRY: StringName = &"hero_parry"
const _DODGE: StringName = &"hero_dodge"


## Adds the actions, unless they already exist.
static func install() -> void:
	var right: InputEventMouseButton = InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	var shoulder: InputEventJoypadButton = InputEventJoypadButton.new()
	shoulder.button_index = JOY_BUTTON_LEFT_SHOULDER
	_add(_PARRY, [right, shoulder])
	var space: InputEventKey = InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	var a: InputEventJoypadButton = InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	_add(_DODGE, [space, a])


static func parry_held() -> bool:
	return Input.is_action_pressed(_PARRY)


## Whether [param event] presses the parry, which may be let go before [method parry_held] is next
## asked.
static func is_parry_press(event: InputEvent) -> bool:
	return event.is_action_pressed(_PARRY)


## Whether [param event] presses dodge. A key that only repeats itself does not.
static func is_dodge_press(event: InputEvent) -> bool:
	return event.is_action_pressed(_DODGE)


static func release() -> void:
	Input.action_release(_PARRY)


static func _add(action: StringName, events: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for event: InputEvent in events:
		# From any keyboard, mouse and gamepad.
		event.device = -1
		InputMap.action_add_event(action, event)
