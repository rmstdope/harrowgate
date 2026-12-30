class_name AimInput
extends RefCounted
## Which input the player aims with: the one last touched, with no setting [D33]. Also the right
## stick's actions [D7].

enum Source { NONE, MOUSE, GAMEPAD }

## How far the right stick is pushed before it counts.
const STICK_DEAD_ZONE: float = 0.3

const _STICK: Array[StringName] = [
	&"aim_stick_left", &"aim_stick_right", &"aim_stick_up", &"aim_stick_down"
]

## Where the verification aid holds the cursor, in the picture, or INF for the real one. A window
## in the background hears nothing of the mouse, so tools/verify sets this.
static var pointed: Vector2 = Vector2.INF

var source: Source = Source.NONE


## Where the cursor is in the picture of [param viewport].
static func pointer(viewport: Viewport) -> Vector2:
	return pointed if pointed.is_finite() else viewport.get_mouse_position()


## Adds the actions, unless they already exist.
static func install() -> void:
	var axes: Array[JoyAxis] = [
		JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_RIGHT_Y
	]
	var signs: Array[float] = [-1.0, 1.0, -1.0, 1.0]
	for index: int in 4:
		if InputMap.has_action(_STICK[index]):
			continue
		InputMap.add_action(_STICK[index], STICK_DEAD_ZONE)
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.device = -1
		motion.axis = axes[index]
		motion.axis_value = signs[index]
		InputMap.action_add_event(_STICK[index], motion)


## Where the right stick points, on the screen: x to the right, y down. Zero at rest.
static func stick() -> Vector2:
	return Input.get_vector(_STICK[0], _STICK[1], _STICK[2], _STICK[3])


static func release_stick() -> void:
	for action: StringName in _STICK:
		Input.action_release(action)


## To be given every input event.
func hear(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not (event as InputEventMouseMotion).relative.is_zero_approx():
			source = Source.MOUSE
	elif event is InputEventKey or event is InputEventMouseButton:
		if event.is_pressed() and not event.is_echo():
			source = Source.MOUSE
	elif event is InputEventJoypadButton:
		if event.is_pressed():
			source = Source.GAMEPAD
	elif event is InputEventJoypadMotion:
		if _out_of_rest(event as InputEventJoypadMotion):
			source = Source.GAMEPAD


## Whether the stick that [param event] moved is pushed, or the right trigger, which attacks,
## is pulled. The left trigger does nothing.
static func _out_of_rest(event: InputEventJoypadMotion) -> bool:
	var axis: JoyAxis = event.axis
	if axis == JOY_AXIS_TRIGGER_RIGHT:
		return event.axis_value > AttackInput.TRIGGER_DEAD_ZONE
	if axis == JOY_AXIS_RIGHT_X or axis == JOY_AXIS_RIGHT_Y:
		return stick() != Vector2.ZERO
	if axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_LEFT_Y:
		return WalkInput.stick() != Vector2.ZERO
	return false
