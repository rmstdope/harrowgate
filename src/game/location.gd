class_name Location
extends Node3D
## A location: one plain room with the hero, a listed prop and a person who takes no part in the
## fight, seen by a fixed isometric camera that follows the hero [D14]. The scene is built in code.

const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const MONSTER: CombatantDefinition = preload("res://data/combatants/placeholder_monster.tres")

## Half the floor's side, in metres.
const HALF_FLOOR: float = 18.0
const WALL_THICKNESS: float = 0.5
## The floor's collision layer. The hero's height is locked, so it need not stand on anything, and
## it must not collide with the floor: the physics reports the floor underfoot as a hit far from
## the middle, which would use up a slide along a wall.
const FLOOR_LAYER: int = 2
## The two walls furthest from the camera, and the two nearest to it, which must not hide the
## hero.
const FAR_WALL_HEIGHT: float = 1.5
const NEAR_WALL_HEIGHT: float = 0.5
## Low enough that next to nothing of the hero is hidden right behind one.
const BLOCK_HEIGHT: float = 0.5
## Each block's centre and the ground it covers, in metres, both as x and z.
const BLOCKS: Dictionary[Vector2, Vector2] = {
	Vector2(-4.0, -7.0): Vector2(1.6, 1.6),
	Vector2(7.0, -6.0): Vector2(3.2, 1.2),
	Vector2(-9.0, 3.0): Vector2(1.0, 1.0),
	Vector2(8.0, 8.0): Vector2(1.2, 4.0),
	Vector2(1.0, -13.0): Vector2(4.0, 1.2),
	Vector2(13.0, 1.0): Vector2(2.6, 2.6),
	Vector2(-13.0, -9.0): Vector2(1.0, 1.0),
	Vector2(3.0, 12.0): Vector2(2.4, 1.2),
}
## The listed prop in the room, and where it stands, as x and z: straight up the screen from the
## hero's start.
const PROP_ID: StringName = &"placeholder_barrel"
const PROP_AT: Vector2 = Vector2(-2.5, -2.5)
## The listed person who walks a round of their own, to the left of the barrel.
const BYSTANDER_ID: StringName = &"placeholder_person"
## The listed meshes the fighters are shown as, each a plain shape until one is chosen.
const HERO_MESH: StringName = &"placeholder_mage"
const HUMANOID_MESH: StringName = &"placeholder_scout"
const MONSTER_MESH: StringName = &"placeholder_brute"
## The listed meshes of the weapons in their hands, each the plain blade until one is chosen.
const HERO_WEAPON_MESH: StringName = &"placeholder_hero_weapon"
const HUMANOID_WEAPON_MESH: StringName = &"placeholder_humanoid_weapon"
## Where the humanoid enemy and the monster stand, as x and z.
const HUMANOID_AT: Vector2 = Vector2(9.0, -4.0)
const MONSTER_AT: Vector2 = Vector2(-7.0, 8.0)
## Seconds after the last one is beaten before new ones stand in their places, and how far the
## hero must then be from each place, in metres.
const RETURN_AFTER: float = 1.5
const RETURN_CLEARANCE: float = 3.0
## Seconds after the blow that beats the hero before the fight starts over, which stands in until
## dying is designed.
const START_OVER_AFTER: float = 2.0
const WALL_COLOR: Color = Color(0.3, 0.31, 0.33)
const BLOCK_COLOR: Color = Color(0.43, 0.4, 0.36)
const BACKGROUND_COLOR: Color = Color(0.12, 0.13, 0.15)

const MOVE_HINT: String = "Move: W A S D or left stick"
const AIM_HINT: String = "Aim: mouse or right stick (let go of the stick to lock on)"
const ATTACK_HINT: String = "Attack: left mouse button, X or right trigger (hold to keep attacking)"
const PARRY_HINT: String = (
	"Parry: right mouse button or left shoulder button"
	+ " (hold; stops hits from the front, but not a marked blow)"
)
const DODGE_HINT: String = "Dodge: space bar or A (just before the blow lands)"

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
var camera: FollowCamera
var enemies: Array[WalkingEnemy] = []
var health: HeroHealth
var bystander: Bystander

## The ground the enemies walk round: the blocks, the prop and the bystander.
var _solid: Dictionary[Vector2, Vector2] = BLOCKS.duplicate()

## Where the bystander is among [member _solid].
var _bystander_at: Vector2 = Vector2.INF

## Seconds since the last enemy was beaten.
var _all_beaten_for: float = 0.0
## Seconds since the hero was beaten.
var _hero_beaten_for: float = 0.0


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_blocks()
	_build_prop()
	_build_light()
	_build_camera()
	_build_bystander()

	hero = Hero.new(HERO, Dice.new(randi()))
	hero.name = "Hero"
	hero.shown_as = HERO_MESH
	hero.weapon_shown_as = HERO_WEAPON_MESH
	hero.screen_yaw = camera.rotation.y
	add_child(hero)
	camera.follow(hero)
	_build_enemies()

	_build_text()


## The room's enemies stand again, all together, once all are beaten, and the hero is made whole
## with them. A beaten hero starts the whole fight over.
func _physics_process(delta: float) -> void:
	_track_bystander()
	if hero.is_beaten():
		_hero_beaten_for += delta
		if _hero_beaten_for >= START_OVER_AFTER:
			_start_over()
		return
	if not enemies.all(func(enemy: Enemy) -> bool: return enemy.is_beaten()):
		_all_beaten_for = 0.0
		return
	_all_beaten_for += delta
	if _all_beaten_for < RETURN_AFTER or not enemies.all(_is_clear_of_hero):
		return
	for enemy: WalkingEnemy in enemies:
		enemy.stand_again()
	hero.restore()


func _start_over() -> void:
	_hero_beaten_for = 0.0
	_all_beaten_for = 0.0
	for enemy: WalkingEnemy in enemies:
		enemy.stand_again()
	hero.start_over(Vector3.ZERO)
	camera.follow(hero)


func _is_clear_of_hero(enemy: WalkingEnemy) -> bool:
	return hero.position.distance_to(enemy.home) >= RETURN_CLEARANCE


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
	(mesh.get_parent() as StaticBody3D).collision_layer = FLOOR_LAYER


## Each wall stands just outside the floor, and is long enough to close the corners.
func _build_walls() -> void:
	var out: float = HALF_FLOOR + WALL_THICKNESS / 2.0
	var length: float = (HALF_FLOOR + WALL_THICKNESS) * 2.0
	_add_wall("WallMinusX", Vector2(-out, 0.0), Vector2(WALL_THICKNESS, length), FAR_WALL_HEIGHT)
	_add_wall("WallMinusZ", Vector2(0.0, -out), Vector2(length, WALL_THICKNESS), FAR_WALL_HEIGHT)
	_add_wall("WallPlusX", Vector2(out, 0.0), Vector2(WALL_THICKNESS, length), NEAR_WALL_HEIGHT)
	_add_wall("WallPlusZ", Vector2(0.0, out), Vector2(length, WALL_THICKNESS), NEAR_WALL_HEIGHT)


func _build_blocks() -> void:
	var number: int = 0
	for at: Vector2 in BLOCKS:
		number += 1
		_add_standing("Block%d" % number, at, BLOCKS[at], BLOCK_HEIGHT, BLOCK_COLOR)


func _build_prop() -> void:
	var prop: Prop = Prop.new(PROP_ID)
	prop.name = "Prop"
	prop.position = Vector3(PROP_AT.x, 0.0, PROP_AT.y)
	add_child(prop)
	_solid[PROP_AT] = prop.footprint


func _build_bystander() -> void:
	bystander = Bystander.new(BYSTANDER_ID)
	bystander.name = "Bystander"
	bystander.screen_yaw = camera.rotation.y
	add_child(bystander)
	_track_bystander()


## They move, so where the enemies are to walk round is kept up with them.
func _track_bystander() -> void:
	_solid.erase(_bystander_at)
	_bystander_at = Vector2(bystander.position.x, bystander.position.z)
	_solid[_bystander_at] = Vector2.ONE * Hero.RADIUS * 2.0


func _build_enemies() -> void:
	var humanoid: HumanoidEnemy = HumanoidEnemy.new(HUMANOID)
	humanoid.weapon_shown_as = HUMANOID_WEAPON_MESH
	humanoid.show_as(HUMANOID_MESH)
	_add_enemy(humanoid, HUMANOID_AT)
	var monster: Monster = Monster.new(MONSTER)
	monster.show_as(MONSTER_MESH)
	monster.mark.floor_half = HALF_FLOOR
	_add_enemy(monster, MONSTER_AT)


func _add_enemy(enemy: WalkingEnemy, at: Vector2) -> void:
	enemy.name = "Enemy%d" % (enemies.size() + 1)
	enemy.prey = hero
	enemy.dice = Dice.new(randi())
	enemy.blocks = _solid
	# Facing down the screen.
	enemy.settle(Vector3(at.x, 0.0, at.y), camera.rotation.y + PI)
	add_child(enemy)
	enemies.append(enemy)
	hero.targets.append(enemy)


func _add_wall(title: String, at: Vector2, ground: Vector2, height: float) -> void:
	_add_standing(title, at, ground, height, WALL_COLOR)


## A box standing on the ground: where its middle is and how much ground it covers, as x and z.
func _add_standing(
	title: String, at: Vector2, ground: Vector2, height: float, color: Color
) -> void:
	_add_block(title, Vector3(at.x, height / 2.0, at.y), Vector3(ground.x, height, ground.y), color)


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
	camera = FollowCamera.new()
	add_child(camera)
	camera.make_current()


func _build_text() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var line: Label = Label.new()
	line.text = "\n".join([MOVE_HINT, AIM_HINT, ATTACK_HINT, PARRY_HINT, DODGE_HINT])
	line.position = Vector2(16.0, 12.0)
	line.add_theme_color_override("font_color", Color.WHITE)
	line.add_theme_color_override("font_outline_color", Color.BLACK)
	line.add_theme_constant_override("outline_size", 6)
	layer.add_child(line)
	health = HeroHealth.new()
	health.hero = hero
	health.refresh(hero.combatant, 0.0)
	layer.add_child(health)
	var wear: HeroWear = HeroWear.new()
	wear.hero = hero
	wear.refresh(hero.combatant.weapon, hero.since_worn_out)
	layer.add_child(wear)
