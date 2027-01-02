extends GutTest
## The fall of a beaten fighter on a person: thrown down away from the blow and flat on the floor,
## from whatever it was doing.

const RIGGED := "res://assets/trial/humanoids/plain_61/rigged.glb"
const LISTED: Array[StringName] = [&"placeholder_brute", &"placeholder_mage", &"placeholder_scout"]
const STEP: float = 1.0 / 60.0
## The ways a fighter that faces -Z falls from a blow in front, behind and at its left.
const WAYS: Dictionary[String, Vector3] = {
	"back": Vector3.BACK, "face": Vector3.FORWARD, "side": Vector3.RIGHT
}


func test_everyone_ends_flat_on_the_floor_head_away_from_the_blow() -> void:
	for path: String in _people():
		for way: String in WAYS:
			var figure: PersonFigure = _figure(path)
			var stood: float = _skin(figure)[1]

			figure.fall(WAYS[way])
			_fallen(figure, Topple.FALL)

			var said: String = "%s, on its %s" % [path, way]
			var skin: Array[float] = _skin(figure)
			assert_almost_eq(skin[0], 0.0, 0.05, "%s: on the floor" % said)
			assert_lt(skin[1], stood * 0.55, "%s: lying" % said)
			var hips: Vector3 = _bone(figure, "Hips")
			assert_gt((_bone(figure, "Head") - hips).normalized().dot(WAYS[way]), 0.9, said)
			assert_lt(
				(_bone(figure, "LeftFoot") - hips).normalized().dot(WAYS[way]),
				-0.8,
				"%s: feet" % said
			)


func test_it_lies_as_it_was_struck() -> void:
	# The shoulders one above the other on a side, and the chest up or down otherwise.
	var back: Vector3 = _chest_front("back")
	var face: Vector3 = _chest_front("face")
	var side: Vector3 = _chest_front("side")

	assert_gt(back.y, 0.8, "on its back")
	assert_lt(face.y, -0.8, "on its face")
	assert_lt(absf(side.y), 0.3, "on its side")


func test_the_knees_give_way_first() -> void:
	var figure: PersonFigure = _figure()
	var straight: float = _knee(figure)

	figure.fall(Vector3.BACK)
	_fallen(figure, LimpPose.GIVEN)

	assert_gt(_knee(figure), straight + 40.0, "degrees the knee is bent")
	_fallen(figure, Topple.FALL)
	assert_lt(_knee(figure), straight + 10.0, "straight again where it lies")


func test_it_falls_from_the_posture_it_is_in() -> void:
	var figure: PersonFigure = _figure()
	figure.slide(Vector3.BACK, 1.0)
	figure.player.advance(STEP)
	var hips: float = _bone(figure, "Hips").y

	figure.fall(Vector3.BACK)
	_fallen(figure, 0.0)

	assert_almost_eq(_bone(figure, "Hips").y, hips, 0.05, "no jump to standing")
	figure.slide(Vector3.BACK, 0.0)
	_fallen(figure, Topple.FALL)
	assert_lt(_skin(figure)[1], 0.8, "and ends flat all the same")


func test_standing_up_leaves_nothing_of_it() -> void:
	var figure: PersonFigure = _figure()
	var hips: Vector3 = _bone(figure, "Hips")
	figure.fall(Vector3.BACK)
	_fallen(figure, 1.0)

	figure.stand_up()
	figure.player.advance(STEP)

	assert_almost_eq(_bone(figure, "Hips"), hips, Vector3.ONE * 0.05)


func _chest_front(way: String) -> Vector3:
	var figure: PersonFigure = _figure()
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	var chest: int = skeleton.find_bone("Chest")
	var rest: Basis = skeleton.global_basis * skeleton.get_bone_global_rest(chest).basis
	var front: Vector3 = rest.orthonormalized().inverse() * Vector3.FORWARD

	figure.fall(WAYS[way])
	_fallen(figure, Topple.FALL)

	var now: Basis = skeleton.global_basis * skeleton.get_bone_global_pose(chest).basis
	return now.orthonormalized() * front


## Degrees the left knee is bent.
func _knee(figure: PersonFigure) -> float:
	var knee: Vector3 = _bone(figure, "LeftLowerLeg")
	var thigh: Vector3 = knee - _bone(figure, "LeftUpperLeg")
	return rad_to_deg(thigh.angle_to(_bone(figure, "LeftFoot") - knee))


func _fallen(figure: PersonFigure, seconds: float) -> void:
	figure.fall_at(seconds)
	figure.player.advance(STEP)


func _people() -> PackedStringArray:
	var people: PackedStringArray = [RIGGED]
	for id: StringName in LISTED:
		var chosen: Dictionary = StudioModel.choice(StudioProject.folder(), id)
		if chosen.has("path"):
			people.append(chosen["path"])
	return people


## The lowest and the highest point of the skin, as posed now.
func _skin(figure: PersonFigure) -> Array[float]:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	var ends: Array[float] = [INF, -INF]
	for body: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		var skin: Skin = body.skin
		if skin == null:
			continue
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
				var height: float = (skeleton.global_transform * at).y
				ends[0] = minf(ends[0], height)
				ends[1] = maxf(ends[1], height)
	return ends


func _figure(path: String = RIGGED) -> PersonFigure:
	var figure: PersonFigure = PersonFigure.create(path, 1.8)
	add_child_autofree(figure)
	figure.player.advance(1.0)
	return figure


func _bone(figure: PersonFigure, bone: String) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	return (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	)
