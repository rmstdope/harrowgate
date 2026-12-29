class_name Hero
extends CharacterBody3D
## The party member the player controls, as it stands in a location: walking and aiming with
## either input [D33]. What it is comes from its definition under data/ [D73].

## Metres a second, the combat prototype's [D75].
const SPEED: float = 6.0
const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color(0.25, 0.5, 0.8)
const NOSE_COLOR: Color = Color(0.9, 0.9, 0.95)
## How near the hero's middle the cursor's point on the floor gives no direction.
const NO_DIRECTION: float = 0.1

## The hero as the rules core knows it.
var combatant: Combatant
## The camera's turn around the up axis, in radians: walking is relative to the screen. Set
## before the hero enters the tree.
var screen_yaw: float = 0.0
## Unit vector on the ground that the hero's front points along.
var facing: Vector3 = Vector3.BACK
## What a gamepad can lock on to, given by whoever put the hero there.
var targets: Array[Node3D] = []
## The target the gamepad's soft lock-on holds, or null.
var locked: Node3D
## The ring under [member locked].
var mark: LockMark

var _aim: AimInput = AimInput.new()
## The last place the cursor was inside the picture.
var _cursor: Vector2 = Vector2.INF
var _focused: bool = true


func _init(definition: CombatantDefinition) -> void:
	combatant = definition.build()


func _ready() -> void:
	WalkInput.install()
	AimInput.install()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	axis_lock_linear_y = true
	_build_body()
	mark = LockMark.new()
	mark.top_level = true
	mark.visible = false
	add_child(mark)
	# Down the screen, towards the player.
	_face(Vector3.BACK.rotated(Vector3.UP, screen_yaw))


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Whether the cursor is hidden: while the gamepad is the input in use, as it then aims at nothing.
func hides_cursor() -> bool:
	return _aim.source == AimInput.Source.GAMEPAD


func _input(event: InputEvent) -> void:
	WalkInput.hear(event)
	_aim.hear(event)
	var mode: Input.MouseMode = (
		Input.MOUSE_MODE_HIDDEN if hides_cursor() else Input.MOUSE_MODE_VISIBLE
	)
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


func _notification(what: int) -> void:
	# A key let go while the window is away is never heard of.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		WalkInput.release_keys()
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


func _physics_process(delta: float) -> void:
	# Without the window the hero stands still, also with a stick held.
	var asked: Vector2 = WalkInput.direction() if _focused else Vector2.ZERO
	var direction: Vector3 = Vector3(asked.x, 0.0, asked.y).rotated(Vector3.UP, screen_yaw)
	var from: Vector3 = position
	_walk(direction * SPEED * delta)
	# What was covered, not what was asked: less than full speed at a wall, or next to nothing.
	velocity = (position - from) / delta
	# Without the window the hero keeps its facing.
	if _focused:
		_turn(direction.normalized())


## Moves by [param motion], sliding along a wall with only the part of it that runs along the wall,
## so a slide is slower than walking freely. CharacterBody3D.move_and_slide keeps the full speed.
func _walk(motion: Vector3) -> void:
	var hit: KinematicCollision3D = move_and_collide(motion)
	if hit != null:
		# A second wall here is a corner, and stops it.
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))


## Faces where the player aims [D33]. [param walking] is the way asked to walk, or zero.
func _turn(walking: Vector3) -> void:
	match _aim.source:
		AimInput.Source.MOUSE:
			locked = null
			_face_cursor()
		AimInput.Source.GAMEPAD:
			_face_stick_or_target(walking)
	mark.visible = locked != null
	if locked != null:
		mark.global_position = locked.global_position


func _face_cursor() -> void:
	var viewport: Viewport = get_viewport()
	var camera: Camera3D = viewport.get_camera_3d()
	if camera == null:
		return
	var at: Vector2 = viewport.get_mouse_position()
	if viewport.get_visible_rect().has_point(at):
		_cursor = at
	if not _cursor.is_finite():
		return
	# The floor as if it went on past the walls.
	var point: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(_cursor), camera.project_ray_normal(_cursor)
	)
	if point == null:
		return
	var way: Vector3 = (point as Vector3) - global_position
	way.y = 0.0
	if way.length() > NO_DIRECTION:
		_face(way.normalized())


func _face_stick_or_target(walking: Vector3) -> void:
	var pushed: Vector2 = AimInput.stick()
	var wanted: Vector3 = walking
	var reference: Vector3 = walking if not walking.is_zero_approx() else facing
	var arc: float = LockOn.REST_ARC
	if pushed != Vector2.ZERO:
		wanted = Vector3(pushed.x, 0.0, pushed.y).rotated(Vector3.UP, screen_yaw).normalized()
		reference = wanted
		arc = LockOn.STICK_ARC
	elif locked != null:
		# A locked target is kept however the hero walks, until it is out of range.
		reference = locked.global_position - global_position
		reference.y = 0.0

	var spots: Array[Vector3] = []
	for target: Node3D in targets:
		spots.append(target.global_position)
	var index: int = LockOn.choose(global_position, reference, arc, spots, targets.find(locked))
	locked = null if index < 0 else targets[index]
	if locked != null:
		wanted = locked.global_position - global_position
		wanted.y = 0.0
	if not wanted.is_zero_approx():
		_face(wanted.normalized())


func _face(direction: Vector3) -> void:
	facing = direction
	rotation.y = atan2(-facing.x, -facing.z)


## An unplugged gamepad sends nothing more, so its stick would stay where it was.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		WalkInput.release_stick()
		AimInput.release_stick()


func _build_body() -> void:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_add_mesh(capsule, BODY_COLOR, Vector3(0.0, HEIGHT / 2.0, 0.0))
	# The white block that marks the front.
	var nose: BoxMesh = BoxMesh.new()
	nose.size = Vector3(0.25, 0.25, 0.5)
	_add_mesh(nose, NOSE_COLOR, Vector3(0.0, HEIGHT * 0.75, -RADIUS))

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)


func _add_mesh(mesh: PrimitiveMesh, color: Color, at: Vector3) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
