extends Node3D
## Asset trial, step 5: plays the shared animation library on the generated, rigged humanoid.
##
## The back row is the library's own mannequin; in front of it stand the generated humanoids, one
## row each, every column playing one animation. The generated props stand to the right. Run it with
## `godot --path . prototypes/asset_trial/animation_sheet.tscn -- --shot=<png>` to save a picture
## and quit, or without `--shot` to watch the animations loop.

const LIBRARY: String = "res://assets/trial/animation/ual1_standard.glb"
## One row each, from the back: the mannequin, then every generated humanoid.
const FIGURES: Array[String] = [
	LIBRARY,
	"res://assets/trial/rigged/humanoid_warrior.glb",
	"res://assets/trial/guard/rigged.glb",
]
const PROPS: Array[String] = [
	"res://assets/trial/clean/prop_chest.glb",
	"res://assets/trial/barrel/clean.glb",
]
const ANIMATIONS: Array[String] = [
	"Idle",
	"Walk",
	"Jog_Fwd",
	"Sword_Attack",
	"Hit_Chest",
	"Roll",
	"Spell_Simple_Shoot",
	"Death01",
]
const SPACING: float = 1.6
const ROW_SPACING: float = 2.6
## Where in each animation the picture is taken, as a share of its length.
const MOMENT: float = 0.45

var _shot: String = ""
var _players: Array[AnimationPlayer] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			_shot = argument.trim_prefix("--shot=")
	var library: AnimationLibrary = _library()
	for index: int in ANIMATIONS.size():
		var x: float = (index - (ANIMATIONS.size() - 1) / 2.0) * SPACING
		for row: int in FIGURES.size():
			var z: float = (row - (FIGURES.size() - 1) / 2.0) * ROW_SPACING
			_stand(FIGURES[row], Vector3(x, 0.0, z), library, ANIMATIONS[index])
	for index: int in PROPS.size():
		var prop: Node3D = (load(PROPS[index]) as PackedScene).instantiate()
		prop.position = Vector3((ANIMATIONS.size() + 1) / 2.0 * SPACING, 0.0, index * 1.6 - 0.8)
		add_child(prop)
	_light_and_camera()
	if _shot != "":
		_save_picture()


func _library() -> AnimationLibrary:
	var source: Node = (load(LIBRARY) as PackedScene).instantiate()
	var player: AnimationPlayer = source.get_node("AnimationPlayer")
	var library: AnimationLibrary = player.get_animation_library(&"")
	source.free()
	return library


func _stand(scene: String, at: Vector3, library: AnimationLibrary, animation: String) -> void:
	var figure: Node3D = (load(scene) as PackedScene).instantiate()
	figure.position = at
	add_child(figure)
	var old: Node = figure.get_node_or_null("AnimationPlayer")
	if old != null:
		old.free()
	var player: AnimationPlayer = AnimationPlayer.new()
	figure.add_child(player)
	player.root_node = player.get_path_to(figure)
	player.add_animation_library(&"", library)
	player.play(animation)
	if _shot != "":
		player.seek(library.get_animation(animation).length * MOMENT, true)
		player.pause()
	_players.append(player)


func _light_and_camera() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(sun)
	var surroundings: WorldEnvironment = WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0.45, 0.45, 0.45)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color.WHITE
	surroundings.environment.ambient_light_energy = 0.6
	add_child(surroundings)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.5
	camera.position = Vector3(0.8, 9.0, 12.0)
	add_child(camera)
	camera.look_at(Vector3(0.8, 0.8, 0.0))


func _save_picture() -> void:
	for _frame: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot)
	get_tree().quit()
