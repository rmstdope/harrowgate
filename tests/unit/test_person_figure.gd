extends GutTest
## A rigged humanoid shown in the game with the shared movements [hg-6rp.3].

## A trial humanoid with the shared bone map, standing in for one made in the studio.
const RIGGED := "res://assets/trial/humanoids/plain_61/rigged.glb"
const SPEED: float = 1.5
const STEP: float = 1.0 / 60.0
const LISTED: Array[StringName] = [
	&"placeholder_person", &"placeholder_brute", &"placeholder_mage", &"placeholder_scout"
]
## The most points of one boot that may be looked at every frame.
const FEW: int = 150


func test_it_stands_as_tall_as_asked_with_its_feet_on_the_floor() -> void:
	var figure: PersonFigure = _figure()

	var bounds: AABB = StudioModel.bounds(figure)

	assert_almost_eq(bounds.size.y, 1.8, 0.001)
	assert_almost_eq(bounds.position.y, 0.0, 0.001)


## The planted foot, the one whose ankle is lower, neither floats nor sinks, and the other never
## goes through the floor.
func test_the_soles_are_on_the_floor_standing_and_walking() -> void:
	for path: String in _people():
		var figure: PersonFigure = _figure(path)
		for walking: bool in [false, true]:
			if walking:
				figure.walk(SPEED)
			figure.player.advance(1.0)
			var planted_worst: float = 0.0
			var lowest: float = INF
			for step: int in 90:
				figure.player.advance(STEP)
				var soles: Array[float] = _soles(figure)
				var planted: float = soles[_planted(figure)]
				if absf(planted) > absf(planted_worst):
					planted_worst = planted
				lowest = minf(lowest, minf(soles[0], soles[1]))
			var said: String = "%s, walking %s" % [path, walking]
			assert_almost_eq(planted_worst, 0.0, 0.015, "%s: the planted sole" % said)
			assert_gt(lowest, -0.015, "%s: the lowest either foot goes" % said)


## Looking at every point of the boots every frame costs too much [hg-cr3].
func test_only_the_outside_of_the_boots_is_looked_at() -> void:
	for path: String in _people():
		var figure: PersonFigure = _figure(path)
		for side: int in 2:
			assert_between(figure.sole_points(side), 1, FEW, "%s: side %d" % [path, side])


## Right down, and back: the hips low, the feet on the floor and apart, and then as it stood.
func test_a_slide_takes_everyone_down_to_the_floor_and_gives_them_back() -> void:
	for path: String in _people():
		var figure: PersonFigure = _figure(path)
		figure.player.advance(1.0)
		var stood: float = _bone(figure, "Hips").y

		figure.slide(Vector3.BACK, 1.0)
		figure.player.advance(STEP)
		figure.player.advance(STEP)

		assert_lt(_bone(figure, "Hips").y, stood * 0.5, "%s: the hips" % path)
		var soles: Array[float] = _soles(figure)
		assert_almost_eq(soles[_planted(figure)], 0.0, 0.03, "%s: the planted sole" % path)
		assert_gt(minf(soles[0], soles[1]), -0.03, "%s: the lowest either foot goes" % path)
		var apart: float = _bone(figure, "LeftFoot").z - _bone(figure, "RightFoot").z
		assert_gt(absf(apart), stood, "%s: one foot ahead and one behind" % path)

		figure.slide(Vector3.BACK, 0.0)
		figure.player.advance(STEP)
		assert_almost_eq(_bone(figure, "Hips").y, stood, 0.03, "%s: standing again" % path)


func test_what_cannot_be_shown_or_cannot_move_gives_nothing() -> void:
	assert_null(PersonFigure.create("res://assets/no_such.glb", 1.8), "not there")
	# A mesh with no skeleton.
	var barrel: String = StudioProject.folder().path_join("placeholder-barrel.glb")
	assert_null(PersonFigure.create(barrel, 1.8), "no skeleton")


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


## Walked along at [constant SPEED], the planted foot stays nearly where it is, as it is shown.
func test_the_foot_on_the_floor_does_not_slide() -> void:
	for path: String in _people():
		_assert_no_sliding(path)


func _assert_no_sliding(path: String) -> void:
	var figure: PersonFigure = _figure(path)
	figure.walk(SPEED)
	# Past the blend from standing.
	figure.player.advance(1.0)
	var speeds: Array[float] = []
	var was: int = -1
	var spot: Vector3 = Vector3.ZERO
	for step: int in 120:
		figure.player.advance(STEP)
		figure.position.z -= SPEED * STEP
		var planted: int = _planted(figure)
		var here: Vector3 = _bone(figure, ["LeftFoot", "RightFoot"][planted])
		if planted == was:
			speeds.append(Vector2(here.x - spot.x, here.z - spot.z).length() / STEP)
		was = planted
		spot = here
	speeds.sort()

	assert_gt(speeds.size(), 90, "%s: steps with the same foot planted" % path)
	# The middle one: the ankle moves over a still sole as the heel lifts and lands.
	assert_lt(speeds[speeds.size() / 2], SPEED * 0.15, "%s: metres a second it slides" % path)


func test_its_still_copy_is_its_skin_posed_as_now_with_nothing_in_the_hand() -> void:
	var figure: PersonFigure = _figure()
	var held: MeshInstance3D = MeshInstance3D.new()
	held.mesh = BoxMesh.new()
	figure.grip.add_child(held)
	figure.walk(SPEED)
	figure.player.advance(0.4)
	var foot: Vector3 = _bone(figure, "LeftFoot")

	var still: Skeleton3D = figure.still()
	add_child_autofree(still)
	still.global_transform = (
		(figure.find_child("GeneralSkeleton", true, false) as Skeleton3D).global_transform
	)
	figure.player.advance(0.3)

	var at: Transform3D = still.get_bone_global_pose(still.find_bone("LeftFoot"))
	assert_almost_eq(still.global_transform * at.origin, foot, Vector3.ONE * 0.0001)
	var skins: Array[Node] = figure.find_children("*", "MeshInstance3D", true, false)
	var copies: Array[Node] = still.find_children("*", "MeshInstance3D", true, false)
	assert_eq(copies.size(), skins.size() - 1, "all but what is held")
	for copy: MeshInstance3D in copies:
		assert_not_null(copy.skin)
		assert_ne(copy.mesh, held.mesh)
		assert_eq(copy.get_node(copy.skeleton), still)


## 0 when the left foot is the planted one, 1 when the right is.
func _planted(figure: PersonFigure) -> int:
	return 0 if _bone(figure, "LeftFoot").y < _bone(figure, "RightFoot").y else 1


## The trial rig, and whoever has been chosen in Content Studio.
func _people() -> PackedStringArray:
	var people: PackedStringArray = [RIGGED]
	for id: StringName in LISTED:
		var chosen: Dictionary = StudioModel.choice(StudioProject.folder(), id)
		assert_false(chosen.has("error"), "%s: %s" % [id, chosen.get("error", "")])
		if chosen.has("path"):
			people.append(chosen["path"])
	return people


## The lowest point of the skin of the left side and of the right, as posed now.
func _soles(figure: PersonFigure) -> Array[float]:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	var lowest: Array[float] = [INF, INF]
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
				var most: float = 0.0
				var side: int = 0
				for influence: int in range(point * per, point * per + per):
					var bind: int = bones[influence]
					var bone: int = skin.get_bind_bone(bind)
					if bone < 0:
						bone = skeleton.find_bone(skin.get_bind_name(bind))
					if weights[influence] > most:
						most = weights[influence]
						side = 1 if skeleton.get_bone_name(bone).begins_with("Right") else 0
					at += (
						weights[influence]
						* (
							skeleton.get_bone_global_pose(bone)
							* skin.get_bind_pose(bind)
							* points[point]
						)
					)
				lowest[side] = minf(lowest[side], (skeleton.global_transform * at).y)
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
