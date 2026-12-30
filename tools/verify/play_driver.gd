extends Node
## The verification aid inside the game: it takes commands, one JSON object a line, on this
## machine only, and feeds them to the game as input. It is for tools/verify/play.py and no part
## of the game: only tools/verify/run_game.gd adds it.
##
## Places are pixels of a screenshot. The keyboard is not here: real keys reach a window in the
## background, and the mouse and a gamepad do not.

const _MOUSE: Dictionary[String, MouseButton] = {
	"left": MOUSE_BUTTON_LEFT, "right": MOUSE_BUTTON_RIGHT, "middle": MOUSE_BUTTON_MIDDLE
}
const _PAD: Dictionary[String, JoyButton] = {
	"a": JOY_BUTTON_A,
	"b": JOY_BUTTON_B,
	"x": JOY_BUTTON_X,
	"y": JOY_BUTTON_Y,
	"lb": JOY_BUTTON_LEFT_SHOULDER,
	"rb": JOY_BUTTON_RIGHT_SHOULDER,
	"ls": JOY_BUTTON_LEFT_STICK,
	"rs": JOY_BUTTON_RIGHT_STICK,
	"back": JOY_BUTTON_BACK,
	"start": JOY_BUTTON_START,
	"up": JOY_BUTTON_DPAD_UP,
	"down": JOY_BUTTON_DPAD_DOWN,
	"left": JOY_BUTTON_DPAD_LEFT,
	"right": JOY_BUTTON_DPAD_RIGHT,
}
const _STICKS: Dictionary[String, Array] = {
	"left": [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], "right": [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
}
const _TRIGGERS: Dictionary[String, JoyAxis] = {
	"left": JOY_AXIS_TRIGGER_LEFT, "right": JOY_AXIS_TRIGGER_RIGHT
}
## Where the aim rests until the mouse is moved, as shares of the picture: below the hero.
const _RESTING: Vector2 = Vector2(0.5, 0.75)
## Marks the mouse events made here, to tell them from a person's.
const _AID_MOUSE: int = 7
## The most pictures one burst takes, as they are all held until the last is taken.
const _MOST_PICTURES: int = 100

var _server: TCPServer = TCPServer.new()
var _peer: StreamPeerTCP
var _received: PackedByteArray = PackedByteArray()
var _busy: bool = false
## Until a handover: the game is kept listening although its window has lost the focus.
var _driving: bool = true
var _input_commands: Dictionary[String, Callable] = {
	"mouse_move": _move_mouse,
	"mouse_button": _press_mouse,
	"stick": _tilt_stick,
	"trigger": _pull_trigger,
	"button": _press_button,
}
var _mouse_held: Array[MouseButton] = []
var _buttons_held: Array[JoyButton] = []
var _axes_held: Array[JoyAxis] = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_drive(true)


## While driving, the real mouse passes through the window, so that a person working on top of it
## cannot turn the hero or take the focus by clicking.
func _drive(driving: bool) -> void:
	_driving = driving
	if driving:
		# A person who had the window may have left the game not listening.
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		# Never wherever the person's own pointer is, which a key would otherwise aim at.
		if not AimInput.pointed.is_finite():
			AimInput.pointed = get_viewport().get_visible_rect().size * _RESTING
	if DisplayServer.has_feature(DisplayServer.FEATURE_MOUSE):
		get_window().mouse_passthrough = driving


## Takes commands on [param at] of 127.0.0.1, or on a free port when it is 0.
func listen(at: int) -> Error:
	return _server.listen(at, "127.0.0.1")


func port() -> int:
	return _server.get_local_port()


## Does what [param command] says. The reply holds "error" when it could not.
func run(command: Dictionary) -> Dictionary:
	var verb: String = str(command.get("do"))
	if _input_commands.has(verb):
		_drive(true)
		return _input_commands[verb].call(command)
	var reply: Dictionary = {"ok": true}
	match verb:
		"ping":
			var size: Vector2i = get_window().size
			reply = {"ok": true, "pid": OS.get_process_id(), "size": [size.x, size.y]}
		"size":
			reply = _resize(command)
		"shot":
			reply = await _shoot(command)
		"burst":
			reply = await _burst(command)
		"drive":
			# Said before keys, which do not come this way.
			_drive(true)
		"handover":
			_hand_over()
		"quit":
			get_tree().quit.call_deferred()
		_:
			reply = {"error": "unknown command: %s" % command}
	return reply


## The game takes the focus as it starts, and a person may click in it and away. It would then
## ignore all input, so it is told the focus is back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _driving:
		get_tree().root.propagate_notification.call_deferred(NOTIFICATION_APPLICATION_FOCUS_IN)


## A person's mouse reaches the game while it has the focus, and would turn the aim to the
## mouse in the middle of a gamepad check.
func _input(event: InputEvent) -> void:
	if _driving and event is InputEventMouse and event.device != _AID_MOUSE:
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# Input is heard from the last node first, so this one stays last, to hear it before the game.
	if get_index() < get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)
	# One command at a time: whoever comes while one is under way waits to be taken.
	if _busy:
		return
	if _server.is_listening() and _server.is_connection_available():
		_peer = _server.take_connection()
		_received = PackedByteArray()
	if _peer == null:
		return
	_peer.poll()
	if _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_peer = null
		return
	var waiting: int = _peer.get_available_bytes()
	if waiting > 0:
		_received.append_array(_peer.get_data(waiting)[1] as PackedByteArray)
	var end: int = _received.find("\n".unicode_at(0))
	if end >= 0:
		var line: String = _received.slice(0, end).get_string_from_utf8()
		_received = _received.slice(end + 1)
		_answer(line)


func _answer(line: String) -> void:
	_busy = true
	var command: Variant = JSON.parse_string(line)
	var reply: Dictionary = {"error": "not a command: %s" % line}
	if command is Dictionary:
		reply = await run(command as Dictionary)
	if _peer != null:
		_peer.put_data((JSON.stringify(reply) + "\n").to_utf8_buffer())
	_busy = false


func _move_mouse(command: Dictionary) -> Dictionary:
	if not _has_numbers(command, ["x", "y"]):
		return {"error": "mouse_move takes x and y"}
	var pixel: Vector2 = Vector2(command["x"] as float, command["y"] as float)
	AimInput.pointed = get_window().get_final_transform().affine_inverse() * pixel
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = pixel
	event.global_position = pixel
	event.relative = Vector2.ONE
	event.device = _AID_MOUSE
	_send(event)
	return {"ok": true}


func _press_mouse(command: Dictionary) -> Dictionary:
	var name_of: String = str(command.get("name"))
	if not _MOUSE.has(name_of) or not command.get("down") is bool:
		return {"error": "mouse_button takes a name, one of %s, and down" % [_MOUSE.keys()]}
	_click(_MOUSE[name_of], command["down"] as bool)
	return {"ok": true}


func _click(button: MouseButton, down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.device = _AID_MOUSE
	var window: Window = get_window()
	# Where the cursor is, so that a click does not move it.
	event.position = window.get_final_transform() * AimInput.pointer(window)
	event.global_position = event.position
	_hold(_mouse_held, button, down)
	_send(event)


func _tilt_stick(command: Dictionary) -> Dictionary:
	var side: String = str(command.get("side"))
	if not _STICKS.has(side) or not _has_numbers(command, ["x", "y"]):
		return {"error": "stick takes a side, left or right, and x and y"}
	_tilt(_STICKS[side][0] as JoyAxis, command["x"] as float)
	_tilt(_STICKS[side][1] as JoyAxis, command["y"] as float)
	return {"ok": true}


func _pull_trigger(command: Dictionary) -> Dictionary:
	var side: String = str(command.get("side"))
	if not _TRIGGERS.has(side) or not _has_numbers(command, ["value"]):
		return {"error": "trigger takes a side, left or right, and a value"}
	_tilt(_TRIGGERS[side], command["value"] as float)
	return {"ok": true}


func _press_button(command: Dictionary) -> Dictionary:
	var name_of: String = str(command.get("name"))
	if not _PAD.has(name_of) or not command.get("down") is bool:
		return {"error": "button takes a name, one of %s, and down" % [_PAD.keys()]}
	_press(_PAD[name_of], command["down"] as bool)
	return {"ok": true}


func _press(button: JoyButton, down: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	_hold(_buttons_held, button, down)
	_send(event)


func _tilt(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = clampf(value, -1.0, 1.0)
	_hold(_axes_held, axis, value != 0.0)
	_send(event)


## Lets go of all it holds and gives the cursor back to the real mouse, so that a person can play.
func _hand_over() -> void:
	_drive(false)
	for button: MouseButton in _mouse_held.duplicate():
		_click(button, false)
	for button: JoyButton in _buttons_held.duplicate():
		_press(button, false)
	for axis: JoyAxis in _axes_held.duplicate():
		_tilt(axis, 0.0)
	AimInput.pointed = Vector2.INF


func _resize(command: Dictionary) -> Dictionary:
	if not _has_numbers(command, ["w", "h"]):
		return {"error": "size takes w and h"}
	get_window().size = Vector2i(int(command["w"] as float), int(command["h"] as float))
	return {"ok": true}


func _shoot(command: Dictionary) -> Dictionary:
	var refusal: Dictionary = _refuse_pictures(command)
	if not refusal.is_empty():
		return refusal
	return _save(await _picture(), str(command["path"]))


## [code]count[/code] pictures [code]every[/code] seconds apart, as path-01.png and on. They are
## saved after the last one, so that saving does not slow the taking.
func _burst(command: Dictionary) -> Dictionary:
	var refusal: Dictionary = _refuse_pictures(command)
	if not refusal.is_empty():
		return refusal
	if not _has_numbers(command, ["count", "every"]):
		return {"error": "burst takes a path, a count and every"}
	var pictures: Array[Image] = []
	for number: int in clampi(int(command["count"] as float), 1, _MOST_PICTURES):
		if number > 0:
			await get_tree().create_timer(command["every"] as float).timeout
		pictures.append(await _picture())
	var stem: String = str(command["path"]).trim_suffix(".png")
	for number: int in pictures.size():
		var reply: Dictionary = _save(pictures[number], "%s-%02d.png" % [stem, number + 1])
		if reply.has("error"):
			return reply
	return {"ok": true}


func _refuse_pictures(command: Dictionary) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"error": "a headless game draws nothing to take a picture of"}
	if not command.get("path") is String:
		return {"error": "a picture needs a path"}
	return {}


## The frame as the game draws it now. macOS has it stop drawing a window that is covered, so the
## picture is drawn here rather than waited for.
func _picture() -> Image:
	RenderingServer.viewport_set_update_mode(
		get_window().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS
	)
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	return get_window().get_texture().get_image()


func _save(picture: Image, path: String) -> Dictionary:
	var error: Error = picture.save_png(path)
	if error != OK:
		return {"error": "could not save %s: %s" % [path, error_string(error)]}
	return {"ok": true}


func _has_numbers(command: Dictionary, keys: Array[String]) -> bool:
	return keys.all(
		func(key: String) -> bool: return command.get(key) is float or command.get(key) is int
	)


func _hold(held: Array, what: int, down: bool) -> void:
	held.erase(what)
	if down:
		held.append(what)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
