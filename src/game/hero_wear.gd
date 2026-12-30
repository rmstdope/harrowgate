class_name HeroWear
extends Control
## How much the hero's weapon has left, always just above the health bar: a blue bar with the
## numbers beside it, whose edge blinks orange when the weapon is said to be worn out.

## Pixels of the project's picture: the bar's height and the gap down to the health bar.
const HEIGHT: float = 20.0
const GAP: float = 10.0
const GROUND_COLOR: Color = Color("1b2c40")
const FILL_COLOR: Color = Color("5b9bd5")
## Seconds the edge blinks for, and each of its halves.
const BLINK: float = 0.9
const BLINK_HALF: float = 0.15

## Whose weapon is shown.
var hero: Hero
var edge: ColorRect
var fill: ColorRect
var count: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	var bottom: float = -HeroHealth.MARGIN - HeroHealth.BAR.y - GAP
	offset_left = HeroHealth.MARGIN
	offset_right = HeroHealth.MARGIN + HeroHealth.BAR.x
	offset_top = bottom - HEIGHT
	offset_bottom = bottom
	var rim: Vector2 = Vector2.ONE * HeroHealth.EDGE
	var bar: Vector2 = Vector2(HeroHealth.BAR.x, HEIGHT)
	edge = _add_rect(-rim, bar + rim * 2.0, HeroHealth.EDGE_COLOR)
	_add_rect(Vector2.ZERO, bar, GROUND_COLOR)
	fill = _add_rect(Vector2.ZERO, bar, FILL_COLOR)
	count = Label.new()
	count.position = Vector2(HeroHealth.BAR.x + HeroHealth.ARMOUR_GAP, 0.0)
	count.size.y = HEIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", HeroHealth.FONT_SIZE)
	count.add_theme_color_override("font_color", Color.WHITE)
	count.add_theme_color_override("font_outline_color", Color.BLACK)
	count.add_theme_constant_override("outline_size", HeroHealth.OUTLINE)
	add_child(count)


func _process(_delta: float) -> void:
	if hero != null:
		refresh(hero.combatant.weapon, hero.since_worn_out)


## Shows [param weapon] as it is, [param since_told] seconds after it was last said to be worn out.
func refresh(weapon: Weapon, since_told: float) -> void:
	fill.size.x = HeroHealth.BAR.x * weapon.durability / weapon.max_durability
	count.text = "Weapon %d / %d" % [weapon.durability, weapon.max_durability]
	var lit: bool = since_told < BLINK and int(since_told / BLINK_HALF) % 2 == 0
	edge.color = OutcomeWords.ORANGE if lit else HeroHealth.EDGE_COLOR


func _add_rect(at: Vector2, extent: Vector2, color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.position = at
	rect.size = extent
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect
