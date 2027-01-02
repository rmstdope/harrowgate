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
## How far a fumble turns a person towards that colour, where a plain shape takes it whole.
const FUMBLE_WASH: float = 0.6
## Share of the speed kept while winding up or recovering, the combat prototype's [D81].
const ATTACK_SPEED_SHARE: float = 0.35
## The body in the moment after a hop: this far towards this colour. The plain shape is also this
## much wider and lower.
const SPENT_COLOR: Color = Color8(28, 38, 58)
const SPENT_SHARE: float = 0.62
const SPENT_SCALE: Vector3 = Vector3(1.04, 0.88, 1.04)
## Shares of the speed kept with the parry up, and in the moment after a hop.
const PARRY_SPEED_SHARE: float = 0.5
const SPENT_SPEED_SHARE: float = 0.35
## Metres of a hop, how high it lifts the plain shape, and how far apart the copies it leaves are.
const HOP: float = 2.0
const HOP_LIFT: float = 0.75
const HOP_COPY_EVERY: float = 0.5
## A hop stops at what it runs into, unless it meets it more nearly along than this.
const HOP_ALONG: float = 0.1
## Seconds a person takes to drop into the slide of a hop.
const SLIDE_DOWN_TIME: float = 0.07
## Degrees to either side of the front that the parry covers.
const PARRY_HALF_ARC: float = 90.0
## The height of the plain shape at which it sways as far as the upper body does.
const SWAY_AT: float = 1.4
## How far from the hero's middle, and how high, the spark of a stopped hit is.
const SPARK_OUT: float = 0.95
const SPARK_HEIGHT: float = 1.25
## Seconds from the worn-out weapon to the words that say so.
const WORN_WORDS_AFTER: float = 0.45
## Seconds of the white flash of a blow that hurt.
const FLASH: float = 0.2
## How high over the ground an attack's words appear.
const WORDS_HEIGHT: float = 2.75
## How near the hero's middle the cursor's point on the floor gives no direction.
const NO_DIRECTION: float = 0.1

var definition: CombatantDefinition
## What falls: the meshes and the weapon hang under it, its origin at the foot.
var body: Node3D
## The listed mesh the hero is shown as, and where the choice and the list are read. Set before it
## enters the tree, and decided once. With none, or none chosen, its plain shape stands in.
var shown_as: StringName = &""
## The listed mesh of the weapon in its hand, shown when the hero is shown as a person. With none,
## or none chosen, the plain blade.
var weapon_shown_as: StringName = &""
var studio_folder: String = StudioProject.folder()
var list_folder: String = MeshList.FOLDER
## The person it is shown as, or null.
var figure: PersonFigure
## What a hit does to its person's upper body.
var jolt: Jolt = Jolt.new()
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
## The timing of the parry and the dodge.
var guard: Guard = Guard.new()
## The rock of the upper body after a blow the parry stopped.
var recoil: Recoil = Recoil.new()
## Seconds since it was last said that the weapon is worn out, or INF.
var since_worn_out: float = INF

var _dice: Dice
var _swing: Swing = Swing.new()
## Attack was pressed since the last physics tick.
var _pressed: bool = false
## Parry, and dodge, were pressed since the last physics tick.
var _parry_pressed: bool = false
var _dodge_pressed: bool = false
## Dodge was pressed during a sweep, and the hop starts when it is over.
var _dodge_waiting: bool = false
var _body_material: StandardMaterial3D
var _body_mesh: CapsuleMesh
## The plain shape, which is hidden while a person is shown and still carries its colour.
var _stand_ins: Array[MeshInstance3D] = []
var _stand_in_rests: Array[Transform3D] = []
## The way of the hop under way, how far it has gone, and how far at the last copy left.
var _hop_way: Vector3 = Vector3.ZERO
var _hopped: float = 0.0
## Where the last copy was left, and how many copies the hop has left.
var _copied_at: Vector3 = Vector3.ZERO
var _copies: int = 0
## Seconds until each of the words about the worn-out weapon still to come.
var _worn_words: Array[float] = []
var _aim: AimInput = AimInput.new()
## The last place the cursor was inside the picture.
var _cursor: Vector2 = Vector2.INF
var _focused: bool = true
var _flash_left: float = 0.0
## The physics tick in which a hit last got through.
var _jolted_in: int = -1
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
	DefenceInput.install()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	axis_lock_linear_y = true
	body = Node3D.new()
	add_child(body)
	_build_body()
	weapon = HeroWeapon.new()
	body.add_child(weapon)
	if figure != null:
		var made: Node3D = null
		if weapon_shown_as != &"":
			made = HeldWeapon.model_of(weapon_shown_as, studio_folder, list_folder)
		weapon.hold_in(figure.grip, made)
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
	# A press made while the window is away counts for nothing.
	if _focused and not is_beaten():
		_pressed = _pressed or AttackInput.is_press(event)
		_parry_pressed = _parry_pressed or DefenceInput.is_parry_press(event)
		_dodge_pressed = _dodge_pressed or DefenceInput.is_dodge_press(event)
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
		DefenceInput.release()
		_forget_presses()
		_dodge_waiting = false
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


## Out of the fight from the moment it falls, when all input is ignored.
func is_beaten() -> bool:
	return combatant.hit_points == 0


func is_parrying() -> bool:
	return guard.state == Guard.State.PARRY


## Rolls the parry or the dodge the hero has up against [param hit], from a striker at [param from],
## and returns it, or null when none is rolled. Call before [method struck].
func defend(hit: Hit, from: Vector3) -> Defence:
	if is_beaten():
		return null
	match guard.state:
		Guard.State.HOP:
			return Defence.dodge(hit, _dice)
		Guard.State.PARRY:
			var degrees: float = _degrees_to(from)
			if absf(degrees) > PARRY_HALF_ARC + 0.001:
				return null
			var defence: Defence = Defence.parry(hit, _dice)
			if defence != null and defence.stopped_the_hit():
				_show_block(degrees)
			return defence
	return null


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
		_drop_guard()
		if figure != null:
			figure.fall(figure.global_basis.orthonormalized().inverse() * Topple.away(self, from))
	# A dodge, and the moment after it, go on as they are.
	elif guard.state != Guard.State.HOP and guard.state != Guard.State.SPENT:
		jolt.hit(Topple.away(self, from))
		recoil.give_way()
		_jolted_in = Engine.get_physics_frames()
	_paint()


## Whole again, as it was built.
func restore() -> void:
	combatant = definition.build()
	_worn_words.clear()
	since_worn_out = INF


## Whole, standing at [param at] as at the start of a fight.
func start_over(at: Vector3) -> void:
	restore()
	position = at
	velocity = Vector3.ZERO
	body.basis = Basis.IDENTITY
	_fallen_for = -1.0
	_flash_left = 0.0
	jolt.clear()
	if figure != null:
		figure.jolt(Vector3.ZERO, Vector3.ZERO)
		figure.stand_up()
	locked = null
	_show_mark()
	_face_down_the_screen()
	_drop_swing()
	_drop_guard()
	recoil.reset()
	_rock()
	_paint()


func _physics_process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	since_worn_out += delta
	weapon.advance(delta)
	# Also when beaten, so that the rock of the plain shape ends smoothly.
	recoil.advance(delta)
	_rock()
	jolt.advance(delta)
	if figure != null:
		var into: Basis = figure.global_basis.orthonormalized().inverse()
		figure.jolt(into * jolt.trunk(), into * jolt.head())
	if is_beaten():
		if _fallen_for >= 0.0:
			_fallen_for += delta
			# A person goes limp where the plain shape tips over.
			if figure == null:
				body.basis = Topple.tilt(_axis, _fallen_for)
			else:
				figure.fall_at(_fallen_for)
		_paint()
		return
	# Without the window the hero stands still, also with a stick held.
	var asked: Vector2 = WalkInput.direction() if _focused else Vector2.ZERO
	var direction: Vector3 = Vector3(asked.x, 0.0, asked.y).rotated(Vector3.UP, screen_yaw)
	guard.advance(delta)
	_defend_as_asked(direction)
	_say_worn(delta)
	var from: Vector3 = position
	if guard.state == Guard.State.HOP:
		_hop(delta)
	else:
		_walk(direction * SPEED * _speed_share() * delta)
	# What was covered, not what was asked: less than full speed at a wall, or next to nothing.
	velocity = (position - from) / delta
	if figure != null:
		figure.show_speed(0.0 if guard.state == Guard.State.HOP else velocity.length())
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
	# Never while parry is held, or before the moment after a hop is over.
	var held: bool = (
		_focused
		and (AttackInput.held() or _pressed)
		and not _parry_held()
		and guard.state == Guard.State.DOWN
	)
	_forget_presses()
	if _swing.advance(delta, held):
		_strike()
	if is_parrying():
		weapon.show_guard(_swing.since_strike, recoil)
	else:
		weapon.show_swing(_swing)
	if figure != null:
		_move_arms()
	_paint()


func _parry_held() -> bool:
	return _focused and (DefenceInput.parry_held() or _parry_pressed)


## Starts a hop, raises or lowers the parry, as pressed and as the swing allows: a wind-up, a sweep
## and a fumble are seen through, the recovery after a sweep is cut short. Only a dodge pressed
## during the sweep is remembered.
func _defend_as_asked(walking: Vector3) -> void:
	var sweeping: bool = _swing.is_sweeping()
	var free: bool = (
		not sweeping and (_swing.state == Swing.State.READY or _swing.state == Swing.State.RECOVERY)
	)
	var dodge: bool = _dodge_pressed or _dodge_waiting
	_dodge_waiting = sweeping and dodge
	if dodge and free and guard.dodge():
		_swing.cut_recovery()
		weapon.leave_trail()
		_hop_way = walking.normalized() if not walking.is_zero_approx() else -facing
		_hopped = 0.0
		_copies = 0
		_leave_copy()
	if _parry_pressed and combatant.weapon.durability == 0:
		_tell_worn()
	if not _parry_held() or combatant.weapon.durability == 0:
		guard.lower()
	elif free and guard.state == Guard.State.DOWN:
		_swing.cut_recovery()
		guard.raise()


func _speed_share() -> float:
	if guard.state == Guard.State.PARRY:
		return PARRY_SPEED_SHARE
	if guard.state == Guard.State.SPENT:
		return SPENT_SPEED_SHARE
	return ATTACK_SPEED_SHARE if _swing.is_busy() else 1.0


## One tick of the hop, which stops dead at walls, blocks and enemies.
func _hop(delta: float) -> void:
	# By the ground covered, so that a hop that is stopped leaves no more.
	if position.distance_to(_copied_at) >= HOP_COPY_EVERY - 0.001:
		_leave_copy()
	var far: float = minf(HOP / Guard.HOP_TIME * delta, HOP - _hopped)
	_hopped += far
	var hit: KinematicCollision3D = move_and_collide(_hop_way * far)
	if hit != null and _hop_way.dot(hit.get_normal()) > -HOP_ALONG:
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))


func _leave_copy() -> void:
	_copied_at = position
	var copy: Afterimage
	if figure != null:
		# A later copy of a hop towards the viewer is the nearer one, and away the farther.
		var towards: bool = _hop_way.dot(Vector3.BACK.rotated(Vector3.UP, screen_yaw)) >= 0.0
		var rank: int = _copies if towards else Afterimage.RANKS - 1 - _copies
		copy = Afterimage.of_person(figure, rank)
	else:
		copy = Afterimage.of_shape(_body_mesh)
		copy.position = position + Vector3.UP * HEIGHT / 2.0
	_copies += 1
	get_parent().add_child(copy)


## Degrees to the right of the front that [param from] lies.
func _degrees_to(from: Vector3) -> float:
	var way: Vector3 = from - global_position
	way.y = 0.0
	return -rad_to_deg(facing.signed_angle_to(way, Vector3.UP))


func _show_block(degrees: float) -> void:
	weapon.block()
	# A hit that got through at the same moment is what shows.
	if _jolted_in != Engine.get_physics_frames():
		jolt.give_way()
		recoil.strike(degrees)
	var spark: Spark = Spark.new()
	var way: Vector3 = facing.rotated(Vector3.UP, -deg_to_rad(degrees))
	spark.position = position + way * SPARK_OUT + Vector3.UP * SPARK_HEIGHT
	get_parent().add_child(spark)
	if combatant.weapon.durability == 0:
		guard.lower()
		_tell_worn()


func _tell_worn() -> void:
	since_worn_out = 0.0
	_worn_words.append(WORN_WORDS_AFTER)


func _say_worn(delta: float) -> void:
	var waiting: Array[float] = []
	for left: float in _worn_words:
		if left - delta > 0.0:
			waiting.append(left - delta)
			continue
		var words: OutcomeWords = OutcomeWords.worn_out()
		words.position = position + Vector3.UP * WORDS_HEIGHT
		get_parent().add_child(words)
	_worn_words = waiting


func _forget_presses() -> void:
	_pressed = false
	_parry_pressed = false
	_dodge_pressed = false


## Ends a parry or a hop where it is.
func _drop_guard() -> void:
	guard.reset()
	weapon.settle()
	_forget_presses()
	_dodge_waiting = false
	_worn_words.clear()
	body.position = Vector3.ZERO
	weapon.show_swing(_swing)


## Ends a strike where it is: it comes to nothing.
func _drop_swing() -> void:
	_swing = Swing.new()
	_pressed = false
	weapon.show_swing(_swing)


func _paint() -> void:
	var base: Color = FUMBLE_COLOR if _swing.state == Swing.State.FUMBLE else BODY_COLOR
	var spent: bool = guard.state == Guard.State.SPENT
	if spent:
		base = base.lerp(SPENT_COLOR, SPENT_SHARE)
	_body_material.albedo_color = base.lerp(Color.WHITE, _flash_left / FLASH)
	if figure != null:
		_paint_figure(spent)
	# A fallen body's basis is the topple's.
	if is_beaten():
		return
	# A person ducks and rises on its own, where the plain shape is pressed lower and hops.
	body.scale = SPENT_SCALE if spent and figure == null else Vector3.ONE
	var up: float = 0.0
	if guard.state == Guard.State.HOP and figure == null:
		up = HOP_LIFT * sin(PI * minf(guard.since_hop / Guard.HOP_TIME, 1.0))
	body.position.y = up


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
	var at: Vector2 = AimInput.pointer(viewport)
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
		DefenceInput.release()
		_forget_presses()
		_dodge_waiting = false


## The person rocks from the hips up; the plain shape tips about its foot.
func _rock() -> void:
	if figure != null:
		figure.rock(recoil.amount(), recoil.away(), recoil.turn())
		# The same length past either hand in the guard, sliding there as the arms do.
		var past: float = (HeroWeapon.HELD_LENGTH - figure.hands_apart) / 2.0
		weapon.draw_back(past * figure.guard_share)
		return
	var away: Vector3 = recoil.away()
	var tipped: Basis = Basis(Vector3.UP, recoil.turn())
	if not away.is_zero_approx():
		var angle: float = atan(away.length() * Recoil.SWAY / SWAY_AT)
		tipped = Basis(Vector3.UP.cross(away).normalized(), angle) * tipped
	for index: int in _stand_ins.size():
		_stand_ins[index].transform = Transform3D(tipped) * _stand_in_rests[index]


## The person's arms do what the weapon shows: the guard, the draw and the strike.
func _move_arms() -> void:
	if is_parrying():
		figure.guard()
	elif _swing.state == Swing.State.WINDUP:
		figure.draw(_swing.windup_share())
	elif _swing.state == Swing.State.RECOVERY:
		figure.strike(_swing.since_strike)
	else:
		figure.free_arms()


## The person takes the colours the plain shape tells: a fumble, a spent guard and a blow taken.
func _paint_figure(spent: bool) -> void:
	var wash: Color = Color(Color.WHITE, 0.0)
	if _swing.state == Swing.State.FUMBLE:
		wash = Color(FUMBLE_COLOR, FUMBLE_WASH)
	elif spent:
		wash = Color(SPENT_COLOR, SPENT_SHARE)
	var white: float = _flash_left / FLASH
	figure.tint(Color(Color(wash, 1.0).lerp(Color.WHITE, white), lerpf(wash.a, 1.0, white)))
	if is_beaten():
		figure.show_speed(0.0)
		figure.free_arms()
	# The whole body reels in a fumble.
	figure.pose = (
		Reel.fumbled(_swing.fumbled_for(), Swing.FUMBLE_HOLD)
		if _swing.state == Swing.State.FUMBLE
		else null
	)
	figure.slide(global_basis.inverse() * _hop_way, _slide_depth())


## How far down a person is in its slide: down at once, there for as long as the hop, and up
## evenly through the moment after it.
func _slide_depth() -> float:
	match guard.state:
		Guard.State.HOP:
			return smoothstep(0.0, SLIDE_DOWN_TIME, guard.since_hop)
		Guard.State.SPENT:
			return clampf(1.0 - (guard.since_hop - Guard.HOP_TIME) / Guard.SPENT_TIME, 0.0, 1.0)
	return 0.0


func _build_body() -> void:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_body_mesh = capsule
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
	if shown_as == &"":
		return
	figure = PersonFigure.chosen(shown_as, studio_folder, list_folder)
	if figure == null:
		return
	body.add_child(figure)
	for plain: MeshInstance3D in _stand_ins:
		plain.visible = false


func _add_mesh(mesh: PrimitiveMesh, color_of: Color, at: Vector3) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color_of
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	body.add_child(instance)
	_stand_ins.append(instance)
	_stand_in_rests.append(instance.transform)
	return material
