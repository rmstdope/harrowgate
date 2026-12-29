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


## Holds the right stick at [param to]: x to the right, y down.
static func right_stick(to: Vector2, device: int = 0) -> void:
	_tilt(JOY_AXIS_RIGHT_X, to.x, device)
	_tilt(JOY_AXIS_RIGHT_Y, to.y, device)


## Moves the mouse to [param to], a place in the picture.
static func mouse(to: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	# Events come in window pixels, which the headless window does not share with the picture.
	var window: Window = (Engine.get_main_loop() as SceneTree).root
	event.position = window.get_final_transform() * to
	event.global_position = event.position
	event.relative = Vector2.ONE
	_send(event)


static func pad_button(pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = pressed
	_send(event)


## Lets go of every key and button and centres the sticks.
static func let_go() -> void:
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		key(code, false)
	stick(Vector2.ZERO)
	right_stick(Vector2.ZERO)
	pad_button(false)


static func _tilt(axis: JoyAxis, value: float, device: int) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_send(event)


static func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
