class_name HeroHealth
extends Control
## The hero's health, always in the bottom left corner: a red bar with the hit points left and the
## most there can be in it, and the armour beside it. What was just lost stays pale for a moment
## and then drains away.

## Pixels of the project's picture: the bar, its black edge and the gap to the corner.
const BAR: Vector2 = Vector2(260.0, 28.0)
const EDGE: float = 2.0
const MARGIN: float = 16.0
const ARMOUR_GAP: float = 14.0
const FONT_SIZE: int = 18
const OUTLINE: int = 5
const EDGE_COLOR: Color = Color(0.0, 0.0, 0.0)
const GROUND_COLOR: Color = Color("4b1a17")
const PALE_COLOR: Color = Color("ffd9d2")
const FILL_COLOR: Color = Color("d8392b")
## Seconds what was lost stays, and the hit points a second it then drains by.
const HOLD: float = 0.3
const DRAIN: float = 12.0

## Whose health is shown.
var hero: Hero
var fill: ColorRect
var pale: ColorRect
var count: Label
var armour: Label

var _shown: int = 0
var _pale: float = 0.0
var _hold_left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGIN
	offset_right = MARGIN + BAR.x
	offset_top = -MARGIN - BAR.y
	offset_bottom = -MARGIN
	_add_rect(Vector2(-EDGE, -EDGE), BAR + Vector2(EDGE, EDGE) * 2.0, EDGE_COLOR)
	_add_rect(Vector2.ZERO, BAR, GROUND_COLOR)
	pale = _add_rect(Vector2.ZERO, BAR, PALE_COLOR)
	fill = _add_rect(Vector2.ZERO, BAR, FILL_COLOR)
	count = _add_label(Vector2.ZERO)
	count.size = BAR
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armour = _add_label(Vector2(BAR.x + ARMOUR_GAP, 0.0))


func _process(delta: float) -> void:
	if hero != null:
		refresh(hero.combatant, delta)


## Shows [param combatant] as it is, [param delta] seconds after the last time.
func refresh(combatant: Combatant, delta: float) -> void:
	var now: int = combatant.hit_points
	if now < _shown:
		_hold_left = HOLD
	else:
		_hold_left = maxf(_hold_left - delta, 0.0)
		if now > _shown:
			_pale = now
	_shown = now
	if _hold_left == 0.0:
		_pale = maxf(now, _pale - DRAIN * delta)
	fill.size.x = BAR.x * now / combatant.max_hit_points
	pale.size.x = BAR.x * _pale / combatant.max_hit_points
	count.text = "%d / %d" % [now, combatant.max_hit_points]
	armour.text = "Armour %d" % combatant.armour


func _add_rect(at: Vector2, extent: Vector2, color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.position = at
	rect.size = extent
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _add_label(at: Vector2) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.size.y = BAR.y
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", OUTLINE)
	add_child(label)
	return label
