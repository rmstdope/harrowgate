class_name Afterimage
extends Node3D
## A pale, see-through copy of a figure, left where it hopped from, that fades away. Of the plain
## shape it is the shape filled, of a person their outline glowing at the edges.

const LIFE: float = 0.35
const COLOR: Color = Color("a9caf5")
## How solid the copy of the plain shape starts.
const ALPHA: float = 0.42
## Metres the copy is inside the figure's surface all round. A copy that has not yet parted from the
## figure is then hidden in it, where one of the same size flickers against it in stripes.
const INSET: float = 0.01
## How solid a person's copy starts: seen head on, what its edges add, and how fast they fall off.
const INSIDE: float = 0.09
const EDGE: float = 1.05
const FALL_OFF: float = 2.0
## The most copies of one hop that are drawn in order, and the priority of the farthest. Above
## 0, so that a copy is drawn after the other see-through things and hides none of them.
const RANKS: int = 8
const FIRST_PRIORITY: int = 10
## Pulls the surface of a person's copy in.
const PULL_IN: String = """
uniform float inset;
void vertex() {
	VERTEX -= NORMAL * inset;
}
"""
## Writes how near the copy is at each pixel and colours nothing, as in
## [constant PersonFigure.DEPTH_SHADER], so that only its nearest surface then shows.
const DEPTH_SHADER: String = (
	"""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;
void fragment() {
	ALPHA = 0.0;
}
"""
	+ PULL_IN
)
const GLOW_SHADER: String = (
	"""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color;
uniform float inside;
uniform float edge;
uniform float fall_off;
uniform float solid;
void fragment() {
	float turned = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	ALBEDO = color;
	ALPHA = clamp(inside + edge * pow(turned, fall_off), 0.0, 1.0) * solid;
}
"""
	+ PULL_IN
)

static var _depth_shader: Shader
static var _glow_shader: Shader

var _age: float = 0.0
## The plain shape's material, or a person's glow materials.
var _flat: StandardMaterial3D
var _glows: Array[ShaderMaterial] = []
## The skeleton a person's copy is to be placed as, and the priority it is drawn at.
var _still: Skeleton3D
var _priority: int = 0


## The copy of the plain shape [param figure], to be placed at its middle.
static func of_shape(figure: CapsuleMesh) -> Afterimage:
	var copy: Afterimage = Afterimage.new()
	copy._flat = StandardMaterial3D.new()
	copy._flat.albedo_color = Color(COLOR, ALPHA)
	copy._flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	copy._flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shape: CapsuleMesh = figure.duplicate()
	shape.radius -= INSET
	shape.height -= 2.0 * INSET
	shape.material = copy._flat
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = shape
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.add_child(instance)
	return copy


## The copy of [param figure] as it stands and is posed now, where it is. [param rank] says which
## of the copies of a hop it is drawn over: those of a lower rank. It needs no placing.
static func of_person(figure: PersonFigure, rank: int) -> Afterimage:
	var copy: Afterimage = Afterimage.new()
	copy.top_level = true
	copy._priority = FIRST_PRIORITY + 2 * clampi(rank, 0, RANKS - 1)
	copy._still = figure.still()
	copy._still.transform = figure.skeleton_transform()
	copy.add_child(copy._still)
	return copy


func _ready() -> void:
	if _still == null:
		return
	for skin: MeshInstance3D in _still.find_children("*", "MeshInstance3D", false, false):
		var inset: float = INSET / skin.global_basis.get_scale().x
		var depth: ShaderMaterial = _depth_material(inset)
		var glow: ShaderMaterial = _glow_material(inset)
		depth.next_pass = glow
		skin.material_override = depth
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glows.append(glow)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var left: float = 1.0 - _age / LIFE
	if _flat != null:
		_flat.albedo_color.a = ALPHA * left
	for glow: ShaderMaterial in _glows:
		glow.set_shader_parameter("solid", left)


func _depth_material(inset: float) -> ShaderMaterial:
	if _depth_shader == null:
		_depth_shader = Shader.new()
		_depth_shader.code = DEPTH_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _depth_shader
	material.render_priority = _priority
	material.set_shader_parameter("inset", inset)
	return material


func _glow_material(inset: float) -> ShaderMaterial:
	if _glow_shader == null:
		_glow_shader = Shader.new()
		_glow_shader.code = GLOW_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _glow_shader
	material.render_priority = _priority + 1
	material.set_shader_parameter("inset", inset)
	material.set_shader_parameter("color", COLOR)
	material.set_shader_parameter("inside", INSIDE)
	material.set_shader_parameter("edge", EDGE)
	material.set_shader_parameter("fall_off", FALL_OFF)
	material.set_shader_parameter("solid", 1.0)
	return material
