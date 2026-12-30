extends SceneTree
## Starts the game with the verification aid in it. Run by tools/verify/play.py:
## godot --path . -s tools/verify/run_game.gd -- --port <port>

const PlayDriver := preload("res://tools/verify/play_driver.gd")


func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var at: int = arguments.find("--port")
	var driver: PlayDriver = PlayDriver.new()
	root.add_child(driver)
	if at < 0 or driver.listen(int(arguments[at + 1])) != OK:
		printerr("The verification aid needs a free --port.")
		quit(1)
		return
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	change_scene_to_file.call_deferred(main)
