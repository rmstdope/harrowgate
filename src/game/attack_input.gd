class_name AttackInput
extends RefCounted
## The input action for the main attack, on mouse and gamepad [D7].

## How far the right trigger is pulled before it counts.
const TRIGGER_DEAD_ZONE: float = 0.3

# The combat prototype has an action named "attack".
const _ACTION: StringName = &"hero_attack"


## Adds the action, unless it already exists.
static func install() -> void:
	if InputMap.has_action(_ACTION):
		return
	InputMap.add_action(_ACTION, TRIGGER_DEAD_ZONE)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_X
	var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	for event: InputEvent in [click, button, trigger]:
		# From any mouse and any gamepad.
		event.device = -1
		InputMap.action_add_event(_ACTION, event)


static func held() -> bool:
	return Input.is_action_pressed(_ACTION)


## Whether [param event] presses attack, which may be let go before [method held] is next asked.
static func is_press(event: InputEvent) -> bool:
	return event.is_action_pressed(_ACTION)


static func release() -> void:
	Input.action_release(_ACTION)
