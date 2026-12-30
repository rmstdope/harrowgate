class_name AttackMark
extends Node3D
## The circle a monster's blow will land in [D17], flat on the floor: pale with a sharp edge,
## filling from the middle, brighter just before it is full, and white for a moment as the blow
## lands. It stays where it began. Whoever owns it says how far it has filled.

## Metres from the middle to the edge, and those of the bright edge and of the dark line either
## side of it.
const RADIUS: float = 3.0
const EDGE: float = 0.09
const DARK_LINE: float = 0.035
## Seconds the white flash takes to fade.
const FLASH: float = 0.25
## Above the floor, and under the lock-on ring.
const LIFT: float = 0.01
## Drawn before all else that is see-through, so that it lies under it.
const PRIORITY: int = -20

const PALE_COLOR: Color = Color8(230, 38, 26, 51)
const FILL_COLOR: Color = Color8(230, 38, 26, 115)
const LATE_COLOR: Color = Color8(255, 60, 30, 158)
const EDGE_COLOR: Color = Color8(255, 74, 53)
const LATE_EDGE_COLOR: Color = Color8(255, 208, 196)
const DARK_COLOR: Color = Color8(60, 0, 0, 140)
const FLASH_COLOR: Color = Color8(255, 240, 230, 217)

const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool filling = false;
uniform float share = 0.0;
uniform bool late = false;
uniform float flash = 0.0;
uniform float floor_half = 1000000.0;
uniform float radius;
uniform float edge;
uniform float dark_line;
uniform vec4 pale_color : source_color;
uniform vec4 fill_color : source_color;
uniform vec4 late_color : source_color;
uniform vec4 edge_color : source_color;
uniform vec4 late_edge_color : source_color;
uniform vec4 dark_color : source_color;
uniform vec4 flash_color : source_color;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How much of the pixel lies within [param limit] of the middle.
float within(float far, float limit, float pixel) {
	return clamp((limit - far) / pixel + 0.5, 0.0, 1.0);
}

vec4 over(vec4 under, vec4 top, float cover) {
	float a = top.a * cover;
	float alpha = a + under.a * (1.0 - a);
	vec3 rgb = (top.rgb * a + under.rgb * under.a * (1.0 - a)) / max(alpha, 0.0001);
	return vec4(rgb, alpha);
}

void fragment() {
	// The floor only: nothing beyond it, past the walls.
	if (max(abs(world.x), abs(world.z)) > floor_half) {
		discard;
	}
	float far = distance(world.xz, NODE_POSITION_WORLD.xz);
	float pixel = max(fwidth(far), 0.0001);
	vec4 color = vec4(0.0);
	if (filling) {
		color = over(color, pale_color, within(far, radius, pixel));
		color = over(color, late ? late_color : fill_color, within(far, radius * share, pixel));
		float off = abs(far - radius);
		color = over(color, dark_color, within(off, edge / 2.0 + dark_line, pixel));
		color = over(color, late ? late_edge_color : edge_color, within(off, edge / 2.0, pixel));
	}
	color = over(color, flash_color, flash * within(far, radius, pixel));
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
"""

## Whether it shows a blow on its way.
var filling: bool = false
## How much of it is filled, from 0 to 1, and whether the blow is about to land.
var share: float = 0.0
var late: bool = false
## The floor it may lie on reaches this far from the middle of the location, in metres.
var floor_half: float = 1000000.0:
	set(value):
		floor_half = value
		material.set_shader_parameter(&"floor_half", value)
var material: ShaderMaterial = ShaderMaterial.new()

var _flash_left: float = 0.0


func _init() -> void:
	top_level = true
	visible = false
	var shader: Shader = Shader.new()
	shader.code = SHADER
	material.shader = shader
	material.render_priority = PRIORITY
	var parameters: Dictionary[StringName, Variant] = {
		&"radius": RADIUS,
		&"edge": EDGE,
		&"dark_line": DARK_LINE,
		&"pale_color": PALE_COLOR,
		&"fill_color": FILL_COLOR,
		&"late_color": LATE_COLOR,
		&"edge_color": EDGE_COLOR,
		&"late_edge_color": LATE_EDGE_COLOR,
		&"dark_color": DARK_COLOR,
		&"flash_color": FLASH_COLOR,
	}
	for parameter: StringName in parameters:
		material.set_shader_parameter(parameter, parameters[parameter])
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = Vector2.ONE * (RADIUS + EDGE) * 2.0
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	_show_state()


## Whether the circle round [param middle] takes in [param point], both on the floor.
static func covers(middle: Vector3, point: Vector3) -> bool:
	var way: Vector3 = point - middle
	way.y = 0.0
	return way.length() <= RADIUS + 0.001


## Shows the whole circle round [param at], with nothing filled yet.
func begin(at: Vector3) -> void:
	position = Vector3(at.x, LIFT, at.z)
	_flash_left = 0.0
	filling = true
	fill(0.0, false)


func fill(filled: float, about_to_land: bool) -> void:
	share = filled
	late = about_to_land
	_show_state()


## The blow lands: the circle goes white and fades.
func flash() -> void:
	filling = false
	_flash_left = FLASH
	_show_state()


## The blow on its way will not land. A flash already showing goes on.
func cancel() -> void:
	if not filling:
		return
	filling = false
	_show_state()


func clear() -> void:
	filling = false
	_flash_left = 0.0
	_show_state()


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_show_state()


func _show_state() -> void:
	visible = filling or _flash_left > 0.0
	material.set_shader_parameter(&"filling", filling)
	material.set_shader_parameter(&"share", share)
	material.set_shader_parameter(&"late", late)
	material.set_shader_parameter(&"flash", _flash_left / FLASH)
