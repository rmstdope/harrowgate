extends RefCounted
## Plays the game as a person's hands would, through real input events.


static func key(code: Key, pressed: bool, echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	_send(event)


## Holds the left stick at [param to]: x to the right, y down.
static func stick(to: Vector2, device: int = 0) -> void:
	_tilt(JOY_AXIS_LEFT_X, to.x, device)
	_tilt(JOY_AXIS_LEFT_Y, to.y, device)


## Lets go of every key and centres the stick.
static func let_go() -> void:
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		key(code, false)
	stick(Vector2.ZERO)


static func _tilt(axis: JoyAxis, value: float, device: int) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_send(event)


static func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
