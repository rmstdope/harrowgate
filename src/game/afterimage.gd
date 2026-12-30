class_name Afterimage
extends MeshInstance3D
## A pale, see-through copy of a figure, left where it hopped from, that fades away.

const LIFE: float = 0.35
const ALPHA: float = 0.42
const COLOR: Color = Color("a9caf5")

var _age: float = 0.0
var _material: StandardMaterial3D = StandardMaterial3D.new()


func _init(figure: CapsuleMesh) -> void:
	_material.albedo_color = Color(COLOR, ALPHA)
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh = figure.duplicate()
	(mesh as CapsuleMesh).material = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_material.albedo_color.a = ALPHA * (1.0 - _age / LIFE)
