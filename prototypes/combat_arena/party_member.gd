class_name ArenaPartyMember
extends CharacterBody3D
## A member of the party: the attack, parry and dodge [D16, D18], hit points, and dying with
## death rolls and the save [D20, D65]. The hero and the companion differ only in who decides
## what they do.

## Emitted with a line of text for every roll the member makes.
signal roll_reported(text: String)
## Emitted when anything shown about the member changes.
signal changed
## Emitted when the member is dead.
signal died

enum State { READY, WINDUP, RECOVERY, PARRY, DODGE, DEFENCE_RECOVERY, DYING, DEAD }
enum HitResult { LANDED, PARRIED, DODGED }
## The six attributes. Each has one condition, named after it until the navigator names them.
enum Attribute { STRENGTH, CONSTITUTION, AGILITY, INTELLIGENCE, WILLPOWER, CHARISMA }

const RADIUS: float = 0.5
const HEIGHT: float = 1.8
const FUMBLE_COLOR: Color = Color(0.9, 0.6, 0.2)
const PARRY_COLOR: Color = Color(0.3, 0.9, 0.9)
const DODGE_COLOR: Color = Color(0.65, 0.9, 0.45)
const SPENT_COLOR: Color = Color(0.2, 0.28, 0.42)
const DYING_COLOR: Color = Color(0.55, 0.55, 0.55)
const DEAD_COLOR: Color = Color(0.12, 0.12, 0.12)
const GOOD_TEXT: Color = Color(0.5, 1.0, 0.6)
const BAD_TEXT: Color = Color(0.9, 0.15, 0.1)
const ATTRIBUTE_NAMES: PackedStringArray = [
	"strength", "constitution", "agility", "intelligence", "willpower", "charisma"
]

## Placeholder name, shown with the member's rolls.
var title: String = "Member"
var body_color: Color = Color(0.25, 0.5, 0.8)
var dice: Dice
## The node whose children are the enemies an attack can reach.
var enemies: Node3D
## The node whose children are the party's members.
var party: Node3D
## Unit vector on the ground plane that the member aims along.
var facing: Vector3 = Vector3.FORWARD
var max_hit_points: int = ArenaTuning.HERO_HIT_POINTS
var hit_points: int = ArenaTuning.HERO_HIT_POINTS
var armour: int = ArenaTuning.HERO_ARMOUR
var weapon_skill: int = ArenaTuning.HERO_WEAPON_SKILL
var evade_skill: int = ArenaTuning.HERO_EVADE_SKILL
var constitution: int = ArenaTuning.HERO_CONSTITUTION
var durability: int = ArenaTuning.HERO_WEAPON_DURABILITY
var state: State = State.READY
## While true, a failed attack, parry or dodge roll is re-rolled once, and the re-roll gives a
## condition [D30].
var exerting: bool = false
## The attributes whose condition the member has.
var conditions: Array[Attribute] = []
var death_successes: int = 0
var death_failures: int = 0
## Seconds an ally has stood guard over this dying member without being hit.
var save_progress: float = 0.0
## Counts the hits that have landed, so a guarding ally can be seen to have been hit.
var hits_taken: int = 0

var _state_left: float = 0.0
var _fumbled: bool = false
var _dodge_direction: Vector3 = Vector3.ZERO
var _death_roll_left: float = 0.0
var _saver: ArenaPartyMember
var _saver_hits: int = 0
var _material: StandardMaterial3D
var _body: MeshInstance3D
var _weapon: MeshInstance3D
var _status: Label3D


func _ready() -> void:
	axis_lock_linear_y = true
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_material = StandardMaterial3D.new()
	_material.albedo_color = body_color
	capsule.material = _material
	_body = MeshInstance3D.new()
	_body.mesh = capsule
	_body.position.y = HEIGHT / 2.0
	add_child(_body)

	# A nose, so the facing can be read from above.
	var nose: MeshInstance3D = _box(Vector3(0.25, 0.25, 0.5), Color(0.9, 0.9, 0.95))
	nose.position = Vector3(0.0, HEIGHT * 0.75, -RADIUS)
	add_child(nose)

	_weapon = _box(Vector3(0.15, 0.15, 1.0), Color(0.85, 0.85, 0.6))
	_weapon.visible = false
	add_child(_weapon)

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)

	_status = Label3D.new()
	_status.font_size = 40
	_status.outline_size = 10
	_status.pixel_size = 0.01
	_status.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status.no_depth_test = true
	_status.position.y = HEIGHT + 0.3
	add_child(_status)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if state == State.DYING:
		_tick_dying(delta)
		return
	var direction: Vector3 = _wanted_direction()
	if state == State.DODGE:
		velocity = _dodge_direction * (ArenaTuning.DODGE_DISTANCE / ArenaTuning.DODGE_WINDOW)
	elif state == State.READY:
		velocity = direction * _speed()
	else:
		velocity = direction * _speed() * ArenaTuning.ATTACK_MOVE_FACTOR
	move_and_slide()
	_update_facing(direction)
	rotation.y = atan2(-facing.x, -facing.z)
	_act(direction)
	_tick_state(delta)


func is_up() -> bool:
	return state != State.DYING and state != State.DEAD


## Starts the wind-up of an attack, if the member is ready.
func begin_attack() -> void:
	if state == State.READY:
		_enter(State.WINDUP, ArenaTuning.ATTACK_WINDUP)


## Resolves one attack against the nearest enemy in reach. Returns null when nothing is in reach.
func strike() -> StandInRules.AttackResult:
	var target: ArenaEnemy = _target_in_reach()
	if target == null:
		return null
	var to_hit: StandInRules.CheckResult = _roll(weapon_skill, Attribute.STRENGTH, true)
	var result: StandInRules.AttackResult = StandInRules.attack_with(
		to_hit, dice, ArenaTuning.HERO_DAMAGE_COUNT, ArenaTuning.HERO_DAMAGE_SIDES, target.armour
	)
	var above: Vector3 = target.global_position + Vector3.UP * (target.height + 0.8)
	var parent: Node3D = _world()
	var outcome: String = ""
	match result.outcome:
		StandInRules.Outcome.CRITICAL:
			outcome = "critical, %d damage" % result.damage
			FloatingText.spawn(parent, above, "Critical %d" % result.damage, Color(1.0, 0.85, 0.2))
		StandInRules.Outcome.SUCCESS:
			outcome = "hit, %d damage" % result.damage
			FloatingText.spawn(parent, above, str(result.damage), Color.WHITE)
		StandInRules.Outcome.FAILURE:
			outcome = "miss"
			FloatingText.spawn(parent, above, "Miss", Color(0.7, 0.7, 0.7))
		StandInRules.Outcome.FUMBLE:
			outcome = "fumble"
			_say("Fumble", FUMBLE_COLOR)
	target.take_damage(result.damage)
	_report("attack, %s: %s" % [_rolled_text(to_hit, weapon_skill), outcome])
	return result


## Opens the parry window. Does nothing when the weapon is worn out.
func begin_parry() -> void:
	if durability <= 0:
		_say("Weapon worn out", BAD_TEXT)
		return
	_enter(State.PARRY, ArenaTuning.PARRY_WINDOW)


## Opens the dodge window and hops along [param direction], or backwards when it is zero.
func begin_dodge(direction: Vector3) -> void:
	_dodge_direction = -facing
	if direction.length() > 0.01:
		_dodge_direction = direction.normalized()
	_enter(State.DODGE, ArenaTuning.DODGE_WINDOW)


## An enemy's hit reaches the hero, with armour already taken off [param damage]. If a parry or
## dodge window is open, the defence is rolled; a failed roll means the hit lands [D18]. A
## critical cannot be defended [D62].
func receive_hit(damage: int, critical: bool = false) -> HitResult:
	if not is_up():
		return HitResult.LANDED
	var prefix: String = "Critical " if critical else ""
	var defending: bool = state == State.PARRY or state == State.DODGE
	if defending and critical:
		prefix = "Cannot be defended "
	elif defending and (state == State.DODGE or durability > 0):
		var parrying: bool = state == State.PARRY
		var skill: int = weapon_skill if parrying else evade_skill
		var attribute: Attribute = Attribute.STRENGTH if parrying else Attribute.AGILITY
		var check: StandInRules.CheckResult = _roll(skill, attribute, true)
		if parrying:
			durability -= 1
			changed.emit()
		var defence: String = "Parry" if parrying else "Dodge"
		var report: String = "%s, %s: " % [defence.to_lower(), _rolled_text(check, skill)]
		if check.succeeded():
			_say("Parried" if parrying else "Dodged", GOOD_TEXT)
			_report(report + "success")
			return HitResult.PARRIED if parrying else HitResult.DODGED
		_report(report + "failure, the hit lands")
		prefix = defence + " failed "
	_say("%s-%d" % [prefix, damage], BAD_TEXT)
	hits_taken += 1
	take_damage(damage)
	return HitResult.LANDED


## Takes damage that armour has already been taken off. At zero hit points the member is dying.
func take_damage(amount: int) -> void:
	if amount <= 0 or not is_up():
		return
	hit_points = maxi(hit_points - amount, 0)
	if hit_points == 0:
		_start_dying()
		changed.emit()
		return
	changed.emit()
	_material.albedo_color = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_material, "albedo_color", _state_color(), 0.2)


## Makes one death roll against constitution. A critical counts as two successes and a fumble
## as two failures. Three successes bring the member back at 1 hit point; three failures kill
## [D65].
func death_roll() -> void:
	if state != State.DYING:
		return
	var check: StandInRules.CheckResult = _roll(constitution, Attribute.CONSTITUTION, false)
	var outcome: String = ""
	match check.outcome:
		StandInRules.Outcome.CRITICAL:
			death_successes += 2
			outcome = "critical, two successes"
		StandInRules.Outcome.SUCCESS:
			death_successes += 1
			outcome = "success"
		StandInRules.Outcome.FAILURE:
			death_failures += 1
			outcome = "failure"
		StandInRules.Outcome.FUMBLE:
			death_failures += 2
			outcome = "fumble, two failures"
	_report("death roll, %s: %s" % [_rolled_text(check, constitution), outcome])
	if death_successes >= ArenaTuning.DEATH_ROLLS_NEEDED:
		revive("Pulled through")
	elif death_failures >= ArenaTuning.DEATH_ROLLS_NEEDED:
		die()
	else:
		_say("Death roll: %s" % outcome, GOOD_TEXT if check.succeeded() else BAD_TEXT)
		_show_status()


## Ends dying: the member is up again at 1 hit point.
func revive(why: String) -> void:
	hit_points = 1
	_stand_up()
	_say(why, GOOD_TEXT)
	changed.emit()


func die() -> void:
	_enter(State.DEAD, 0.0)
	_say("Dead", BAD_TEXT)
	_show_status()
	changed.emit()
	died.emit()


## Back to full hit points, with a whole weapon, no conditions, and ready to act.
func restore() -> void:
	conditions.clear()
	hit_points = max_hit_points
	durability = ArenaTuning.HERO_WEAPON_DURABILITY
	_stand_up()
	changed.emit()


## The direction the member wants to move in, at most one long. Decided by the subclass.
func _wanted_direction() -> Vector3:
	return Vector3.ZERO


## Sets [member facing]. Decided by the subclass.
func _update_facing(_move_direction: Vector3) -> void:
	pass


## Starts an attack, parry or dodge when the member wants one. Decided by the subclass.
func _act(_move_direction: Vector3) -> void:
	pass


func _speed() -> float:
	return ArenaTuning.HERO_SPEED


func _start_dying() -> void:
	exerting = false
	death_successes = 0
	death_failures = 0
	save_progress = 0.0
	_saver = null
	_death_roll_left = ArenaTuning.DEATH_ROLL_INTERVAL
	velocity = Vector3.ZERO
	_enter(State.DYING, 0.0)
	# Lying down, and out of everyone's way.
	collision_layer = 0
	_body.rotation.x = PI / 2.0
	_body.position.y = RADIUS
	_say("Dying", BAD_TEXT)
	_show_status()


func _stand_up() -> void:
	death_successes = 0
	death_failures = 0
	save_progress = 0.0
	_fumbled = false
	collision_layer = 1
	_body.rotation.x = 0.0
	_body.position.y = HEIGHT / 2.0
	_enter(State.READY, 0.0)
	_show_status()


func _tick_dying(delta: float) -> void:
	var guard: ArenaPartyMember = _ally_standing_guard()
	if guard == null:
		save_progress = 0.0
		_saver = null
	elif guard != _saver or guard.hits_taken != _saver_hits:
		# A new guard, or the guard was hit: the save starts over.
		save_progress = 0.0
		_saver = guard
		_saver_hits = guard.hits_taken
	else:
		save_progress += delta
		if save_progress >= ArenaTuning.SAVE_TIME:
			_report("saved by %s" % guard.title)
			revive("Saved")
			return
	_death_roll_left -= delta
	if _death_roll_left <= 0.0:
		_death_roll_left = ArenaTuning.DEATH_ROLL_INTERVAL
		death_roll()
	if state == State.DYING:
		_show_status()


func _ally_standing_guard() -> ArenaPartyMember:
	if party == null:
		return null
	for child: Node in party.get_children():
		var ally: ArenaPartyMember = child as ArenaPartyMember
		if ally == null or ally == self or not ally.is_up():
			continue
		if ally.global_position.distance_to(global_position) <= ArenaTuning.SAVE_REACH:
			return ally
	return null


func _show_status() -> void:
	match state:
		State.DYING:
			var text: String = "Dying: %d good, %d bad" % [death_successes, death_failures]
			if save_progress > 0.0:
				var share: float = save_progress / ArenaTuning.SAVE_TIME
				text += "\nBeing saved %d%%" % int(share * 100.0)
			_status.text = text
		State.DEAD:
			_status.text = "Dead"
		_:
			_status.text = "Exerting" if exerting else ""


## Rolls against [param skill]. A condition on [param attribute] makes it the worse of two dice
## [D66]. A failed roll is re-rolled once if the member is exerting and [param may_exert], and
## the re-roll gives a condition the member does not have yet [D30].
func _roll(skill: int, attribute: Attribute, may_exert: bool) -> StandInRules.CheckResult:
	var worse: bool = attribute in conditions
	var check: StandInRules.CheckResult = StandInRules.check(dice, skill, worse)
	if check.succeeded() or not may_exert or not exerting:
		return check
	if conditions.size() >= Attribute.size():
		return check
	var first_roll: int = check.roll
	check = StandInRules.check(dice, skill, worse)
	check.first_roll = first_roll
	check.gained = _gain_a_condition()
	return check


## Gives a condition the member does not have, chosen by the dice. Returns its name.
func _gain_a_condition() -> String:
	var free: Array[Attribute] = []
	for index: int in Attribute.size():
		var attribute: Attribute = index as Attribute
		if attribute not in conditions:
			free.append(attribute)
	var gained: Attribute = free[dice.roll(free.size()) - 1]
	conditions.append(gained)
	var gained_name: String = ATTRIBUTE_NAMES[gained]
	_say("Exerted: %s condition" % gained_name, FUMBLE_COLOR)
	changed.emit()
	return gained_name


func _rolled_text(check: StandInRules.CheckResult, skill: int) -> String:
	if check.first_roll == 0:
		return "rolled %d against %d" % [check.roll, skill]
	return (
		"rolled %d against %d, exerted for the %s condition and re-rolled %d"
		% [check.first_roll, skill, check.gained, check.roll]
	)


## The names of the member's conditions, for display.
func condition_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for attribute: Attribute in conditions:
		names.append(ATTRIBUTE_NAMES[attribute])
	return names


## Where floating text goes: beside the party node, not inside it.
func _world() -> Node3D:
	var holder: Node = party.get_parent() if party != null else get_parent()
	return holder as Node3D


func _report(text: String) -> void:
	roll_reported.emit("%s: %s" % [title, text])


func _tick_state(delta: float) -> void:
	if state == State.READY:
		return
	_state_left -= delta
	if _state_left > 0.0:
		return
	match state:
		State.WINDUP:
			var result: StandInRules.AttackResult = strike()
			_fumbled = result != null and result.outcome == StandInRules.Outcome.FUMBLE
			var recovery: float = ArenaTuning.ATTACK_RECOVERY
			if _fumbled:
				recovery = ArenaTuning.FUMBLE_RECOVERY
			_enter(State.RECOVERY, recovery)
		State.PARRY, State.DODGE:
			_enter(State.DEFENCE_RECOVERY, ArenaTuning.DEFENCE_RECOVERY)
		_:
			_fumbled = false
			_enter(State.READY, 0.0)


## A defence can start when the hero is ready, or to cut short the recovery of an attack that
## was not fumbled.
func _can_defend() -> bool:
	if state == State.READY:
		return true
	return state == State.RECOVERY and not _fumbled and ArenaTuning.DEFENCE_CANCELS_RECOVERY


func _enter(new_state: State, duration: float) -> void:
	state = new_state
	_state_left = duration
	_material.albedo_color = _state_color()
	_weapon.visible = state in [State.WINDUP, State.RECOVERY, State.PARRY]
	_weapon.rotation.y = 0.0
	if state == State.PARRY:
		# Held across the body.
		_weapon.scale.z = 1.2
		_weapon.rotation.y = PI / 2.0
		_weapon.position = Vector3(0.0, HEIGHT * 0.55, -RADIUS - 0.3)
		return
	# Pulled back while winding up, thrust out to the full reach after the strike.
	var length: float = 0.8 if state == State.WINDUP else ArenaTuning.ATTACK_RANGE
	_weapon.scale.z = length
	_weapon.position = Vector3(0.35, HEIGHT * 0.55, -length / 2.0)


func _state_color() -> Color:
	var color: Color = body_color
	match state:
		State.PARRY:
			color = PARRY_COLOR
		State.DODGE:
			color = DODGE_COLOR
		State.DEFENCE_RECOVERY:
			color = SPENT_COLOR
		State.RECOVERY:
			if _fumbled:
				color = FUMBLE_COLOR
		State.DYING:
			color = DYING_COLOR
		State.DEAD:
			color = DEAD_COLOR
	return color


func _say(text: String, color: Color) -> void:
	var above: Vector3 = global_position + Vector3.UP * (HEIGHT + 0.8)
	FloatingText.spawn(_world(), above, text, color)


func _target_in_reach() -> ArenaEnemy:
	if enemies == null:
		return null
	var nearest: ArenaEnemy = null
	var nearest_distance: float = INF
	var half_arc: float = deg_to_rad(ArenaTuning.ATTACK_ARC) / 2.0
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child as ArenaEnemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		# Measured to the enemy's surface, as if it were as thin as the hero.
		var distance: float = maxf(offset.length() - (enemy.radius - RADIUS), 0.0)
		if distance > ArenaTuning.ATTACK_RANGE or distance >= nearest_distance:
			continue
		if distance > 0.01 and facing.angle_to(offset) > half_arc:
			continue
		nearest = enemy
		nearest_distance = distance
	return nearest


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	return instance
