extends GutTest
## The combat arena takes every combatant from a definition under data/. Each test changes a
## loaded definition before the arena is made, so it passes only when the arena reads the data.

const ARENA: PackedScene = preload("res://prototypes/combat_arena/arena.tscn")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const COMPANION: CombatantDefinition = preload("res://data/combatants/placeholder_companion.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const MONSTER: CombatantDefinition = preload("res://data/combatants/placeholder_monster.tres")

## What each changed property held before, as [resource, property, value].
var _changed: Array[Array] = []


func after_each() -> void:
	for change: Array in _changed:
		var definition: Resource = change[0]
		definition.set(change[1] as StringName, change[2])
	_changed.clear()
	# Lets physics drop this arena's bodies, or the next one is built on top of them.
	await wait_physics_frames(2)


func test_the_party_is_built_from_the_definitions() -> void:
	_change(HERO, &"max_hit_points", 31)
	_change(HERO, &"armour", 3)
	_change(COMPANION, &"max_hit_points", 27)
	_change(HERO.weapon, &"damage_sides", 4)
	_change(COMPANION.skills[&"weapon"], &"value", 7)
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	var companion: ArenaCompanion = arena.get("companion")
	assert_eq(hero.hit_points, 31)
	assert_eq(hero.armour, 3)
	assert_eq(companion.hit_points, 27)
	assert_eq(hero.combatant.weapon.damage_sides, 4)
	assert_eq(companion.weapon_skill, 7)


func test_restoring_gives_a_whole_weapon_as_the_definition_describes_it() -> void:
	_change(HERO.weapon, &"durability", 5)
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	hero.durability = 1
	hero.restore()
	assert_eq(hero.durability, 5)


func test_restoring_keeps_a_whole_shield_as_the_definition_describes_it() -> void:
	var shield: ShieldDefinition = ShieldDefinition.new()
	shield.durability = 6
	_change(HERO, &"shield", shield)
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	hero.combatant.shield.durability = 1
	hero.restore()
	assert_not_null(hero.combatant.shield)
	if hero.combatant.shield != null:
		assert_eq(hero.combatant.shield.durability, 6)


func test_the_enemies_are_built_from_the_definitions() -> void:
	_change(HUMANOID, &"max_hit_points", 21)
	_change(MONSTER, &"max_hit_points", 33)
	_change(MONSTER, &"armour", 4)
	_change(HUMANOID.weapon, &"damage_sides", 3)
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var monsters: int = 0
	for child: Node in (arena.get("enemies") as Node3D).get_children():
		var enemy: ArenaEnemy = child
		if enemy.kind == ArenaEnemy.Kind.MONSTER:
			assert_eq(enemy.hit_points, 33)
			assert_eq(enemy.combatant.armour, 4)
			monsters += 1
		else:
			assert_eq(enemy.hit_points, 21)
			assert_eq(enemy.combatant.weapon.damage_sides, 3)
	assert_eq(monsters, ArenaTuning.PACK_MONSTERS)


func test_the_monster_rolls_the_damage_dice_of_its_definition() -> void:
	# Three one-sided dice: always 3.
	_change(MONSTER, &"damage_count", 3)
	_change(MONSTER, &"damage_sides", 1)
	var arena: Node3D = add_child_autofree(ARENA.instantiate())
	var hero: ArenaHero = arena.get("hero")
	await wait_physics_frames(2)
	var monster: ArenaEnemy = null
	for child: Node in (arena.get("enemies") as Node3D).get_children():
		if (child as ArenaEnemy).kind == ArenaEnemy.Kind.MONSTER:
			monster = child
		else:
			child.free()
	hero.armour = 0
	monster.global_position = hero.global_position + Vector3(0.0, 0.0, 3.0)
	monster.facing = Vector3.FORWARD
	monster.begin_attack()
	monster.land_attack()
	assert_eq(hero.hit_points, hero.max_hit_points - 3)


func _change(definition: Resource, property: StringName, value: Variant) -> void:
	_changed.append([definition, property, definition.get(property)])
	definition.set(property, value)


func test_tuning_holds_no_character_numbers() -> void:
	var character: RegEx = RegEx.create_from_string(
		"HIT_POINTS|ARMOUR|_SKILL|CONSTITUTION|DURABILITY|DAMAGE_"
	)
	var constants: Dictionary = (ArenaTuning as Script).get_script_constant_map()
	assert_gt(constants.size(), 0)
	for constant: String in constants:
		assert_null(character.search(constant), constant)
