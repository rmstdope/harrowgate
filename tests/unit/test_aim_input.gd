extends GutTest
## Which input aims is the one last touched [D33], and a stick at rest never counts.

const Play := preload("res://tests/unit/support/play.gd")

var aim: AimInput


func before_each() -> void:
	aim = AimInput.new()


func before_all() -> void:
	WalkInput.install()
	AimInput.install()


func after_each() -> void:
	Play.let_go()


func test_nothing_is_touched_at_first() -> void:
	assert_eq(aim.source, AimInput.Source.NONE)


func test_keys_mouse_movement_and_buttons_are_the_mouse() -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.relative = Vector2(1.0, 0.0)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	for event: InputEvent in [motion, click, key]:
		aim.source = AimInput.Source.GAMEPAD
		aim.hear(event)
		assert_eq(aim.source, AimInput.Source.MOUSE, event.as_text())


func test_a_repeat_a_release_and_a_mouse_that_has_not_moved_do_not_count() -> void:
	var still: InputEventMouseMotion = InputEventMouseMotion.new()
	var let_go: InputEventMouseButton = InputEventMouseButton.new()
	var repeat: InputEventKey = InputEventKey.new()
	repeat.pressed = true
	repeat.echo = true
	var release: InputEventKey = InputEventKey.new()
	for event: InputEvent in [still, let_go, repeat, release]:
		aim.source = AimInput.Source.GAMEPAD
		aim.hear(event)
		assert_eq(aim.source, AimInput.Source.GAMEPAD, event.as_text())


func test_a_stick_out_of_its_rest_or_a_button_is_the_gamepad() -> void:
	Play.stick(Vector2(0.5, 0.0))
	aim.hear(_tilted(JOY_AXIS_LEFT_X, 0.5))
	assert_eq(aim.source, AimInput.Source.GAMEPAD, "left stick")
	Play.stick(Vector2.ZERO)
	aim.source = AimInput.Source.MOUSE
	Play.right_stick(Vector2(0.0, 0.5))
	aim.hear(_tilted(JOY_AXIS_RIGHT_Y, 0.5))
	assert_eq(aim.source, AimInput.Source.GAMEPAD, "right stick")
	aim.source = AimInput.Source.MOUSE
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.pressed = true
	aim.hear(button)
	assert_eq(aim.source, AimInput.Source.GAMEPAD, "button")


func test_sticks_at_rest_and_the_left_trigger_do_not_count() -> void:
	aim.source = AimInput.Source.MOUSE
	Play.right_stick(Vector2(0.29, 0.0))
	aim.hear(_tilted(JOY_AXIS_RIGHT_X, 0.29))
	Play.stick(Vector2(0.19, 0.0))
	aim.hear(_tilted(JOY_AXIS_LEFT_X, 0.19))
	aim.hear(_tilted(JOY_AXIS_TRIGGER_LEFT, 1.0))
	aim.hear(_tilted(JOY_AXIS_TRIGGER_RIGHT, 0.29))
	assert_eq(aim.source, AimInput.Source.MOUSE)


## It attacks, so pulling it is using the gamepad.
func test_the_right_trigger_pulled_is_the_gamepad() -> void:
	aim.source = AimInput.Source.MOUSE
	aim.hear(_tilted(JOY_AXIS_TRIGGER_RIGHT, 0.5))
	assert_eq(aim.source, AimInput.Source.GAMEPAD)


func test_the_right_stick_rests_up_to_three_tenths() -> void:
	Play.right_stick(Vector2(0.29, 0.0))
	assert_eq(AimInput.stick(), Vector2.ZERO)
	Play.right_stick(Vector2(0.0, -0.32))
	assert_lt(AimInput.stick().y, 0.0)


func _tilted(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event
