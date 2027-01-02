extends "res://tests/unit/support/defence_test.gd"
## The copies a dodge leaves behind a hero shown as a person, as played.

const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"


func test_a_hop_leaves_copies_of_the_person_where_and_as_it_was() -> void:
	Play.key(KEY_D, true)
	await wait_physics_frames(3)
	var skeleton: Skeleton3D = _skeleton(hero.figure)
	var foot: Vector3 = _bone(skeleton, "LeftFoot")
	var facing: Vector3 = hero.facing

	Play.space(true)
	await wait_physics_frames(1)

	var copy: Afterimage = _copies()[0]
	var left: Skeleton3D = copy.get_child(0) as Skeleton3D
	# One tick of walking apart at most.
	assert_lt(_bone(left, "LeftFoot").distance_to(foot), 0.3)
	assert_gt((-left.global_basis.z).normalized().dot(-facing), 0.9, "turned as the model is")
	var meshes: Array[Node] = left.find_children("*", "MeshInstance3D", true, false)
	var skins: Array[Node] = skeleton.find_children("*", "MeshInstance3D", true, false)
	var blade: MeshInstance3D = hero.weapon.blade
	assert_true(blade in skins, "the weapon is in the hand")
	assert_eq(meshes.size(), skins.size() - 1)
	for mesh: MeshInstance3D in meshes:
		assert_ne(mesh.mesh, blade.mesh)
		assert_eq(mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func test_a_copy_left_in_the_slide_is_as_low_as_the_hero_was() -> void:
	await wait_physics_frames(3)
	var stood: float = _bone(_skeleton(hero.figure), "Hips").y
	Play.space(true)
	await wait_physics_frames(14)

	var copies: Array[Afterimage] = _copies()
	assert_gt(copies.size(), 1)
	var left: Skeleton3D = copies[-1].get_child(0) as Skeleton3D
	assert_lt(_bone(left, "Hips").y, stood - 0.2)
	assert_almost_eq(minf(_bone(left, "LeftFoot").y, _bone(left, "RightFoot").y), 0.1, 0.08)


func test_its_copies_are_gone_as_the_plain_shape_s_are() -> void:
	Play.space(true)
	await wait_physics_frames(2)
	assert_eq(_copies().size(), 1)
	await wait_seconds(0.8)
	assert_eq(_copies().size(), 0)


func test_a_copy_glows_within_a_centimetre_of_its_surface_and_fades() -> void:
	Play.space(true)
	await wait_physics_frames(2)
	var mesh: MeshInstance3D = _skins(_copies()[0])[0]
	var depth: ShaderMaterial = mesh.material_override
	var glow: ShaderMaterial = depth.next_pass
	var scaled: float = mesh.global_basis.get_scale().x
	for pass_of: ShaderMaterial in [depth, glow]:
		assert_almost_eq(pass_of.get_shader_parameter("inset") * scaled, Afterimage.INSET, 0.0001)
	# Only the nearest side shows: the first pass writes the depth, the second does not.
	assert_string_contains(depth.shader.code, "depth_draw_always")
	assert_string_contains(glow.shader.code, "depth_draw_never")
	var whole: float = glow.get_shader_parameter("solid")
	await wait_seconds(0.15)
	assert_lt(glow.get_shader_parameter("solid"), whole - 0.2)


func test_of_overlapping_copies_the_nearer_is_drawn_over_the_farther() -> void:
	# Walking down the screen is towards the viewer.
	for way: Key in [KEY_S, KEY_W]:
		Play.key(way, true)
		await wait_physics_frames(3)
		Play.space(true)
		await wait_physics_frames(14)
		Play.space(false)
		var copies: Array[Afterimage] = _copies()
		assert_gt(copies.size(), 2)
		var priorities: Array[int] = []
		for copy: Afterimage in copies:
			var depth: ShaderMaterial = _skins(copy)[0].material_override
			assert_eq(depth.next_pass.render_priority, depth.render_priority + 1)
			assert_gt(depth.render_priority, 0, "after other see-through things")
			priorities.append(depth.render_priority)
		var nearer_later: Array[int] = priorities.duplicate()
		nearer_later.sort()
		if way == KEY_W:
			nearer_later.reverse()
		assert_eq(priorities, nearer_later, "towards the viewer" if way == KEY_S else "away")
		Play.key(way, false)
		await wait_seconds(0.8)


func test_a_stopped_hop_leaves_one_copy_of_the_person() -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = -hero.facing * (Hero.RADIUS + 0.1) + Vector3.UP
	wall.rotation.y = atan2(hero.facing.x, hero.facing.z)
	add_child_autofree(wall)

	Play.space(true)
	await wait_physics_frames(10)

	assert_eq(_copies().size(), 1)


func _copies() -> Array[Afterimage]:
	var copies: Array[Afterimage] = []
	copies.assign(get_children().filter(func(n: Node) -> bool: return n is Afterimage))
	return copies


func _skins(copy: Afterimage) -> Array[Node]:
	return copy.find_children("*", "MeshInstance3D", true, false)


func _skeleton(figure: PersonFigure) -> Skeleton3D:
	return figure.find_child("GeneralSkeleton", true, false) as Skeleton3D


func _bone(skeleton: Skeleton3D, bone: String) -> Vector3:
	return (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	)


func _prepare_hero() -> void:
	hero.shown_as = PERSON
	hero.studio_folder = CHOSEN
