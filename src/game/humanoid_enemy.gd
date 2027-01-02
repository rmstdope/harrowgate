class_name HumanoidEnemy
extends WalkingEnemy
## An enemy that walks up to the hero, warns, and rolls to hit [D17]: a red figure the hero's size
## and shape, with a weapon in its hand.

## Metres a second.
const SPEED: float = 3.5
const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const BODY_COLOR: Color = Color8(190, 62, 54)
const NOSE_COLOR: Color = Color8(60, 60, 64)
## How far towards white the warning turns it.
const PALE: float = 0.5
## How far back a stopped blow leans it, in radians.
const LEAN: float = 0.38

var weapon: EnemyWeapon
## The listed mesh of the weapon in its hand, shown when it is shown as a person. Set before
## [method show_as]. With none, or none chosen, the plain blade.
var weapon_shown_as: StringName = &""


func _init(built_from: CombatantDefinition) -> void:
	super(built_from)
	speed = SPEED
	radius = RADIUS
	height = HEIGHT
	lean = LEAN
	behaviour = _new_behaviour()
	_build_figure(BODY_COLOR, NOSE_COLOR)
	weapon = EnemyWeapon.new()
	body.add_child(weapon)


func show_as(
	listed: StringName,
	studio_folder: String = StudioProject.folder(),
	list_folder: String = MeshList.FOLDER
) -> void:
	super(listed, studio_folder, list_folder)
	if figure == null:
		return
	var made: Node3D = null
	if weapon_shown_as != &"":
		made = HeldWeapon.model_of(weapon_shown_as, studio_folder, list_folder)
	weapon.hold_in(figure.grip, made)


func _paint(white: float, alpha: float) -> void:
	super(white, alpha)
	weapon.fade(alpha)


func stand_again() -> void:
	super()
	weapon.show_behaviour(behaviour)
	_move_arms()
	_move_body()


## The person's arms do what the weapon shows: the draw in the warning, and the strike.
func _move_arms() -> void:
	if figure == null:
		return
	var since: float = behaviour.since_strike
	match behaviour.state:
		EnemyBehaviour.State.WINDUP:
			figure.draw(behaviour.elapsed / EnemyBehaviour.WINDUP * EnemyWeapon.DRAW_PACE)
		EnemyBehaviour.State.RECOVERY when since < EnemyWeapon.RETURN_FROM + EnemyWeapon.RETURN:
			figure.strike(since)
		_:
			figure.free_arms()


## The person's whole body reels in a fumble and throws its arms wide at a stopped blow.
func _move_body() -> void:
	if figure == null:
		return
	match behaviour.state:
		EnemyBehaviour.State.FUMBLE:
			figure.pose = Reel.fumbled(behaviour.elapsed, EnemyBehaviour.FUMBLE_HOLD)
		EnemyBehaviour.State.REELING:
			figure.pose = Reel.stopped(behaviour.elapsed)
		_:
			figure.pose = null


func _color_of(material: StandardMaterial3D, built: Color) -> Color:
	if material not in skin:
		return built
	match behaviour.state:
		# Beaten, it is no longer fumbling, though what it was doing stays as it was.
		EnemyBehaviour.State.FUMBLE when not is_beaten():
			return Hero.FUMBLE_COLOR
		EnemyBehaviour.State.WINDUP:
			return built.lerp(Color.WHITE, PALE)
	return built


func _wash() -> Color:
	match behaviour.state:
		EnemyBehaviour.State.FUMBLE when not is_beaten():
			return Color(Hero.FUMBLE_COLOR, Hero.FUMBLE_WASH)
		EnemyBehaviour.State.WINDUP:
			return Color(Color.WHITE, PALE)
	return super()


## The blow lands along the way it faced when the warning began. Outside it nothing is rolled.
func _strike() -> void:
	if prey.is_beaten():
		return
	if not EnemyBehaviour.reaches(global_position, facing(), prey.global_position):
		return
	var attack: Attack = Attack.roll(combatant, prey.combatant, dice)
	# Asked before the words: a parry that wears the weapon out is down once it has answered.
	var parrying: bool = prey.is_parrying()
	var defence: Defence = null
	if attack.hit != null:
		defence = prey.defend(attack.hit, global_position)
	var words: OutcomeWords = OutcomeWords.new(attack, true, null, defence, parrying)
	var over: Node3D = self if OutcomeWords.over_the_striker(attack.outcome) else prey
	words.position = over.position + Vector3.UP * Hero.WORDS_HEIGHT
	get_parent().add_child(words)
	if attack.outcome == SkillCheck.Outcome.FUMBLE:
		behaviour.fumble()
	elif attack.hit != null:
		prey.struck(attack.hit, global_position)


func _end_blow() -> void:
	weapon.trail.visible = false


## The lean of a stopped blow on the plain shape, the colour, the weapon and the person.
func _show() -> void:
	body.basis = Basis(_lean_axis, _lean_now()) if figure == null else Basis.IDENTITY
	_paint(_flash_left / FLASH, 1.0)
	weapon.show_behaviour(behaviour)
	_move_arms()
	_move_body()
