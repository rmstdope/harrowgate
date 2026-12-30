extends GutTest
## Attack is the left mouse button, X or the right trigger.

const Play := preload("res://tests/unit/support/play.gd")


func before_all() -> void:
	AttackInput.install()


func after_each() -> void:
	Play.let_go()
	await wait_physics_frames(1)


func test_each_of_the_three_holds_attack() -> void:
	var ways: Dictionary[String, Callable] = {
		"mouse": Play.click, "X": Play.pad_x, "trigger": _trigger
	}
	for title: String in ways:
		assert_false(AttackInput.held(), title)
		ways[title].call(true)
		await wait_physics_frames(3)
		assert_true(AttackInput.held(), title)
		ways[title].call(false)
		await wait_physics_frames(2)
		assert_false(AttackInput.held(), title)


func test_the_trigger_rests_up_to_three_tenths() -> void:
	Play.right_trigger(0.29)
	await wait_physics_frames(2)
	assert_false(AttackInput.held())


## One that is let go again before the next physics tick must still be seen.
func test_the_press_itself_is_known_from_its_event() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(AttackInput.is_press(click))
	click.pressed = false
	assert_false(AttackInput.is_press(click))
	var other: InputEventMouseButton = InputEventMouseButton.new()
	other.button_index = MOUSE_BUTTON_RIGHT
	other.pressed = true
	assert_false(AttackInput.is_press(other))


func test_release_lets_go_of_a_held_button() -> void:
	Play.click(true)
	await wait_physics_frames(2)
	AttackInput.release()
	await wait_physics_frames(2)
	assert_false(AttackInput.held())


func _trigger(pressed: bool) -> void:
	Play.right_trigger(1.0 if pressed else 0.0)
