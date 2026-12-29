class_name Location
extends Node3D
## A location: one plain room with the hero in it, seen by a fixed isometric camera [D14]. The
## scene is built in code.

const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")

## Half the floor's side, in metres.
const HALF_FLOOR: float = 6.0
const WALL_THICKNESS: float = 0.5
## The two walls furthest from the camera, and the two nearest to it, which must not hide the
## hero.
const FAR_WALL_HEIGHT: float = 1.5
const NEAR_WALL_HEIGHT: float = 0.5
const WALL_COLOR: Color = Color(0.3, 0.31, 0.33)
const BACKGROUND_COLOR: Color = Color(0.12, 0.13, 0.15)

## The camera, the combat prototype's [D75]. It is turned towards +X and +Z, so those walls are
## the near ones.
const CAMERA_PITCH: float = -50.0
const CAMERA_YAW: float = 45.0
const CAMERA_DISTANCE: float = 48.0
const CAMERA_FOV: float = 20.0

const MOVE_HINT: String = "Move: W A S D or left stick"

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

var hero: Hero
var camera: Camera3D


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_light()
	_build_camera()

	hero = Hero.new(HERO)
	hero.name = "Hero"
	hero.screen_yaw = camera.rotation.y
	add_child(hero)

	_build_text()


func _build_floor() -> void:
	var size: Vector3 = Vector3(HALF_FLOOR * 2.0, 0.5, HALF_FLOOR * 2.0)
	var mesh: MeshInstance3D = _add_block(
		"Floor", Vector3(0.0, -size.y / 2.0, 0.0), size, WALL_COLOR
	)
	var squares: Shader = Shader.new()
	squares.code = FLOOR_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = squares
	mesh.material_override = material


## Each wall stands just outside the floor, and is long enough to close the corners.
func _build_walls() -> void:
	var out: float = HALF_FLOOR + WALL_THICKNESS / 2.0
	var length: float = (HALF_FLOOR + WALL_THICKNESS) * 2.0
	_add_wall("WallMinusX", Vector2(-out, 0.0), Vector2(WALL_THICKNESS, length), FAR_WALL_HEIGHT)
	_add_wall("WallMinusZ", Vector2(0.0, -out), Vector2(length, WALL_THICKNESS), FAR_WALL_HEIGHT)
	_add_wall("WallPlusX", Vector2(out, 0.0), Vector2(WALL_THICKNESS, length), NEAR_WALL_HEIGHT)
	_add_wall("WallPlusZ", Vector2(0.0, out), Vector2(length, WALL_THICKNESS), NEAR_WALL_HEIGHT)


## A wall standing on the ground: where its middle is and how much ground it covers, as x and z.
func _add_wall(title: String, at: Vector2, ground: Vector2, height: float) -> void:
	_add_block(
		title, Vector3(at.x, height / 2.0, at.y), Vector3(ground.x, height, ground.y), WALL_COLOR
	)


## A solid box, returned as the mesh that shows it.
func _add_block(title: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = mesh
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.name = title
	body.position = at
	body.add_child(instance)
	body.add_child(collision)
	add_child(body)
	return instance


func _build_light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.62, 0.68)
	environment.ambient_light_energy = 0.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.rotation_degrees = Vector3(CAMERA_PITCH, CAMERA_YAW, 0.0)
	camera.fov = CAMERA_FOV
	# Looking at the middle of the floor.
	camera.position = camera.basis.z * CAMERA_DISTANCE
	add_child(camera)
	camera.make_current()


func _build_text() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var line: Label = Label.new()
	line.text = MOVE_HINT
	line.position = Vector2(16.0, 12.0)
	line.add_theme_color_override("font_color", Color.WHITE)
	line.add_theme_color_override("font_outline_color", Color.BLACK)
	line.add_theme_constant_override("outline_size", 6)
	layer.add_child(line)
