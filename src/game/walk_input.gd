class_name WalkInput
extends RefCounted
## The input actions for walking, on keyboard and gamepad [D7]. The two are read apart, so that
## a stick that rests off centre cannot bend the way of a key.

## How far the left stick is pushed before it counts. The rest of its travel is the whole range
## of speed.
const STICK_DEAD_ZONE: float = 0.2

const _KEYS: Array[StringName] = [
	&"walk_key_left", &"walk_key_right", &"walk_key_up", &"walk_key_down"
]
const _STICK: Array[StringName] = [
	&"walk_stick_left", &"walk_stick_right", &"walk_stick_up", &"walk_stick_down"
]

## The keys that were let go of for the player, whose repeats must not press them again.
static var _away: Dictionary[StringName, bool] = {}


## Adds the actions, unless they already exist.
static func install() -> void:
	var keys: Array[Key] = [KEY_A, KEY_D, KEY_W, KEY_S]
	var axes: Array[JoyAxis] = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_LEFT_Y]
	var signs: Array[float] = [-1.0, 1.0, -1.0, 1.0]
	for index: int in 4:
		var press: InputEventKey = InputEventKey.new()
		press.physical_keycode = keys[index]
		_bind(_KEYS[index], press)
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = axes[index]
		motion.axis_value = signs[index]
		_bind(_STICK[index], motion)


## Where the player asks to walk, on the screen: x to the right, y down, at most one long.
static func direction() -> Vector2:
	var keys: Vector2 = Input.get_vector(_KEYS[0], _KEYS[1], _KEYS[2], _KEYS[3])
	return (keys + stick()).limit_length(1.0)


## Where the left stick points. Zero at rest.
static func stick() -> Vector2:
	return Input.get_vector(_STICK[0], _STICK[1], _STICK[2], _STICK[3])


## Lets go of the keys until each is pressed afresh. A key still down when the window comes back
## only repeats itself, and a repeat would press its action again.
static func release_keys() -> void:
	for action: StringName in _KEYS:
		_away[action] = true
		Input.action_release(action)


## To be given every input event, after [method release_keys].
static func hear(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	for action: StringName in _KEYS:
		if not event.is_action(action):
			continue
		if not event.is_echo():
			_away.erase(action)
		elif _away.has(action):
			Input.action_release(action)


static func release_stick() -> void:
	for action: StringName in _STICK:
		Input.action_release(action)


static func _bind(action: StringName, event: InputEvent) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, STICK_DEAD_ZONE)
	# From any keyboard and any gamepad.
	event.device = -1
	InputMap.action_add_event(action, event)
