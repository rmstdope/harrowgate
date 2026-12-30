class_name Afterimage
extends MeshInstance3D
## A pale, see-through copy of a figure, left where it hopped from, that fades away.

const LIFE: float = 0.35
const ALPHA: float = 0.42
const COLOR: Color = Color("a9caf5")
## Metres the copy is inside the figure's surface all round. A copy that has not yet parted from the
## figure is then hidden in it, where one of the same size flickers against it in stripes.
const INSET: float = 0.01

var _age: float = 0.0
var _material: StandardMaterial3D = StandardMaterial3D.new()


func _init(figure: CapsuleMesh) -> void:
	_material.albedo_color = Color(COLOR, ALPHA)
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shape: CapsuleMesh = figure.duplicate()
	shape.radius -= INSET
	shape.height -= 2.0 * INSET
	shape.material = _material
	mesh = shape
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_material.albedo_color.a = ALPHA * (1.0 - _age / LIFE)
