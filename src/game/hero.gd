class_name Hero
extends CharacterBody3D
## The party member the player controls, as it stands in a location: walking with either input
## [D33]. What it is comes from its definition under data/ [D73].

## Metres a second, the combat prototype's [D75].
const SPEED: float = 6.0
const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color(0.25, 0.5, 0.8)
const NOSE_COLOR: Color = Color(0.9, 0.9, 0.95)

## The hero as the rules core knows it.
var combatant: Combatant
## The camera's turn around the up axis, in radians: walking is relative to the screen. Set
## before the hero enters the tree.
var screen_yaw: float = 0.0
## Unit vector on the ground that the hero's front points along.
var facing: Vector3 = Vector3.BACK


func _init(definition: CombatantDefinition) -> void:
	combatant = definition.build()


func _ready() -> void:
	WalkInput.install()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	axis_lock_linear_y = true
	_build_body()
	# Down the screen, towards the player.
	_face(Vector3.BACK.rotated(Vector3.UP, screen_yaw))


func _input(event: InputEvent) -> void:
	WalkInput.hear(event)


func _notification(what: int) -> void:
	# A key let go while the window is away is never heard of.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		WalkInput.release_keys()


func _physics_process(delta: float) -> void:
	var asked: Vector2 = WalkInput.direction()
	var direction: Vector3 = Vector3(asked.x, 0.0, asked.y).rotated(Vector3.UP, screen_yaw)
	var from: Vector3 = position
	_walk(direction * SPEED * delta)
	# What was covered, not what was asked: less than full speed at a wall, or next to nothing.
	velocity = (position - from) / delta
	if not direction.is_zero_approx():
		_face(direction.normalized())


## Moves by [param motion], sliding along a wall with only the part of it that runs along the wall,
## so a slide is slower than walking freely. CharacterBody3D.move_and_slide keeps the full speed.
func _walk(motion: Vector3) -> void:
	var hit: KinematicCollision3D = move_and_collide(motion)
	if hit != null:
		# A second wall here is a corner, and stops it.
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))


func _face(direction: Vector3) -> void:
	facing = direction
	rotation.y = atan2(-facing.x, -facing.z)


## An unplugged gamepad sends nothing more, so its stick would stay where it was.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		WalkInput.release_stick()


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
