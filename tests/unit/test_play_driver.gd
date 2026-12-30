extends "res://tests/unit/support/aim_test.gd"
## The verification aid's side of the game: what it is told over its channel reaches the game as
## input. See .claude/skills/verify-harrowgate.

const PlayDriver := preload("res://tools/verify/play_driver.gd")

var driver: PlayDriver


func before_each() -> void:
	super()
	driver = add_child_autofree(PlayDriver.new())


func after_each() -> void:
	await driver.run({"do": "handover"})
	await super()


func test_a_moved_mouse_is_aimed_at() -> void:
	var pixel: Vector2 = _pixel(Vector3(0.0, 0.0, -4.0))
	var reply: Dictionary = await driver.run({"do": "mouse_move", "x": pixel.x, "y": pixel.y})
	await wait_physics_frames(2)
	assert_eq(reply, {"ok": true})
	assert_almost_eq(_front(), Vector3.FORWARD, NEAR)


func test_the_left_mouse_button_attacks_until_let_go() -> void:
	await driver.run({"do": "mouse_button", "name": "left", "down": true})
	assert_true(AttackInput.held())
	await driver.run({"do": "mouse_button", "name": "left", "down": false})
	assert_false(AttackInput.held())


func test_x_and_the_right_trigger_attack() -> void:
	await driver.run({"do": "button", "name": "x", "down": true})
	assert_true(AttackInput.held())
	await driver.run({"do": "button", "name": "x", "down": false})
	assert_false(AttackInput.held())
	await driver.run({"do": "trigger", "side": "right", "value": 1.0})
	assert_true(AttackInput.held())
	await driver.run({"do": "trigger", "side": "right", "value": 0.0})
	assert_false(AttackInput.held())


func test_the_left_stick_walks_and_the_right_stick_aims() -> void:
	await driver.run({"do": "stick", "side": "left", "x": 1.0, "y": 0.0})
	await wait_physics_frames(5)
	assert_almost_eq(hero.velocity, _screen(Vector2.RIGHT) * 6.0, NEAR)
	await driver.run({"do": "stick", "side": "right", "x": 0.0, "y": -1.0})
	await wait_physics_frames(2)
	assert_almost_eq(_front(), _screen(Vector2.UP), NEAR)


func test_the_game_goes_on_listening_when_its_window_loses_the_focus() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_process_frames(1)
	await driver.run({"do": "stick", "side": "left", "x": 1.0, "y": 0.0})
	await wait_physics_frames(5)
	assert_almost_eq(hero.velocity, _screen(Vector2.RIGHT) * 6.0, NEAR)


func test_after_a_handover_losing_the_focus_stops_the_hero_again() -> void:
	await driver.run({"do": "handover"})
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_process_frames(1)
	Play.stick(Vector2.RIGHT)
	await wait_physics_frames(5)
	assert_eq(hero.velocity, Vector3.ZERO)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)


func test_the_real_mouse_is_not_heard_while_it_drives() -> void:
	await wait_process_frames(2)
	await driver.run({"do": "button", "name": "a", "down": true})
	Play.mouse(Vector2(10.0, 10.0))
	assert_true(hero.hides_cursor(), "still the gamepad")


func test_after_a_handover_the_real_mouse_is_heard() -> void:
	await wait_process_frames(2)
	await driver.run({"do": "button", "name": "a", "down": true})
	await driver.run({"do": "handover"})
	Play.mouse(Vector2(10.0, 10.0))
	assert_false(hero.hides_cursor())


func test_driving_again_after_a_handover_the_game_listens_again() -> void:
	for verb: Dictionary in [{"do": "stick", "side": "left", "x": 1.0, "y": 0.0}, {"do": "drive"}]:
		await driver.run({"do": "handover"})
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		await wait_process_frames(1)
		await driver.run(verb)
		Play.stick(Vector2.RIGHT)
		await wait_physics_frames(5)
		assert_almost_eq(hero.velocity, _screen(Vector2.RIGHT) * 6.0, NEAR, str(verb))
		Play.stick(Vector2.ZERO)


func test_until_the_mouse_is_moved_the_aim_rests_below_the_hero() -> void:
	await wait_process_frames(1)
	Play.key(KEY_D, true)
	Play.key(KEY_D, false)
	await wait_physics_frames(2)
	assert_true(AimInput.pointed.is_finite(), "not wherever a person's pointer is")
	var middle: Vector2 = get_viewport().get_visible_rect().get_center()
	assert_eq(AimInput.pointed.x, middle.x)
	assert_gt(AimInput.pointed.y, middle.y)


func test_the_answer_goes_to_the_one_who_asked() -> void:
	assert_eq(driver.listen(0), OK)
	# A command still under way for a client that has given up.
	driver._busy = true
	var first: StreamPeerTCP = await _connect()
	first.disconnect_from_host()
	var second: StreamPeerTCP = await _connect()
	driver._answer('{"do": "dance"}')
	assert_has(await _ask(second, '{"do": "ping"}'), "pid")


func test_handover_lets_go_of_everything_and_gives_the_cursor_back() -> void:
	await driver.run({"do": "mouse_move", "x": 10.0, "y": 10.0})
	await driver.run({"do": "mouse_button", "name": "left", "down": true})
	await driver.run({"do": "button", "name": "x", "down": true})
	await driver.run({"do": "trigger", "side": "right", "value": 1.0})
	await driver.run({"do": "stick", "side": "left", "x": 1.0, "y": 1.0})
	await driver.run({"do": "stick", "side": "right", "x": 1.0, "y": 0.0})
	await driver.run({"do": "handover"})
	assert_false(AttackInput.held())
	assert_eq(WalkInput.stick(), Vector2.ZERO)
	assert_eq(AimInput.stick(), Vector2.ZERO)
	assert_eq(AimInput.pointed, Vector2.INF)


func test_a_command_it_does_not_know_is_refused() -> void:
	for command: Dictionary in [
		{"do": "dance"},
		{"do": "button", "name": "turbo", "down": true},
		{"do": "mouse_button", "name": "thumb", "down": true},
		{"do": "stick", "side": "middle", "x": 0.0, "y": 0.0},
		{"do": "mouse_move", "x": 1.0},
	]:
		var reply: Dictionary = await driver.run(command)
		assert_has(reply, "error", str(command))


func test_a_picture_is_refused_without_a_window_to_take_it_of() -> void:
	var reply: Dictionary = await driver.run({"do": "shot", "path": "user://no.png"})
	assert_has(reply, "error")


func test_it_answers_a_command_sent_to_its_port() -> void:
	assert_eq(driver.listen(0), OK)
	var reply: Dictionary = await _ask(await _connect(), '{"do": "ping"}')
	assert_eq(int(reply["pid"]), OS.get_process_id())


func _connect() -> StreamPeerTCP:
	var client: StreamPeerTCP = StreamPeerTCP.new()
	client.connect_to_host("127.0.0.1", driver.port())
	for frame: int in 60:
		client.poll()
		if client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			break
		await wait_process_frames(1)
	await wait_process_frames(2)
	return client


## The first line that comes back.
func _ask(client: StreamPeerTCP, line: String) -> Dictionary:
	client.put_data((line + "\n").to_utf8_buffer())
	var answer: String = ""
	for frame: int in 120:
		client.poll()
		if client.get_available_bytes() > 0:
			answer += client.get_utf8_string(client.get_available_bytes())
		if answer.contains("\n"):
			break
		await wait_process_frames(1)
	return JSON.parse_string(answer.get_slice("\n", 0))


## A spot on the floor, as a place in a screenshot.
func _pixel(spot: Vector3) -> Vector2:
	return get_window().get_final_transform() * camera.unproject_position(spot)
