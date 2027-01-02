class_name Enemy
extends CharacterBody3D
## One the party fights, as it stands in a location: what it is comes from its definition under
## data/ [D73], and this shows what the rules core has done to it. A subclass gives it its meshes,
## under [member body], each with its own material. Those that flash white are its skin.

## Seconds: the white flash of a hit that hurt, and after the blow that beats it when the fading
## begins and when it is gone.
const FLASH: float = 0.2
const FADE_FROM: float = 0.4
const GONE: float = 0.8
const BAR_HEIGHT: float = 2.2

var definition: CombatantDefinition
## The enemy as the rules core knows it.
var combatant: Combatant
## What falls: the meshes hang under it, its origin at the foot.
var body: Node3D
var health_bar: HealthBar
## Metres from its middle to the lock-on ring round it.
var ring_radius: float = LockMark.RADIUS
## The materials of its own colour, set by the subclass.
var skin: Array[StandardMaterial3D] = []
## The person it is shown as, or null while its plain shape stands in.
var figure: PersonFigure
## What a hit does to its person's upper body.
var jolt: Jolt = Jolt.new()
## The plain shape, which is hidden while a person is shown and still carries its colour.
var stand_ins: Array[MeshInstance3D] = []

var _flash_left: float = 0.0
## Seconds since the blow that beat it, or -1 while it stands.
var _fallen_for: float = -1.0
## The level axis it tips over, in its own space.
var _axis: Vector3 = Vector3.RIGHT
## How the whole of it was turned as it fell.
var _fell_from: Quaternion = Quaternion.IDENTITY
## The colour of each material, as built.
var _colors: Dictionary[StandardMaterial3D, Color] = {}


func _init(built_from: CombatantDefinition) -> void:
	definition = built_from
	combatant = definition.build()
	body = Node3D.new()
	add_child(body)
	health_bar = HealthBar.new()
	health_bar.position.y = BAR_HEIGHT
	health_bar.visible = false
	add_child(health_bar)


func _ready() -> void:
	axis_lock_linear_y = true
	for mesh: PrimitiveMesh in _solids().map(_mesh_of):
		var material: StandardMaterial3D = mesh.material
		_colors[material] = material.albedo_color


## Shows it as the person Content Studio has chosen for the listed mesh [param listed], and as its
## plain shape while none is chosen or the choice cannot be shown. Called before it enters the
## tree, and decided once.
func show_as(
	listed: StringName,
	studio_folder: String = StudioProject.folder(),
	list_folder: String = MeshList.FOLDER
) -> void:
	figure = PersonFigure.chosen(listed, studio_folder, list_folder)
	if figure == null:
		return
	body.add_child(figure)
	for shape: MeshInstance3D in stand_ins:
		shape.visible = false


## Out of the fight from the moment it falls.
func is_beaten() -> bool:
	return combatant.hit_points == 0


## Takes [param hit], which was rolled against [member combatant], from a striker at [param from].
func struck(hit: Hit, from: Vector3, critical: bool = false) -> void:
	# Asked before the hit changes anything.
	var jolted: bool = _takes_jolt(critical)
	if hit.apply() <= 0:
		return
	_flash_left = FLASH
	_paint(1.0, 1.0)
	health_bar.show_share(float(combatant.hit_points) / float(combatant.max_hit_points))
	health_bar.visible = not is_beaten()
	if is_beaten():
		_fall(from)
	elif jolted:
		jolt.hit(Topple.away(self, from), _jolt_size())


func stand_again() -> void:
	combatant = definition.build()
	_fallen_for = -1.0
	_flash_left = 0.0
	jolt.clear()
	if figure != null:
		figure.jolt(Vector3.ZERO, Vector3.ZERO)
		figure.stand_up()
	body.basis = Basis.IDENTITY
	visible = true
	collision_layer = 1
	health_bar.visible = false
	_paint(0.0, 1.0)
	_set_fading(false)


func _physics_process(delta: float) -> void:
	var flashing: bool = _flash_left > 0.0
	_flash_left = maxf(_flash_left - delta, 0.0)
	var alpha: float = 1.0
	jolt.advance(delta)
	if figure != null:
		var into: Basis = figure.global_basis.orthonormalized().inverse()
		figure.jolt(into * jolt.trunk(), into * jolt.head())
	if _fallen_for >= 0.0:
		_fallen_for += delta
		_lie_down()
		if _fallen_for >= FADE_FROM:
			_set_fading(true)
			alpha = clampf(1.0 - (_fallen_for - FADE_FROM) / (GONE - FADE_FROM), 0.0, 1.0)
		visible = _fallen_for < GONE
	if flashing or _fallen_for >= 0.0:
		_paint(_flash_left / FLASH, alpha)


func _fall(from: Vector3) -> void:
	_fallen_for = 0.0
	collision_layer = 0
	_axis = Topple.axis(self, from)
	_fell_from = body.basis.orthonormalized().get_rotation_quaternion()
	if figure != null:
		# In the space the figure ends in: a lean it is in goes as it falls.
		figure.fall(global_basis.orthonormalized().inverse() * Topple.away(self, from))
		figure.free_arms()


## A person goes limp where the plain shape tips over.
func _lie_down() -> void:
	if figure == null:
		body.basis = Topple.tilt(_axis, _fallen_for)
		return
	figure.fall_at(_fallen_for)
	# A lean it fell out of goes as it does.
	var share: float = minf(_fallen_for / Topple.FALL, 1.0)
	body.basis = Basis(_fell_from.slerp(Quaternion.IDENTITY, share))


## Whether a hit that hurts, and does not beat it, jolts its person.
func _takes_jolt(_critical: bool) -> bool:
	return true


## How far a hit throws it, as a share of how far it throws a person of the hero's size.
func _jolt_size() -> float:
	return 1.0


## The colour [param material] has when nothing flashes or fades it, [param built] being its
## colour as built.
func _color_of(_material: StandardMaterial3D, built: Color) -> Color:
	return built


## The colour laid over the person it is shown as when nothing flashes it, as far as its alpha
## says: what [method _color_of] tells on the plain shape.
func _wash() -> Color:
	return Color(Color.WHITE, 0.0)


func _paint(white: float, alpha: float) -> void:
	for material: StandardMaterial3D in _colors:
		var color: Color = _color_of(material, _colors[material])
		if material in skin:
			color = color.lerp(Color.WHITE, white)
		color.a = alpha
		material.albedo_color = color
	if figure != null:
		var wash: Color = _wash()
		figure.tint(Color(Color(wash, 1.0).lerp(Color.WHITE, white), lerpf(wash.a, 1.0, white)))
		figure.fade(alpha)


func _set_fading(fading: bool) -> void:
	for material: StandardMaterial3D in _colors:
		material.transparency = (
			BaseMaterial3D.TRANSPARENCY_ALPHA if fading else BaseMaterial3D.TRANSPARENCY_DISABLED
		)
	for node: MeshInstance3D in _solids():
		node.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if fading
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)


## The meshes under [member body] that are plain solid things: not a weapon's trail, and not a
## person or a weapon made in Content Studio, which are washed and faded by their own means.
func _solids() -> Array:
	return body.find_children("*", "MeshInstance3D", true, false).filter(
		func(node: Node) -> bool: return (node as MeshInstance3D).mesh is PrimitiveMesh
	)


static func _mesh_of(node: MeshInstance3D) -> PrimitiveMesh:
	return node.mesh as PrimitiveMesh
