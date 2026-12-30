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


## A gamepad button that does nothing in the game.
static func pad_button(pressed: bool) -> void:
	_button(JOY_BUTTON_Y, pressed)


## A dodges.
static func pad_a(pressed: bool) -> void:
	_button(JOY_BUTTON_A, pressed)


## The left shoulder button parries.
static func pad_shoulder(pressed: bool) -> void:
	_button(JOY_BUTTON_LEFT_SHOULDER, pressed)


static func space(pressed: bool, echo: bool = false) -> void:
	key(KEY_SPACE, pressed, echo)


## The right mouse button, which parries.
static func right_click(pressed: bool) -> void:
	_mouse_button(MOUSE_BUTTON_RIGHT, pressed)


static func click(pressed: bool) -> void:
	_mouse_button(MOUSE_BUTTON_LEFT, pressed)


static func pad_x(pressed: bool) -> void:
	_button(JOY_BUTTON_X, pressed)


static func right_trigger(value: float) -> void:
	_tilt(JOY_AXIS_TRIGGER_RIGHT, value, 0)


## Lets go of every key and button and centres the sticks.
static func let_go() -> void:
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]:
		key(code, false)
	stick(Vector2.ZERO)
	right_stick(Vector2.ZERO)
	pad_button(false)
	click(false)
	right_click(false)
	pad_x(false)
	pad_a(false)
	pad_shoulder(false)
	right_trigger(0.0)


static func _button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	_send(event)


static func _mouse_button(button: MouseButton, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	# Where the cursor already is, so that a click does not move it.
	var window: Window = (Engine.get_main_loop() as SceneTree).root
	event.position = window.get_final_transform() * window.get_mouse_position()
	event.global_position = event.position
	_send(event)


static func _tilt(axis: JoyAxis, value: float, device: int) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_send(event)


static func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
