class_name OutcomeWords
extends Label3D
## What one attack gave, as words that rise from where they appear and fade. Of two, the newer
## is drawn in front.

## Seconds the words live, and how far they rise in that time, in metres.
const LIFE: float = 0.9
const RISE: float = 1.6
## Font sizes: the middle one is the combat prototype's.
const SMALL: int = 52
const MIDDLE: int = 72
const LARGE: int = 110
const GREY: Color = Color("b9b9b9")
const YELLOW: Color = Color("ffd933")
const ORANGE: Color = Color("ffa040")
## Render priorities are bounded, so the order starts over after this many words. Far more than
## are ever up at once.
const _ORDERS: int = 60

static var _spawned: int = 0

var _age: float = 0.0
var _from: float = 0.0


func _init(attack: Attack) -> void:
	_say(attack)
	outline_modulate = Color.BLACK
	outline_size = font_size * 16 / MIDDLE
	pixel_size = 0.01
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	_spawned = (_spawned + 1) % _ORDERS
	outline_render_priority = _spawned * 2
	render_priority = _spawned * 2 + 1


## A fumble is told over the one who attacked, all else over the one attacked.
static func over_the_striker(outcome: SkillCheck.Outcome) -> bool:
	return outcome == SkillCheck.Outcome.FUMBLE


func _ready() -> void:
	_from = position.y


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	position.y = _from + RISE * _age / LIFE
	# Whole for the first half.
	var alpha: float = minf(1.0, 2.0 * (1.0 - _age / LIFE))
	modulate.a = alpha
	outline_modulate.a = alpha


func _say(attack: Attack) -> void:
	text = "Miss"
	modulate = GREY
	font_size = SMALL
	if attack.outcome == SkillCheck.Outcome.FUMBLE:
		text = "Fumble"
		modulate = ORANGE
		font_size = MIDDLE
	if attack.hit == null:
		return
	var damage: int = attack.hit.damage_past_armour()
	if damage == 0:
		text = "No damage"
	elif attack.outcome == SkillCheck.Outcome.CRITICAL:
		text = "Critical %d" % damage
		modulate = YELLOW
		font_size = LARGE
	else:
		text = str(damage)
		modulate = Color.WHITE
		font_size = MIDDLE
