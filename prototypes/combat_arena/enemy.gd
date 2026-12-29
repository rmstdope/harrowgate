class_name ArenaEnemy
extends CharacterBody3D
## An enemy that walks up to the hero and attacks. A humanoid rolls to hit; a monster shows the
## area its attack will land in and hits whoever is still there [D17].

enum Kind { HUMANOID, MONSTER }
enum State { CHASE, WINDUP, RECOVERY }

const TELEGRAPH_COLOR: Color = Color(0.9, 0.15, 0.1)

var kind: Kind = Kind.HUMANOID
## The node whose children are the party's members.
var party: Node3D
var dice: Dice
## The enemy as the rules core knows it.
var combatant: Combatant = _humanoid_combatant()
var hit_points: int:
	get:
		return combatant.hit_points
var radius: float = 0.5
var height: float = 1.8
var facing: Vector3 = Vector3.FORWARD

var _state: State = State.CHASE
var _state_left: float = 0.0
var _color: Color = Color(0.75, 0.25, 0.22)
var _material: StandardMaterial3D
var _label: Label3D
var _weapon: MeshInstance3D
var _area: MeshInstance3D
var _area_fill: MeshInstance3D


static func humanoid() -> ArenaEnemy:
	return ArenaEnemy.new()


static func monster() -> ArenaEnemy:
	var enemy: ArenaEnemy = ArenaEnemy.new()
	enemy.kind = Kind.MONSTER
	# A monster's attack lands without a roll, so it holds no weapon and no skills.
	enemy.combatant = Combatant.new(
		ArenaTuning.MONSTER_HIT_POINTS, ArenaTuning.MONSTER_ARMOUR, _attributes(), {}, null
	)
	enemy.radius = 0.9
	enemy.height = 2.6
	enemy._color = Color(0.5, 0.25, 0.6)
	return enemy


func _ready() -> void:
	axis_lock_linear_y = true
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	_material = StandardMaterial3D.new()
	_material.albedo_color = _color
	capsule.material = _material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.position.y = height / 2.0
	add_child(mesh)

	var nose: MeshInstance3D = _box(Vector3(0.25, 0.25, 0.5), Color(0.2, 0.2, 0.2))
	nose.position = Vector3(0.0, height * 0.75, -radius)
	add_child(nose)

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	add_child(collision)

	_label = Label3D.new()
	_label.font_size = 48
	_label.pixel_size = 0.01
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = height + 0.4
	add_child(_label)
	_show_hit_points()

	if kind == Kind.HUMANOID:
		_weapon = _box(Vector3(0.15, 0.15, 1.0), Color(0.3, 0.3, 0.3))
		_weapon.visible = false
		add_child(_weapon)
	else:
		_area = _disc(0.25)
		_area_fill = _disc(0.55)
		_area_fill.position.y += 0.01


func _physics_process(delta: float) -> void:
	if party == null:
		return
	match _state:
		State.CHASE:
			_chase()
		State.WINDUP:
			_state_left -= delta
			if kind == Kind.MONSTER:
				var done: float = 1.0 - _state_left / ArenaTuning.MONSTER_TELEGRAPH
				var grown: float = clampf(done, 0.02, 1.0)
				_area_fill.scale = Vector3(grown, 1.0, grown)
			if _state_left <= 0.0:
				land_attack()
		State.RECOVERY:
			_state_left -= delta
			if _state_left <= 0.0:
				_state = State.CHASE


## Stops and starts an attack along the current facing. The hero has until it lands to get away.
func begin_attack() -> void:
	_state = State.WINDUP
	velocity = Vector3.ZERO
	if kind == Kind.HUMANOID:
		_state_left = ArenaTuning.HUMANOID_WINDUP
		_material.albedo_color = _color.lightened(0.35)
		_show_weapon(0.8)
	else:
		_state_left = ArenaTuning.MONSTER_TELEGRAPH
		var centre: Vector3 = Vector3(0.0, 0.03, -ArenaTuning.MONSTER_AREA_AHEAD)
		_area.position = centre
		_area_fill.position = centre + Vector3.UP * 0.01
		_area_fill.scale = Vector3(0.02, 1.0, 0.02)
		_area.visible = true
		_area_fill.visible = true


## Resolves the attack that begin_attack started.
func land_attack() -> void:
	_state = State.RECOVERY
	_material.albedo_color = _color
	if kind == Kind.HUMANOID:
		_state_left = ArenaTuning.HUMANOID_RECOVERY
		_show_weapon(ArenaTuning.HUMANOID_REACH)
		_strike_with_a_roll()
	else:
		_state_left = ArenaTuning.MONSTER_RECOVERY
		_area.visible = false
		_area_fill.visible = false
		_strike_the_area()


## The nearest party member who is up. Enemies leave the dying and the dead alone.
func target() -> ArenaPartyMember:
	var nearest: ArenaPartyMember = null
	var nearest_distance: float = INF
	for member: ArenaPartyMember in _members_up():
		var distance: float = member.global_position.distance_to(global_position)
		if distance < nearest_distance:
			nearest = member
			nearest_distance = distance
	return nearest


## Shows what a hit that took [param taken] hit points did, and removes an enemy it killed.
func after_hit(taken: int) -> void:
	if taken <= 0:
		return
	_show_hit_points()
	if hit_points == 0:
		queue_free()
		return
	var back_to: Color = _material.albedo_color
	_material.albedo_color = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_material, "albedo_color", back_to, 0.2)


static func _humanoid_combatant() -> Combatant:
	var weapon_skill: StringName = ArenaPartyMember.WEAPON
	var skills: Dictionary[StringName, Skill] = {
		weapon_skill: Skill.new(Combatant.Attribute.STRENGTH, ArenaTuning.HUMANOID_WEAPON_SKILL),
	}
	# Enemies do not parry, so the durability is never spent.
	var weapon: Weapon = Weapon.new(
		weapon_skill, ArenaTuning.HUMANOID_DAMAGE_COUNT, ArenaTuning.HUMANOID_DAMAGE_SIDES, 1
	)
	return Combatant.new(
		ArenaTuning.HUMANOID_HIT_POINTS, ArenaTuning.HUMANOID_ARMOUR, _attributes(), skills, weapon
	)


## Enemies make no attribute rolls here, so every attribute is an even 10.
static func _attributes() -> Dictionary[Combatant.Attribute, int]:
	var attributes: Dictionary[Combatant.Attribute, int] = {}
	for index: int in Combatant.Attribute.size():
		attributes[index as Combatant.Attribute] = 10
	return attributes


func _chase() -> void:
	if _weapon != null:
		_weapon.visible = false
	var prey: ArenaPartyMember = target()
	if prey == null:
		return
	var offset: Vector3 = prey.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	if distance > 0.01:
		facing = offset / distance
		rotation.y = atan2(-facing.x, -facing.z)
	var attack_from: float = ArenaTuning.HUMANOID_ATTACK_FROM
	var speed: float = ArenaTuning.HUMANOID_SPEED
	if kind == Kind.MONSTER:
		attack_from = ArenaTuning.MONSTER_ATTACK_FROM
		speed = ArenaTuning.MONSTER_SPEED
	if distance <= attack_from:
		begin_attack()
		return
	velocity = facing * speed
	move_and_slide()


func _strike_with_a_roll() -> void:
	var prey: ArenaPartyMember = target()
	if prey == null:
		return
	var offset: Vector3 = prey.global_position - global_position
	offset.y = 0.0
	if offset.length() > ArenaTuning.HUMANOID_REACH:
		return
	if facing.angle_to(offset) > deg_to_rad(ArenaTuning.HUMANOID_ARC) / 2.0:
		return
	var attack: Attack = Attack.roll(combatant, prey.combatant, dice)
	match attack.outcome:
		SkillCheck.Outcome.CRITICAL, SkillCheck.Outcome.SUCCESS:
			prey.receive(attack.hit)
		SkillCheck.Outcome.FAILURE:
			var over: Vector3 = prey.global_position + Vector3.UP * (ArenaPartyMember.HEIGHT + 0.8)
			FloatingText.spawn(party.get_parent() as Node3D, over, "Missed", Color(0.7, 0.7, 0.7))
		SkillCheck.Outcome.FUMBLE:
			_state_left = ArenaTuning.HUMANOID_FUMBLE_RECOVERY
			var above: Vector3 = global_position + Vector3.UP * (height + 0.8)
			FloatingText.spawn(party.get_parent() as Node3D, above, "Fumble", Color(0.9, 0.6, 0.2))


func _strike_the_area() -> void:
	var centre: Vector3 = global_position + facing * ArenaTuning.MONSTER_AREA_AHEAD
	for member: ArenaPartyMember in _members_up():
		var offset: Vector3 = member.global_position - centre
		offset.y = 0.0
		if offset.length() <= ArenaTuning.MONSTER_AREA_RADIUS:
			member.receive(
				Hit.telegraphed(
					member.combatant,
					ArenaTuning.MONSTER_DAMAGE_COUNT,
					ArenaTuning.MONSTER_DAMAGE_SIDES,
					dice
				)
			)


func _members_up() -> Array[ArenaPartyMember]:
	var up: Array[ArenaPartyMember] = []
	for child: Node in party.get_children():
		var member: ArenaPartyMember = child as ArenaPartyMember
		if member != null and member.is_up():
			up.append(member)
	return up


func _show_hit_points() -> void:
	_label.text = str(hit_points)


func _show_weapon(length: float) -> void:
	_weapon.visible = true
	_weapon.scale.z = length
	_weapon.position = Vector3(0.35, height * 0.55, -length / 2.0)


func _disc(alpha: float) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = ArenaTuning.MONSTER_AREA_RADIUS
	mesh.bottom_radius = ArenaTuning.MONSTER_AREA_RADIUS
	mesh.height = 0.02
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(TELEGRAPH_COLOR, alpha)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.visible = false
	add_child(instance)
	return instance


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	return instance
