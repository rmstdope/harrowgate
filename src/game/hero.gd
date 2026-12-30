class_name Hero
extends CharacterBody3D
## The party member the player controls, as it stands in a location: walking and aiming with
## either input [D33]. What it is comes from its definition under data/ [D73].

## Metres a second, the combat prototype's [D81].
const SPEED: float = 6.0
const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color(0.25, 0.5, 0.8)
const NOSE_COLOR: Color = Color(0.9, 0.9, 0.95)
## The body while a fumble holds the hero.
const FUMBLE_COLOR: Color = Color(0.9, 0.6, 0.2)
## Share of the speed kept while winding up or recovering, the combat prototype's [D81].
const ATTACK_SPEED_SHARE: float = 0.35
## Seconds of the white flash of a blow that hurt.
const FLASH: float = 0.2
## How high over the ground an attack's words appear.
const WORDS_HEIGHT: float = 2.75
## How near the hero's middle the cursor's point on the floor gives no direction.
const NO_DIRECTION: float = 0.1

var definition: CombatantDefinition
## What falls: the meshes and the weapon hang under it, its origin at the foot.
var body: Node3D
## The hero as the rules core knows it.
var combatant: Combatant
## The camera's turn around the up axis, in radians: walking is relative to the screen. Set
## before the hero enters the tree.
var screen_yaw: float = 0.0
## Unit vector on the ground that the hero's front points along.
var facing: Vector3 = Vector3.BACK
## What a gamepad can lock on to, given by whoever put the hero there.
var targets: Array[Enemy] = []
## The target the gamepad's soft lock-on holds, or null.
var locked: Enemy
## The ring under [member locked].
var mark: LockMark

## The weapon in the hand.
var weapon: HeroWeapon

var _dice: Dice
var _swing: Swing = Swing.new()
## Attack was pressed since the last physics tick.
var _pressed: bool = false
var _body_material: StandardMaterial3D
var _aim: AimInput = AimInput.new()
## The last place the cursor was inside the picture.
var _cursor: Vector2 = Vector2.INF
var _focused: bool = true
var _flash_left: float = 0.0
## Seconds since the blow that beat the hero, or -1 while it stands.
var _fallen_for: float = -1.0
## The level axis it tips over, in its own space.
var _axis: Vector3 = Vector3.RIGHT


## [param dice] rolls the hero's attacks.
func _init(built_from: CombatantDefinition, dice: Dice) -> void:
	definition = built_from
	combatant = definition.build()
	_dice = dice


func _ready() -> void:
	WalkInput.install()
	AimInput.install()
	AttackInput.install()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	axis_lock_linear_y = true
	body = Node3D.new()
	add_child(body)
	_build_body()
	weapon = HeroWeapon.new()
	body.add_child(weapon)
	mark = LockMark.new()
	mark.top_level = true
	mark.visible = false
	add_child(mark)
	_face_down_the_screen()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Whether the cursor is hidden: while the gamepad is the input in use, as it then aims at nothing.
func hides_cursor() -> bool:
	return _aim.source == AimInput.Source.GAMEPAD


func _input(event: InputEvent) -> void:
	WalkInput.hear(event)
	_aim.hear(event)
	if AttackInput.is_press(event) and not is_beaten():
		_pressed = true
	var mode: Input.MouseMode = (
		Input.MOUSE_MODE_HIDDEN if hides_cursor() else Input.MOUSE_MODE_VISIBLE
	)
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


func _notification(what: int) -> void:
	# A key let go while the window is away is never heard of.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		WalkInput.release_keys()
		AttackInput.release()
		_pressed = false
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


## Out of the fight from the moment it falls, when all input is ignored.
func is_beaten() -> bool:
	return combatant.hit_points == 0


## Takes [param hit], which was rolled against [member combatant], from a striker at [param from].
func struck(hit: Hit, from: Vector3) -> void:
	if is_beaten() or hit.apply() <= 0:
		return
	_flash_left = FLASH
	if is_beaten():
		_fallen_for = 0.0
		_axis = Topple.axis(self, from)
		velocity = Vector3.ZERO
		locked = null
		_show_mark()
		_drop_swing()
	_paint()


## Whole again, as it was built.
func restore() -> void:
	combatant = definition.build()


## Whole, standing at [param at] as at the start of a fight.
func start_over(at: Vector3) -> void:
	restore()
	position = at
	velocity = Vector3.ZERO
	body.basis = Basis.IDENTITY
	_fallen_for = -1.0
	_flash_left = 0.0
	locked = null
	_show_mark()
	_face_down_the_screen()
	_drop_swing()
	_paint()


func _physics_process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	if is_beaten():
		if _fallen_for >= 0.0:
			_fallen_for += delta
			body.basis = Topple.tilt(_axis, _fallen_for)
		_paint()
		return
	# Without the window the hero stands still, also with a stick held.
	var asked: Vector2 = WalkInput.direction() if _focused else Vector2.ZERO
	var direction: Vector3 = Vector3(asked.x, 0.0, asked.y).rotated(Vector3.UP, screen_yaw)
	var from: Vector3 = position
	_walk(direction * SPEED * (ATTACK_SPEED_SHARE if _swing.is_busy() else 1.0) * delta)
	# What was covered, not what was asked: less than full speed at a wall, or next to nothing.
	velocity = (position - from) / delta
	# Without the window the hero keeps its facing.
	if _focused:
		_turn(direction.normalized())
	# After turning, so that a strike lands where the hero now faces.
	_attack(delta)


## The colour of the body as it is now.
func color() -> Color:
	return _body_material.albedo_color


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
	_show_mark()


func _show_mark() -> void:
	mark.visible = locked != null
	if locked != null:
		mark.fit(locked.ring_radius)
		mark.global_position = locked.global_position


func _attack(delta: float) -> void:
	var held: bool = _focused and (AttackInput.held() or _pressed)
	_pressed = false
	if _swing.advance(delta, held):
		_strike()
	weapon.show_swing(_swing)
	_paint()


## Ends a strike where it is: it comes to nothing.
func _drop_swing() -> void:
	_swing = Swing.new()
	_pressed = false
	weapon.show_swing(_swing)


func _paint() -> void:
	var base: Color = FUMBLE_COLOR if _swing.state == Swing.State.FUMBLE else BODY_COLOR
	_body_material.albedo_color = base.lerp(Color.WHITE, _flash_left / FLASH)


func _face_down_the_screen() -> void:
	# Towards the player.
	_face(Vector3.BACK.rotated(Vector3.UP, screen_yaw))


## One rolled attack against one enemy in reach, if there is one.
func _strike() -> void:
	var standing: Array[Enemy] = _standing()
	var index: int = Reach.choose(global_position, facing, _spots(standing), standing.find(locked))
	if index < 0:
		return
	var enemy: Enemy = standing[index]
	var attack: Attack = Attack.roll(combatant, enemy.combatant, _dice)
	var words: OutcomeWords = OutcomeWords.new(attack)
	var over: Node3D = self if OutcomeWords.over_the_striker(attack.outcome) else enemy
	words.position = over.position + Vector3.UP * WORDS_HEIGHT
	# Beside the hero, so that the words stay where they began.
	get_parent().add_child(words)
	if attack.outcome == SkillCheck.Outcome.FUMBLE:
		_swing.fumble()
	elif attack.hit != null:
		enemy.struck(attack.hit, global_position, attack.outcome == SkillCheck.Outcome.CRITICAL)
		if enemy == locked and enemy.is_beaten():
			locked = null
			_show_mark()


func _standing() -> Array[Enemy]:
	return targets.filter(func(enemy: Enemy) -> bool: return not enemy.is_beaten())


func _spots(enemies: Array[Enemy]) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for enemy: Enemy in enemies:
		spots.append(enemy.global_position)
	return spots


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

	var standing: Array[Enemy] = _standing()
	var index: int = LockOn.choose(
		global_position, reference, arc, _spots(standing), standing.find(locked)
	)
	locked = null if index < 0 else standing[index]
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
		AttackInput.release()
		_pressed = false


func _build_body() -> void:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_body_material = _add_mesh(capsule, BODY_COLOR, Vector3(0.0, HEIGHT / 2.0, 0.0))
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


func _add_mesh(mesh: PrimitiveMesh, color_of: Color, at: Vector3) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color_of
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	body.add_child(instance)
	return material
