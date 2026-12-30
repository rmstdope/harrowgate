extends GutTest
## An enemy that is struck: the flash, the health bar, falling, and standing again.

const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")

var enemy: Enemy


func before_each() -> void:
	enemy = add_child_autofree(HumanoidEnemy.new(HUMANOID))
	await wait_physics_frames(1)


func _strike(damage: int, from: Vector3 = Vector3(0.0, 0.0, 2.0)) -> void:
	enemy.struck(Hit.new(enemy.combatant, damage, true), from)


func _materials() -> Array[StandardMaterial3D]:
	var found: Array[StandardMaterial3D] = []
	for mesh: MeshInstance3D in enemy.body.find_children("*", "MeshInstance3D", true, false):
		# The weapon's trail is no solid thing.
		if mesh.mesh is PrimitiveMesh:
			found.append((mesh.mesh as PrimitiveMesh).material)
	return found


func _colors() -> Array[Color]:
	var colors: Array[Color] = []
	for material: StandardMaterial3D in _materials():
		colors.append(material.albedo_color)
	return colors


func test_it_has_the_humanoids_hit_points_and_armour_and_no_bar() -> void:
	assert_eq(enemy.combatant.hit_points, 8)
	assert_eq(enemy.combatant.armour, 1)
	assert_false(enemy.health_bar.visible)
	assert_false(enemy.is_beaten())


func test_damage_flashes_it_white_for_a_fifth_of_a_second() -> void:
	var before: Array[Color] = _colors()
	_strike(3)
	assert_eq(enemy.skin[0].albedo_color, Color.WHITE)
	await wait_seconds(0.3)
	assert_eq(_colors(), before)


func test_damage_shows_the_share_of_health_left() -> void:
	_strike(3)
	assert_true(enemy.health_bar.visible)
	assert_almost_eq(enemy.health_bar.share, 0.75, 0.001)
	assert_eq(enemy.health_bar.position, Vector3(0.0, 2.2, 0.0))


func test_a_hit_that_does_no_damage_changes_nothing() -> void:
	var before: Array[Color] = _colors()
	_strike(1)
	assert_eq(_colors(), before)
	assert_false(enemy.health_bar.visible)


func test_the_red_of_the_bar_shrinks_from_the_right() -> void:
	_strike(5)
	var fill: QuadMesh = enemy.health_bar.fill
	assert_almost_eq(fill.size.x, HealthBar.WIDTH / 2.0, 0.001)
	assert_almost_eq(fill.center_offset.x, -HealthBar.WIDTH / 4.0, 0.001)


func test_at_zero_it_falls_away_from_the_striker_at_once_out_of_the_fight() -> void:
	_strike(20, Vector3(0.0, 0.0, 2.0))
	assert_true(enemy.is_beaten())
	assert_false(enemy.health_bar.visible)
	assert_eq(enemy.collision_layer, 0, "the hero walks through it")
	await wait_seconds(0.37)
	var top: Vector3 = enemy.body.global_basis.y
	assert_lt(top.z, -0.9, "lying away from the striker")
	assert_almost_eq(top.x, 0.0, 0.01)
	assert_true(enemy.visible)


func test_it_falls_away_also_when_it_is_turned() -> void:
	enemy.rotation.y = deg_to_rad(225.0)
	_strike(20, Vector3(-2.0, 0.0, 0.0))
	await wait_seconds(0.37)
	assert_gt(enemy.body.global_basis.y.x, 0.9)


func test_it_fades_and_is_gone_eight_tenths_after_the_blow() -> void:
	_strike(20)
	await wait_seconds(0.6)
	assert_true(enemy.visible)
	assert_almost_eq(_materials()[0].albedo_color.a, 0.5, 0.15)
	await wait_seconds(0.3)
	assert_false(enemy.visible)


func test_standing_again_it_is_whole() -> void:
	var before: Array[Color] = _colors()
	_strike(20)
	await wait_seconds(0.9)
	enemy.stand_again()
	assert_false(enemy.is_beaten())
	assert_eq(enemy.combatant.hit_points, 8)
	assert_true(enemy.visible)
	assert_false(enemy.health_bar.visible)
	assert_eq(enemy.collision_layer, 1)
	assert_eq(enemy.body.basis, Basis.IDENTITY)
	assert_eq(_colors(), before)
	for material: StandardMaterial3D in _materials():
		assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED)
