extends GutTest
## A rigged humanoid shown in the game with the shared movements [hg-6rp.3].

## A trial humanoid with the shared bone map, standing in for one made in the studio.
const RIGGED := "res://assets/trial/humanoids/plain_61/rigged.glb"
## A mesh with no skeleton.
const BARREL := "res://assets/studio/meshes/placeholder-barrel.glb"
const SPEED: float = 1.5
const STEP: float = 1.0 / 60.0


func test_it_stands_as_tall_as_asked_with_its_feet_on_the_floor() -> void:
	var figure: PersonFigure = _figure()

	var bounds: AABB = StudioModel.bounds(figure)

	assert_almost_eq(bounds.size.y, 1.8, 0.001)
	assert_almost_eq(bounds.position.y, 0.0, 0.001)


func test_the_soles_are_on_the_floor_standing_and_walking() -> void:
	for path: String in _people():
		var figure: PersonFigure = _figure(path)
		for walking: bool in [false, true]:
			if walking:
				figure.walk(SPEED)
			figure.player.advance(1.0)
			for step: int in 20:
				figure.player.advance(0.07)
				assert_almost_eq(
					_lowest(figure), 0.0, 0.01, "%s, walking %s, step %d" % [path, walking, step]
				)


func test_what_cannot_be_shown_or_cannot_move_gives_nothing() -> void:
	assert_null(PersonFigure.create("res://assets/no_such.glb", 1.8), "not there")
	assert_null(PersonFigure.create(BARREL, 1.8), "no skeleton")


func test_it_stands_until_it_is_told_to_walk() -> void:
	var figure: PersonFigure = _figure()
	assert_eq(figure.player.current_animation, &"Idle")

	figure.walk(SPEED)
	assert_eq(figure.player.current_animation, &"Walk")

	figure.stand()
	assert_eq(figure.player.current_animation, &"Idle")


func test_walking_moves_its_legs_and_arms() -> void:
	var figure: PersonFigure = _figure()
	figure.walk(SPEED)
	figure.player.advance(0.01)
	var foot: Vector3 = _bone(figure, "LeftFoot")
	var hand: Vector3 = _bone(figure, "LeftHand")

	figure.player.advance(0.4)

	assert_gt(_bone(figure, "LeftFoot").distance_to(foot), 0.1)
	assert_gt(_bone(figure, "LeftHand").distance_to(hand), 0.05)


## Walked along at [constant SPEED], a foot that is down stays nearly where it is.
func test_the_foot_on_the_floor_does_not_slide() -> void:
	for path: String in _people():
		_assert_no_sliding(path)


func _assert_no_sliding(path: String) -> void:
	var figure: PersonFigure = _figure(path)
	figure.walk(SPEED)
	# Past the blend from standing.
	figure.player.advance(1.0)
	figure.player.advance(STEP)
	var spots: Array[Array] = []
	for step: int in 120:
		figure.player.advance(STEP)
		figure.position.z -= SPEED * STEP
		# Without what the figure is moved up or down to stand on the floor.
		var lift: Vector3 = Vector3.UP * (figure.get_node("Model") as Node3D).position.y
		spots.append([_bone(figure, "LeftFoot") - lift, _bone(figure, "RightFoot") - lift])
	var floor_at: float = INF
	for pair: Array in spots:
		floor_at = minf(floor_at, minf((pair[0] as Vector3).y, (pair[1] as Vector3).y))
	var slid: float = 0.0
	var down: int = 0
	for step: int in range(1, spots.size()):
		for foot: int in 2:
			var before: Vector3 = spots[step - 1][foot]
			var after: Vector3 = spots[step][foot]
			# Down: within 15 mm of the floor, now and a step ago.
			if maxf(before.y, after.y) > floor_at + 0.015:
				continue
			slid += Vector2(after.x - before.x, after.z - before.z).length()
			down += 1

	assert_gt(down, 30, "%s: there are steps with a foot down" % path)
	assert_lt(
		slid / (down * STEP), SPEED * 0.15, "%s: metres a second a foot that is down slides" % path
	)


## The trial rig, and whoever has been chosen in Content Studio.
func _people() -> PackedStringArray:
	var people: PackedStringArray = [RIGGED]
	var chosen: Dictionary = StudioModel.choice(Prop.STUDIO_FOLDER, &"placeholder_person")
	if chosen.has("path"):
		people.append(chosen["path"])
	return people


## The lowest point of the skin as it is posed now.
func _lowest(figure: PersonFigure) -> float:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	var lowest: float = INF
	for body: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		var skin: Skin = body.skin
		for surface: int in body.mesh.get_surface_count():
			var arrays: Array = body.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / points.size()
			for point: int in points.size():
				var at: Vector3 = Vector3.ZERO
				for influence: int in range(point * per, point * per + per):
					var bind: int = bones[influence]
					var bone: int = skin.get_bind_bone(bind)
					if bone < 0:
						bone = skeleton.find_bone(skin.get_bind_name(bind))
					at += (
						weights[influence]
						* (
							skeleton.get_bone_global_pose(bone)
							* skin.get_bind_pose(bind)
							* points[point]
						)
					)
				lowest = minf(lowest, (skeleton.global_transform * at).y)
	return lowest


func _figure(path: String = RIGGED) -> PersonFigure:
	var figure: PersonFigure = PersonFigure.create(path, 1.8)
	assert_not_null(figure)
	add_child_autofree(figure)
	return figure


## Where the bone is in the world.
func _bone(figure: PersonFigure, bone: String) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	return (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	)
