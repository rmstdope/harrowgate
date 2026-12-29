class_name FloatingText
extends RefCounted
## Short text that rises from a point in the world and fades.

const RISE: float = 1.6
const DURATION: float = 0.9


static func spawn(parent: Node3D, at: Vector3, text: String, color: Color) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 72
	label.outline_size = 16
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	parent.add_child(label)
	label.global_position = at
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", at.y + RISE, DURATION)
	tween.tween_property(label, "modulate:a", 0.0, DURATION)
	tween.tween_property(label, "outline_modulate:a", 0.0, DURATION)
	tween.chain().tween_callback(label.queue_free)
