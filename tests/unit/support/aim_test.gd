extends GutTest
## For the tests of where the hero faces: a hero standing on nothing, seen by the location's
## camera.

const Play := preload("res://tests/unit/support/play.gd")
const LoadedDice := preload("res://tests/unit/support/loaded_dice.gd")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const NEAR: Vector3 = Vector3.ONE * 0.01

var hero: Hero
var dice: LoadedDice
var camera: FollowCamera


func before_each() -> void:
	camera = add_child_autofree(FollowCamera.new())
	camera.make_current()
	dice = LoadedDice.new()
	hero = Hero.new(HERO, dice)
	hero.screen_yaw = camera.rotation.y
	_prepare_hero()
	add_child_autofree(hero)
	camera.follow(hero)


func after_each() -> void:
	Play.let_go()
	await wait_physics_frames(1)


## What a test sets on the hero before it enters the tree.
func _prepare_hero() -> void:
	pass


func _target(at: Vector3) -> Node3D:
	var target: Enemy = add_child_autofree(Enemy.new(HUMANOID))
	target.position = at
	hero.targets.append(target)
	return target


## A way on the screen, as a way on the floor.
func _screen(way: Vector2) -> Vector3:
	return Vector3(way.x, 0.0, way.y).rotated(Vector3.UP, camera.rotation.y)


func _point_at(spot: Vector3) -> void:
	Play.mouse(camera.unproject_position(spot))


## The floor point under the cursor, wherever the view has moved to.
func _under_cursor() -> Vector3:
	var at: Vector2 = get_viewport().get_mouse_position()
	var floor_plane: Plane = Plane(Vector3.UP, 0.0)
	return floor_plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))


func _to(spot: Vector3) -> Vector3:
	return (spot - hero.position).normalized()


## The way the white block points.
func _front() -> Vector3:
	return -hero.global_basis.z
