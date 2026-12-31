extends Node3D
## Pipeline proving, step 8: the generated assets seen from where the game is played.
##
## A plain room under the game's own camera [D14], with the two generated humanoids standing and
## walking, the props against the walls and the monster. Run it with
## `godot --path . --resolution 1920x1080 prototypes/asset_trial/game_distance.tscn`. After `--`
## it takes:
##
## - `--shot=<png>` saves a picture and quits; the animations are then held at one moment.
## - `--texture=<n>` shrinks every asset's colour texture to n by n first.
## - `--meshes=half` uses the copies with half the triangles (see `HALVES`).
## - `--look=contrast|rim|outline` tries one treatment of the look; `plain` is the default.
## - `--floor=dark` gives the room a dark floor, the hardest ground for these dark figures.
## - `--layout=detail` or `--layout=generated` stands a cleaned mesh, or the mesh as it was
##   generated (about 200,000 triangles), in a row of three, to see what a normal map could add.
## - `--layout=remade` stands the assets whose colours come from the picture [D96]: the first
##   guard and barrel on the left, and on the right the clay-styled ones, made to the budget of
##   D94. `--meshes=half` halves only the left pair.
## - `--layout=twelve` stands the twelve humanoids of proving step 3, a kind of body in each
##   column and a seed in each row, all playing `--animation=<name>` (`Walk` if not given).
## - `--layout=props` stands the six props of proving step 5 in two rows, the far row turned
##   half way round to show the other side, with one humanoid beside them for size.
## - `--crowd=<n>` adds n more humanoids, all animating.
## - `--lod=0` turns off Godot's automatic use of a mesh's lighter copies; 1 is Godot's default.
## - `--measure` prints the draw calls and the frame time, with the frame rate uncapped.

const LIBRARY: String = "res://assets/animation/ual1_standard.glb"
const WARRIOR: String = "res://assets/trial/rigged/humanoid_warrior.glb"
const GUARD: String = "res://assets/trial/guard/rigged.glb"
const CHEST: String = "res://assets/trial/clean/prop_chest.glb"
const BARREL: String = "res://assets/trial/barrel/clean.glb"
const BEAST: String = "res://assets/trial/clean/monster_beast.glb"
const STYLE_GUARD: String = "res://assets/trial/style_guard/rigged.glb"
const STYLE_BARREL: String = "res://assets/trial/style_barrel/clean.glb"
const TWELVE: String = "res://assets/trial/humanoids/%s_%d/rigged.glb"
const TWELVE_BODIES: Array[String] = ["plain", "robed", "bulky", "slight"]
const TWELVE_SEEDS: Array[int] = [61, 62, 63]
const PROP: String = "res://assets/trial/props/%s/clean.glb"
const PROPS: Array[String] = [
	"barrel_71", "door_71", "table_71", "chest_71", "chest_72", "torch_72"
]
## Scratch copies with half the triangles, made with Blender's decimate modifier. The folder is
## ignored by git; `docs/prototypes/asset-pipeline-proving.md` says how they were made.
const HALVES: Dictionary[String, String] = {
	WARRIOR: "res://assets/trial/solid/game_distance/warrior_half.glb",
	GUARD: "res://assets/trial/solid/game_distance/guard_half.glb",
	CHEST: "res://assets/trial/solid/game_distance/chest_half.glb",
	BARREL: "res://assets/trial/solid/game_distance/barrel_half.glb",
	BEAST: "res://assets/trial/solid/game_distance/beast_half.glb",
}
## The detail row: the cleaned mesh, the generated mesh it was made from, its height in metres
## and the turn that the clean-up gave it, in degrees.
const DETAIL_ROW: Array[Array] = [
	[
		"res://assets/trial/clean/humanoid_warrior.glb",
		"res://assets/trial/mesh/humanoid_warrior.glb",
		1.8,
		0.0
	],
	[CHEST, "res://assets/trial/mesh/prop_chest.glb", 0.7, 0.0],
	[BEAST, "res://assets/trial/mesh/monster_beast.glb", 1.4, -90.0],
]

## The game's camera, as `src/game/follow_camera.gd` and the combat arena's tuning have it.
const CAMERA_PITCH: float = -50.0
const CAMERA_YAW: float = 45.0
const CAMERA_DISTANCE: float = 48.0
const CAMERA_FOV: float = 20.0

const ROOM_HALF_SIZE: float = 7.0
const WALL_HEIGHT: float = 3.0
const FLOOR_COLOR: Color = Color(0.42, 0.44, 0.46)
const DARK_FLOOR_COLOR: Color = Color(0.17, 0.16, 0.15)
const WALL_COLOR: Color = Color(0.3, 0.31, 0.33)
const BACKGROUND_COLOR: Color = Color(0.12, 0.13, 0.15)
const HUMANOID_HEIGHT: float = 1.8
## Where in each animation a picture is taken, as a share of its length.
const MOMENT: float = 0.45
const OUTLINE_WIDTH: float = 0.025
const CROWD_SPACING: float = 1.4
const CROWD_COLUMNS: int = 6
const WARM_UP_FRAMES: int = 90
const MEASURED_FRAMES: int = 300

var _shot: String = ""
var _texture_size: int = 0
var _meshes: String = ""
var _look: String = "plain"
var _layout: String = "room"
var _animation: String = "Walk"
var _floor: String = ""
var _crowd: int = 0
var _measure: bool = false
var _lod: float = 1.0
var _library: AnimationLibrary
var _camera: Camera3D
var _sun: DirectionalLight3D
var _environment: Environment
var _outline: StandardMaterial3D
var _treated: Dictionary[Material, bool] = {}


func _ready() -> void:
	_read_arguments()
	get_viewport().mesh_lod_threshold = _lod
	_library = _load_library()
	_build_room()
	_build_light()
	_build_camera()
	if _layout == "room":
		_furnish()
	elif _layout == "remade":
		_furnish_remade()
	elif _layout == "twelve":
		_furnish_twelve()
	elif _layout == "props":
		_furnish_props()
	else:
		_stand_detail_row(_layout == "generated")
	_add_crowd()
	# The window has its size only after its first frames.
	for _frame: int in 3:
		await get_tree().process_frame
	_report_sizes()
	if _measure:
		await _report_cost()
	if _shot != "":
		await _save_picture()


func _read_arguments() -> void:
	_shot = _argument("shot", "")
	_texture_size = int(_argument("texture", "0"))
	_meshes = _argument("meshes", "")
	_look = _argument("look", "plain")
	_layout = _argument("layout", "room")
	_animation = _argument("animation", "Walk")
	_floor = _argument("floor", "")
	_crowd = int(_argument("crowd", "0"))
	_measure = OS.get_cmdline_user_args().has("--measure")
	_lod = float(_argument("lod", "1.0"))


## The value of `--name=value` after `--` on the command line, or the fallback.
func _argument(key: String, fallback: String) -> String:
	var prefix: String = "--%s=" % key
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return fallback


func _load_library() -> AnimationLibrary:
	var source: Node = (load(LIBRARY) as PackedScene).instantiate()
	var player: AnimationPlayer = source.get_node("AnimationPlayer")
	var library: AnimationLibrary = player.get_animation_library(&"")
	source.free()
	return library


## A point on the ground, given as metres to the right of and away from the middle of the picture.
func _spot(right: float, away: float) -> Vector3:
	var across: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(CAMERA_YAW))
	var back: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(CAMERA_YAW))
	return across * right + back * away


## The turn, in degrees, of something that faces the camera, plus [param aside] to its left.
func _facing(aside: float = 0.0) -> float:
	return CAMERA_YAW + aside


func _furnish() -> void:
	_add_humanoid(WARRIOR, _spot(-1.6, 0.0), _facing(), "Idle")
	_add_humanoid(GUARD, _spot(1.6, 0.6), _facing(-20.0), "Idle")
	_add_humanoid(WARRIOR, _spot(-4.5, -3.0), _facing(80.0), "Walk")
	_add_humanoid(GUARD, _spot(4.5, -2.5), _facing(-80.0), "Walk")
	_add_asset(BEAST, _spot(0.0, 3.6), _facing(25.0))
	var edge: float = ROOM_HALF_SIZE - 0.7
	_add_asset(CHEST, Vector3(-edge, 0.0, 1.5), 90.0)
	_add_asset(CHEST, _spot(3.4, 2.6), _facing(-30.0))
	_add_asset(BARREL, Vector3(-1.0, 0.0, -edge), 0.0)
	_add_asset(BARREL, Vector3(0.1, 0.0, -edge - 0.1), 40.0)
	_add_asset(BARREL, Vector3(-edge, 0.0, -edge), 0.0)
	_add_asset(BARREL, _spot(-3.6, 2.4), 0.0)


## The first guard and barrel on the left and the clay-styled pair on the right, each guard once
## standing and once walking.
func _furnish_remade() -> void:
	_add_humanoid(GUARD, _spot(-2.4, 0.0), _facing(), "Idle")
	_add_humanoid(GUARD, _spot(-4.6, -2.6), _facing(80.0), "Walk")
	_add_asset(BARREL, _spot(-1.0, 0.4), 0.0)
	_add_asset(BARREL, _spot(-3.4, 3.2), 120.0)
	_add_humanoid(STYLE_GUARD, _spot(2.4, 0.0), _facing(), "Idle")
	_add_humanoid(STYLE_GUARD, _spot(4.6, -2.6), _facing(-80.0), "Walk")
	_add_asset(STYLE_BARREL, _spot(1.0, 0.4), 0.0)
	_add_asset(STYLE_BARREL, _spot(3.4, 3.2), 120.0)


## The twelve humanoids of proving step 3: a kind of body in each column, a seed in each row.
func _furnish_twelve() -> void:
	for column: int in TWELVE_BODIES.size():
		for row: int in TWELVE_SEEDS.size():
			var scene: String = TWELVE % [TWELVE_BODIES[column], TWELVE_SEEDS[row]]
			var at: Vector3 = _spot((column - 1.5) * 2.2, (1 - row) * 2.6)
			_add_humanoid(scene, at, _facing(-30.0), _animation)


## The props of proving step 5: the near row faces the camera, the far row shows the other side.
func _furnish_props() -> void:
	for column: int in PROPS.size():
		var right: float = (column - 2.5) * 2.0
		_add_asset(PROP % PROPS[column], _spot(right, -1.4), _facing(-30.0))
		_add_asset(PROP % PROPS[column], _spot(right, 2.2), _facing(150.0))
	_add_humanoid(TWELVE % ["plain", 61], _spot(-6.2, 0.4), _facing(), "Idle")


func _add_asset(scene: String, at: Vector3, turn: float) -> Node3D:
	var path: String = HALVES[scene] if _meshes == "half" and HALVES.has(scene) else scene
	if not ResourceLoader.exists(path):
		push_error("%s is missing: halved copies are not kept in git (proving step 8)." % path)
		get_tree().quit(1)
		return Node3D.new()
	var asset: Node3D = (load(path) as PackedScene).instantiate()
	asset.position = at
	asset.rotation_degrees.y = turn
	add_child(asset)
	_treat(asset)
	return asset


func _add_humanoid(scene: String, at: Vector3, turn: float, animation: String) -> void:
	var figure: Node3D = _add_asset(scene, at, turn)
	var old: Node = figure.get_node_or_null("AnimationPlayer")
	if old != null:
		old.free()
	var player: AnimationPlayer = AnimationPlayer.new()
	figure.add_child(player)
	player.root_node = player.get_path_to(figure)
	player.add_animation_library(&"", _library)
	player.play(animation)
	if _shot != "" and not _measure:
		player.seek(_library.get_animation(animation).length * MOMENT, true)
		player.pause()
	else:
		# Out of step with each other, as a crowd would be.
		player.seek(fmod(at.x * 0.37 + at.z * 0.61 + 10.0, 1.0), true)


## Three subjects side by side, each as its cleaned mesh or as the mesh it was generated as.
func _stand_detail_row(generated: bool) -> void:
	for index: int in DETAIL_ROW.size():
		var row: Array = DETAIL_ROW[index]
		var at: Vector3 = _spot((index - 1) * 2.4, 0.0)
		if not generated:
			_add_asset(row[0], at, _facing())
			continue
		var holder: Node3D = Node3D.new()
		holder.position = at
		holder.rotation_degrees.y = _facing()
		add_child(holder)
		var turned: Node3D = Node3D.new()
		turned.rotation_degrees.y = row[3]
		holder.add_child(turned)
		var asset: Node3D = (load(row[1]) as PackedScene).instantiate()
		turned.add_child(asset)
		_treat(asset)
		# The clean-up's own last steps: scale to the height, then stand on the ground.
		var box: AABB = _bounds(asset, Transform3D.IDENTITY)
		var height: float = row[2]
		asset.scale = Vector3.ONE * (height / box.size.y)
		var middle: Vector3 = box.get_center() * asset.scale.x
		asset.position = Vector3(-middle.x, -box.position.y * asset.scale.x, -middle.z)


## The box around every mesh under [param node], in the space of the node that [param within]
## starts from.
func _bounds(node: Node, within: Transform3D) -> AABB:
	var box: AABB = AABB()
	var here: Transform3D = within
	if node is Node3D:
		here = within * (node as Node3D).transform
	if node is MeshInstance3D:
		box = here * (node as MeshInstance3D).get_aabb()
	for child: Node in node.get_children():
		var inner: AABB = _bounds(child, here)
		if inner.size != Vector3.ZERO:
			box = inner if box.size == Vector3.ZERO else box.merge(inner)
	return box


func _add_crowd() -> void:
	for index: int in _crowd:
		@warning_ignore("integer_division")
		var row: int = index / CROWD_COLUMNS
		var column: int = index % CROWD_COLUMNS
		var right: float = (column - (CROWD_COLUMNS - 1) / 2.0) * CROWD_SPACING
		var at: Vector3 = _spot(right, -1.2 - row * CROWD_SPACING)
		var scene: String = WARRIOR if index % 2 == 0 else GUARD
		var animation: String = "Walk" if (row + column) % 2 == 0 else "Idle"
		_add_humanoid(scene, at, _facing(), animation)


## Applies the chosen texture size and look to every mesh under [param asset].
func _treat(asset: Node) -> void:
	for node: Node in asset.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		if _look == "outline":
			instance.material_overlay = _outline_material()
		for surface: int in instance.mesh.get_surface_count():
			var material: StandardMaterial3D = (
				instance.mesh.surface_get_material(surface) as StandardMaterial3D
			)
			if material == null or _treated.has(material):
				continue
			_treated[material] = true
			if _texture_size > 0 and material.albedo_texture != null:
				material.albedo_texture = _shrunk(material.albedo_texture)
			if _look == "rim":
				material.rim_enabled = true
				material.rim = 1.0
				material.rim_tint = 0.3


func _shrunk(texture: Texture2D) -> Texture2D:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.resize(_texture_size, _texture_size, Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A dark shell a little larger than the mesh, of which only the inside is drawn.
func _outline_material() -> StandardMaterial3D:
	if _outline == null:
		_outline = StandardMaterial3D.new()
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.albedo_color = Color(0.03, 0.03, 0.04)
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline.grow = true
		_outline.grow_amount = OUTLINE_WIDTH
	return _outline


func _build_room() -> void:
	var size: float = ROOM_HALF_SIZE * 2.0
	var ground: Color = DARK_FLOOR_COLOR if _floor == "dark" else FLOOR_COLOR
	_add_block(Vector3(0.0, -0.25, 0.0), Vector3(size, 0.5, size), ground)
	# Only the two far walls, as the near ones would hide the room from this camera.
	var middle: float = WALL_HEIGHT / 2.0
	_add_block(Vector3(0.0, middle, -ROOM_HALF_SIZE), Vector3(size, WALL_HEIGHT, 0.5), WALL_COLOR)
	_add_block(Vector3(-ROOM_HALF_SIZE, middle, 0.0), Vector3(0.5, WALL_HEIGHT, size), WALL_COLOR)


func _add_block(at: Vector3, size: Vector3, color: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)


## The combat arena's light, or a stronger sun over a dimmer, colder room for `--look=contrast`.
func _build_light() -> void:
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	_sun.shadow_enabled = true
	add_child(_sun)
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = BACKGROUND_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.6, 0.62, 0.68)
	_environment.ambient_light_energy = 0.6
	if _look == "contrast":
		_sun.light_energy = 1.8
		_sun.light_color = Color(1.0, 0.93, 0.82)
		_environment.ambient_light_color = Color(0.45, 0.52, 0.7)
		_environment.ambient_light_energy = 0.35
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.rotation_degrees = Vector3(CAMERA_PITCH, CAMERA_YAW, 0.0)
	_camera.fov = CAMERA_FOV
	add_child(_camera)
	_camera.position = _camera.basis.z * CAMERA_DISTANCE
	_camera.make_current()


## Prints how tall a humanoid is in the picture, in the middle and at the near and far walls.
func _report_sizes() -> void:
	var window: Vector2i = get_window().size
	# The project stretches the 2D layer, and the camera answers in that layer's units.
	var pixels: float = window.y / get_viewport().get_visible_rect().size.y
	print("Picture: %d x %d" % [window.x, window.y])
	for away: float in [-ROOM_HALF_SIZE, 0.0, ROOM_HALF_SIZE]:
		var feet: Vector3 = _spot(0.0, away)
		var head: Vector3 = feet + Vector3.UP * HUMANOID_HEIGHT
		var tall: float = _camera.unproject_position(feet).y - _camera.unproject_position(head).y
		print(
			(
				"A %.1f m humanoid %+.0f m away is %.1f pixels tall"
				% [HUMANOID_HEIGHT, away, tall * pixels]
			)
		)
	var one: Vector2 = _camera.unproject_position(_spot(1.0, 0.0))
	var none: Vector2 = _camera.unproject_position(Vector3.ZERO)
	print("One metre across the middle is %.1f pixels" % ((one.x - none.x) * pixels))


## Prints the draw calls, the triangles and the frame time, with nothing holding the rate down.
func _report_cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for _frame: int in WARM_UP_FRAMES:
		await get_tree().process_frame
	var started: int = Time.get_ticks_usec()
	for _frame: int in MEASURED_FRAMES:
		await get_tree().process_frame
	var frame: float = (Time.get_ticks_usec() - started) / 1000.0 / MEASURED_FRAMES
	await RenderingServer.frame_post_draw
	var calls: int = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
	)
	var triangles: int = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
	)
	print("Humanoids: %d" % (_crowd + _humanoids_of_the_layout()))
	print("Draw calls: %d, triangles drawn: %d" % [calls, triangles])
	print("Frame time: %.2f ms (%.0f frames a second)" % [frame, 1000.0 / frame])
	if _shot == "":
		get_tree().quit()


func _humanoids_of_the_layout() -> int:
	if _layout == "props":
		return 1
	if _layout == "twelve":
		return TWELVE_BODIES.size() * TWELVE_SEEDS.size()
	return 4 if _layout in ["room", "remade"] else 0


func _save_picture() -> void:
	for _frame: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot)
	get_tree().quit()
