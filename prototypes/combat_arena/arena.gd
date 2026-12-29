extends Node3D
## The grey-box combat arena [D51]: capsules on a floor, no art. The scene is built in code.
##
## Run it with `godot --path .`. Pass `-- --seed=N` to fix the dice, and
## `-- --shot=/some/file.png` to save a picture and quit; `--shot-after=N` sets after how many
## frames (20 unless given).

const CONTROLS: String = (
	"Move: WASD or left stick    Aim: mouse or right stick\n"
	+ "Attack: left mouse button, or X or right trigger\n"
	+ "Parry: right mouse button, or left shoulder    Dodge: space, or A\n"
	+ "Exert (hold): shift, or left trigger\n"
	+ "Start over: R, or Start"
)
const COMPANION_START: Vector3 = Vector3(2.0, 0.0, 2.0)

## Where a pack appears: up the screen from the hero, far enough to see it coming.
const PACK_OFFSET: Vector3 = Vector3(-7.0, 0.0, -7.0)
const PACK_SPREAD: float = 2.5
## Two-metre squares on the floor, so that movement and distance can be read.
const FLOOR_SHADER: String = """
shader_type spatial;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 square = floor(world.xz / 2.0);
	float odd = mod(square.x + square.y, 2.0);
	ALBEDO = mix(vec3(0.36, 0.38, 0.40), vec3(0.44, 0.46, 0.48), odd);
}
"""

var hero: ArenaHero
var companion: ArenaCompanion
var party: Node3D
var enemies: Node3D

var _camera: Camera3D
var _camera_offset: Vector3
var _roll_label: Label
var _hit_points_label: Label
var _respawn_left: float = 0.0
## Which of the packs in the tuning is in the arena.
var _pack: int = 0
var _dice: Dice


func _ready() -> void:
	ArenaInput.install()
	var rng_seed: int = int(_argument("seed", str(randi())))
	_dice = Dice.new(rng_seed)
	_build_world()
	_build_camera()

	enemies = Node3D.new()
	enemies.name = "Enemies"
	add_child(enemies)

	party = Node3D.new()
	party.name = "Party"
	add_child(party)

	hero = ArenaHero.new()
	hero.name = "Hero"
	hero.camera = _camera
	hero.died.connect(_on_hero_died)
	_join(hero)

	companion = ArenaCompanion.new()
	companion.name = "Companion"
	companion.hero = hero
	companion.position = COMPANION_START
	_join(companion)

	_build_hud()
	_spawn_pack()

	var shot: String = _argument("shot", "")
	if shot != "":
		_save_picture(shot)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		start_over_with_the_next_pack()
	var wanted: Vector3 = hero.global_position + _camera_offset
	var weight: float = 1.0 - exp(-ArenaTuning.CAMERA_FOLLOW * delta)
	_camera.global_position = _camera.global_position.lerp(wanted, weight)

	if enemies.get_child_count() == 0:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_spawn_pack()


func _spawn_pack() -> void:
	var humanoids: int = ArenaTuning.PACKS[_pack].x
	var size: int = humanoids + ArenaTuning.PACKS[_pack].y
	# Kept inside the walls, however near a corner the hero stands.
	var limit: float = ArenaTuning.ARENA_HALF_SIZE - PACK_SPREAD - 1.5
	var centre: Vector3 = hero.position + PACK_OFFSET
	centre.x = clampf(centre.x, -limit, limit)
	centre.z = clampf(centre.z, -limit, limit)
	for index: int in size:
		var enemy: ArenaEnemy = null
		if index < humanoids:
			enemy = ArenaEnemy.humanoid()
		else:
			enemy = ArenaEnemy.monster()
		enemy.party = party
		enemy.dice = _dice
		var angle: float = TAU * float(index) / float(size)
		# Placed before it enters the scene: a body that appears on top of another is flung away.
		enemy.position = centre + Vector3(cos(angle), 0.0, sin(angle)) * PACK_SPREAD
		enemies.add_child(enemy)
	_respawn_left = ArenaTuning.PACK_RESPAWN_DELAY


func _join(member: ArenaPartyMember) -> void:
	member.dice = _dice
	member.enemies = enemies
	member.party = party
	member.roll_reported.connect(_on_roll_reported)
	member.changed.connect(_show_party_state)
	party.add_child(member)


func _on_roll_reported(text: String) -> void:
	_roll_label.text = text


## Stands in for the return to the last rest point [D20]: when the hero is dead, the whole
## party is restored and the pack starts over.
func _on_hero_died() -> void:
	start_over()


## What the start-over button does: the party is restored and the next pack arrives.
func start_over_with_the_next_pack() -> void:
	_pack = (_pack + 1) % ArenaTuning.PACKS.size()
	start_over()


func start_over() -> void:
	for enemy: Node in enemies.get_children():
		enemy.queue_free()
	hero.position = Vector3.ZERO
	companion.position = COMPANION_START
	hero.restore()
	companion.restore()
	_respawn_left = ArenaTuning.PACK_RESPAWN_DELAY


func _show_party_state() -> void:
	var parts: PackedStringArray = []
	for child: Node in party.get_children():
		var member: ArenaPartyMember = child
		var line: String = (
			"%s: %d of %d hit points, weapon %d"
			% [member.title, member.hit_points, member.max_hit_points, member.durability]
		)
		if not member.conditions.is_empty():
			line += ", conditions: " + ", ".join(member.condition_names())
		parts.append(line)
	_hit_points_label.text = "\n".join(parts)


func _build_world() -> void:
	var size: float = ArenaTuning.ARENA_HALF_SIZE * 2.0
	var ground: MeshInstance3D = _add_block(
		Vector3(0.0, -0.25, 0.0), Vector3(size, 0.5, size), Color(0.42, 0.44, 0.46)
	)
	var squares: Shader = Shader.new()
	squares.code = FLOOR_SHADER
	var ground_material: ShaderMaterial = ShaderMaterial.new()
	ground_material.shader = squares
	ground.material_override = ground_material
	var edge: float = ArenaTuning.ARENA_HALF_SIZE
	var wall: Color = Color(0.3, 0.31, 0.33)
	_add_block(Vector3(0.0, 0.75, -edge), Vector3(size, 1.5, 0.5), wall)
	_add_block(Vector3(0.0, 0.75, edge), Vector3(size, 1.5, 0.5), wall)
	_add_block(Vector3(-edge, 0.75, 0.0), Vector3(0.5, 1.5, size), wall)
	_add_block(Vector3(edge, 0.75, 0.0), Vector3(0.5, 1.5, size), wall)
	# Pillars, so movement can be read against something.
	for spot: Vector2 in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8), Vector2(8, 8)]:
		_add_block(Vector3(spot.x, 1.5, spot.y), Vector3(1.5, 3.0, 1.5), Color(0.55, 0.52, 0.48))

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.12, 0.13, 0.15)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.62, 0.68)
	environment.ambient_light_energy = 0.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_block(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(instance)
	body.add_child(collision)
	add_child(body)
	body.position = at
	return instance


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.rotation_degrees = Vector3(ArenaTuning.CAMERA_PITCH, ArenaTuning.CAMERA_YAW, 0.0)
	_camera.fov = ArenaTuning.CAMERA_FOV
	add_child(_camera)
	_camera_offset = _camera.basis.z * ArenaTuning.CAMERA_DISTANCE
	_camera.position = _camera_offset
	_camera.make_current()


func _build_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var column: VBoxContainer = VBoxContainer.new()
	column.position = Vector2(16.0, 12.0)
	layer.add_child(column)
	_roll_label = _hud_label("Rolls are shown here.")
	_hit_points_label = _hud_label("")
	column.add_child(_hud_label(CONTROLS))
	column.add_child(_hit_points_label)
	column.add_child(_roll_label)
	_show_party_state()


func _hud_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label


## The value of `--name=value` after `--` on the command line, or the fallback.
func _argument(key: String, fallback: String) -> String:
	var prefix: String = "--%s=" % key
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.substr(prefix.length())
	return fallback


func _save_picture(path: String) -> void:
	for _frame: int in int(_argument("shot-after", "20")):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
