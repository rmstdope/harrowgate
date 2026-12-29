class_name ArenaCompanion
extends ArenaPartyMember
## A party member that decides for itself [D41]: it saves a dying ally first, fights the nearest
## enemy second, and otherwise stays near the hero. It does not parry or dodge yet.

var hero: ArenaPartyMember

var _foe: ArenaEnemy
## True while an ally is dying: the companion then goes to them and does not fight.
var _saving: bool = false


func _init() -> void:
	title = "Companion"
	body_color = Color(0.3, 0.65, 0.4)
	max_hit_points = ArenaTuning.COMPANION_HIT_POINTS
	hit_points = ArenaTuning.COMPANION_HIT_POINTS
	weapon_skill = ArenaTuning.COMPANION_WEAPON_SKILL
	constitution = ArenaTuning.COMPANION_CONSTITUTION


func _wanted_direction() -> Vector3:
	_foe = _nearest_enemy()
	var dying: ArenaPartyMember = _dying_ally()
	_saving = dying != null
	if _saving:
		return _towards(dying.global_position, ArenaTuning.SAVE_REACH * 0.6)
	if _foe != null:
		var stop_at: float = ArenaTuning.ATTACK_RANGE * 0.8 + _foe.radius - RADIUS
		return _towards(_foe.global_position, stop_at)
	if hero != null:
		return _towards(hero.global_position, ArenaTuning.COMPANION_FOLLOW_DISTANCE)
	return Vector3.ZERO


func _update_facing(move_direction: Vector3) -> void:
	var wanted: Vector3 = move_direction
	if _foe != null and not _saving:
		wanted = _foe.global_position - global_position
		wanted.y = 0.0
	if wanted.length() > 0.01:
		facing = wanted.normalized()


func _act(_move_direction: Vector3) -> void:
	if not _saving and _target_in_reach() != null:
		begin_attack()


func _speed() -> float:
	return ArenaTuning.COMPANION_SPEED


## One long towards [param point], or zero once within [param stop_at] of it.
func _towards(point: Vector3, stop_at: float) -> Vector3:
	var offset: Vector3 = point - global_position
	offset.y = 0.0
	if offset.length() <= stop_at:
		return Vector3.ZERO
	return offset.normalized()


func _dying_ally() -> ArenaPartyMember:
	if party == null:
		return null
	for child: Node in party.get_children():
		var ally: ArenaPartyMember = child as ArenaPartyMember
		if ally != null and ally != self and ally.state == State.DYING:
			return ally
	return null


func _nearest_enemy() -> ArenaEnemy:
	if enemies == null:
		return null
	var nearest: ArenaEnemy = null
	var nearest_distance: float = INF
	for child: Node in enemies.get_children():
		var enemy: ArenaEnemy = child as ArenaEnemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var distance: float = enemy.global_position.distance_to(global_position)
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest
