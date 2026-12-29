class_name Enemy
extends StaticBody3D
## One the party fights, as it stands in a location: what it is comes from its definition under
## data/ [D73], and this shows what the rules core has done to it. A subclass gives it its meshes,
## under [member body], each with its own material.

## Seconds: the white flash of a hit that hurt, the fall, and after the blow when the fading
## begins and when it is gone.
const FLASH: float = 0.2
const FALL: float = 0.35
const FADE_FROM: float = 0.4
const GONE: float = 0.8
## How far over it falls, in radians.
const FALLEN: float = 1.45
const BAR_HEIGHT: float = 2.2

var definition: CombatantDefinition
## The enemy as the rules core knows it.
var combatant: Combatant
## What falls: the meshes hang under it, its origin at the foot.
var body: Node3D
var health_bar: HealthBar

var _flash_left: float = 0.0
## Seconds since the blow that beat it, or -1 while it stands.
var _fallen_for: float = -1.0
## The level axis it tips over, in its own space.
var _axis: Vector3 = Vector3.RIGHT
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
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh: PrimitiveMesh = (node as MeshInstance3D).mesh
		var material: StandardMaterial3D = mesh.material
		_colors[material] = material.albedo_color


## Out of the fight from the moment it falls.
func is_beaten() -> bool:
	return combatant.hit_points == 0


## Takes [param hit], which was rolled against [member combatant], from a striker at [param from].
func struck(hit: Hit, from: Vector3) -> void:
	if hit.apply() <= 0:
		return
	_flash_left = FLASH
	_paint(1.0, 1.0)
	health_bar.show_share(float(combatant.hit_points) / float(combatant.max_hit_points))
	health_bar.visible = not is_beaten()
	if is_beaten():
		_fall(from)


func stand_again() -> void:
	combatant = definition.build()
	_fallen_for = -1.0
	_flash_left = 0.0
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
	if _fallen_for >= 0.0:
		_fallen_for += delta
		# Slow to start, as a thing falls.
		var share: float = minf(_fallen_for / FALL, 1.0)
		body.basis = Basis(_axis, FALLEN * share * share)
		if _fallen_for >= FADE_FROM:
			_set_fading(true)
			alpha = clampf(1.0 - (_fallen_for - FADE_FROM) / (GONE - FADE_FROM), 0.0, 1.0)
		visible = _fallen_for < GONE
	if flashing or _fallen_for >= 0.0:
		_paint(_flash_left / FLASH, alpha)


func _fall(from: Vector3) -> void:
	_fallen_for = 0.0
	collision_layer = 0
	var away: Vector3 = global_position - from
	away.y = 0.0
	if away.is_zero_approx():
		away = Vector3.FORWARD
	_axis = (global_basis.inverse() * Vector3.UP.cross(away)).normalized()


func _paint(white: float, alpha: float) -> void:
	for material: StandardMaterial3D in _colors:
		var color: Color = _colors[material].lerp(Color.WHITE, white)
		color.a = alpha
		material.albedo_color = color


func _set_fading(fading: bool) -> void:
	for material: StandardMaterial3D in _colors:
		material.transparency = (
			BaseMaterial3D.TRANSPARENCY_ALPHA if fading else BaseMaterial3D.TRANSPARENCY_DISABLED
		)
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if fading
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)
