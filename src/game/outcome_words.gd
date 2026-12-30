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
## A parry or dodge that worked.
const BLUE: Color = Color("8fd0ff")
## What an enemy's blow did to the hero.
const RED: Color = Color("ff6a55")
## Render priorities are bounded: this many words can be told apart, far more than are ever up.
const _ORDERS: int = 64

## The words that are up, oldest first.
static var _up: Array[OutcomeWords] = []

var _age: float = 0.0
var _from: float = 0.0
## Whether these tell of a blow at the hero.
var _at_hero: bool = false


## [param at_hero] for a blow at the hero, whose damage is told in red. [param unrolled] is the hit
## of a blow with no attack roll, and then there is no [param attack]. [param defence] is the parry
## or dodge rolled against either, if one was. [param parrying] says the parry was up, and so which
## it was. Neither an [param attack] nor [param unrolled] is the worn-out weapon.
func _init(
	attack: Attack,
	at_hero: bool = false,
	unrolled: Hit = null,
	defence: Defence = null,
	parrying: bool = false
) -> void:
	_at_hero = at_hero
	var hit: Hit = unrolled
	if attack != null:
		hit = attack.hit
		_say(attack.outcome, hit)
	elif hit != null:
		_say(SkillCheck.Outcome.SUCCESS, hit)
	else:
		text = "Weapon worn out"
		modulate = ORANGE
		font_size = MIDDLE
	if defence != null:
		_say_defence(hit, defence, parrying)
	elif parrying and hit != null and not hit.can_be_parried and hit.damage_past_armour() > 0:
		text = "Cannot be parried %s" % text
	outline_modulate = Color.BLACK
	outline_size = font_size * 16 / MIDDLE
	pixel_size = 0.01
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	_up.append(self)
	_order()


## The words of a monster's blow at the hero, which is never a miss, a critical or a fumble.
static func of_blow(hit: Hit, defence: Defence = null, parrying: bool = false) -> OutcomeWords:
	return OutcomeWords.new(null, true, hit, defence, parrying)


## The words for a weapon with nothing left to parry with.
static func worn_out() -> OutcomeWords:
	return OutcomeWords.new(null)


## A fumble is told over the one who attacked, all else over the one attacked.
static func over_the_striker(outcome: SkillCheck.Outcome) -> bool:
	return outcome == SkillCheck.Outcome.FUMBLE


func _ready() -> void:
	_from = position.y


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_up.erase(self)


## Numbers the words that are up by their age, so that the newer is always in front.
static func _order() -> void:
	for index: int in _up.size():
		var place: int = mini(index, _ORDERS - 1)
		_up[index].outline_render_priority = place * 2
		_up[index].render_priority = place * 2 + 1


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


func _say(outcome: SkillCheck.Outcome, hit: Hit) -> void:
	text = "Miss"
	modulate = GREY
	font_size = SMALL
	if outcome == SkillCheck.Outcome.FUMBLE:
		text = "Fumble"
		modulate = ORANGE
		font_size = MIDDLE
	if hit == null:
		return
	var damage: int = hit.damage_past_armour()
	if damage == 0:
		text = "No damage"
	elif outcome == SkillCheck.Outcome.CRITICAL:
		text = "Critical %d" % damage
		modulate = RED if _at_hero else YELLOW
		font_size = LARGE
	else:
		text = str(damage)
		modulate = RED if _at_hero else Color.WHITE
		font_size = MIDDLE


## What a parry or dodge made of a blow that landed. Armour taking all of a failed one is told as
## ever.
func _say_defence(hit: Hit, defence: Defence, parried: bool) -> void:
	if defence.stopped_the_hit():
		text = "Parried" if parried else "Dodged"
		modulate = BLUE
		font_size = MIDDLE
	elif hit.damage_past_armour() > 0:
		text = "%s failed %s" % ["Parry" if parried else "Dodge", text]
