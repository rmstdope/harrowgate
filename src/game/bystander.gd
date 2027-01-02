class_name Bystander
extends CharacterBody3D
## A person who takes no part in the fight: they stand, walk a small round and stand again, and
## wait while someone is in their way. They show as the person Content Studio has chosen for their
## listed mesh, as a grey shape while none is chosen, and as a pink one when something is wrong.
## Decided once, so a person chosen while the game runs is seen at the next start.

const GREY := Color("#8c8c8c")
const PINK := Color("#ff2ad4")
## Metres a second, and seconds they stand each time round.
const SPEED: float = 1.5
const PAUSE: float = 3.0
## The corners of the round, as x and z. The first is where they stand.
const ROUND: Array[Vector2] = [
	Vector2(-4.9, 2.1), Vector2(-2.8, -0.1), Vector2(-5.2, -2.5), Vector2(-7.4, -0.4)
]

## The camera's turn around the up axis, in radians. Set before they enter the tree.
var screen_yaw: float = 0.0
## The listed mesh they show.
var id: StringName
## The chosen person, or null while a shape stands in.
var figure: PersonFigure

## The corner they are walking to.
var _next: int = 1
var _resting: float = PAUSE
var _walking: bool = false


func _init(
	listed: StringName,
	studio_folder: String = StudioProject.folder(),
	list_folder: String = MeshList.FOLDER
) -> void:
	id = listed
	position = _corner(0)
	var height: float = MeshList.height_of(listed, list_folder)
	if height <= 0.0:
		height = Hero.HEIGHT
		_fail("%s is not on the mesh list" % listed, height)
	else:
		_show_chosen(listed, studio_folder, height)
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = Hero.RADIUS
	shape.height = height
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	add_child(collision)


func _ready() -> void:
	axis_lock_linear_y = true
	_face_down_the_screen()


func _physics_process(delta: float) -> void:
	if _resting > 0.0:
		_resting -= delta
		_show_walking(false)
		return
	var way: Vector3 = _corner(_next) - position
	way.y = 0.0
	var motion: Vector3 = way.limit_length(SPEED * delta)
	_face(way)
	# Someone in the way: stand until they are gone.
	if test_move(global_transform, motion):
		_show_walking(false)
		return
	_show_walking(true)
	position += motion
	if way.length() <= SPEED * delta:
		_arrive()


func _arrive() -> void:
	position = _corner(_next)
	if _next == 0:
		_resting = PAUSE
		_face_down_the_screen()
	_next = (_next + 1) % ROUND.size()


func _show_walking(walking: bool) -> void:
	if walking == _walking:
		return
	_walking = walking
	if figure == null:
		return
	if walking:
		figure.walk(SPEED)
	else:
		figure.stand()


func _face(way: Vector3) -> void:
	if not is_zero_approx(Vector2(way.x, way.z).length()):
		rotation.y = atan2(-way.x, -way.z)


## Towards the player.
func _face_down_the_screen() -> void:
	rotation.y = screen_yaw + PI


static func _corner(index: int) -> Vector3:
	return Vector3(ROUND[index].x, 0.0, ROUND[index].y)


func _show_chosen(listed: StringName, studio_folder: String, height: float) -> void:
	var chosen: Dictionary = StudioModel.choice(studio_folder, listed)
	if chosen.is_empty():
		_stand_in(height, GREY)
	elif chosen.has("error"):
		_fail(chosen["error"], height)
	else:
		figure = PersonFigure.create(chosen["path"], height)
		if figure == null:
			_fail("%s cannot be shown as a person who moves" % chosen["path"], height)
		else:
			add_child(figure)


## The pink shape, so that a fault is not mistaken for nobody chosen yet.
func _fail(why: String, height: float) -> void:
	push_warning("Bystander: " + why)
	_stand_in(height, PINK)


## The hero's shape without a weapon: the capsule and the block that marks its front.
func _stand_in(height: float, color: Color) -> void:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = Hero.RADIUS
	capsule.height = height
	_add_mesh("Body", capsule, color, Vector3(0.0, height / 2.0, 0.0))
	var nose: BoxMesh = BoxMesh.new()
	nose.size = Vector3(0.25, 0.25, 0.5)
	_add_mesh("Nose", nose, Hero.NOSE_COLOR, Vector3(0.0, height * 0.75, -Hero.RADIUS))


func _add_mesh(title: String, mesh: PrimitiveMesh, color: Color, at: Vector3) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
