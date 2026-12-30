extends GutTest
## The weapon's bar above the health bar: what is left, and the blink of a worn-out weapon.

const LOCATION: PackedScene = preload("res://src/game/location.tscn")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")

var wear: HeroWear
var weapon: Weapon


func before_each() -> void:
	wear = add_child_autofree(HeroWear.new())
	wear.set_process(false)
	weapon = HERO.build().weapon
	wear.refresh(weapon, INF)


func test_it_says_what_is_left_of_the_most() -> void:
	assert_eq(wear.count.text, "Weapon 12 / 12")
	assert_eq(wear.fill.size.x, HeroHealth.BAR.x)
	weapon.durability = 3
	wear.refresh(weapon, INF)
	assert_eq(wear.count.text, "Weapon 3 / 12")
	assert_eq(wear.fill.size.x, HeroHealth.BAR.x / 4.0)


func test_it_stands_just_above_the_health_bar_as_wide_and_a_little_lower() -> void:
	var picture: Vector2 = wear.get_viewport_rect().size
	var health_top: float = picture.y - HeroHealth.MARGIN - HeroHealth.BAR.y
	assert_eq(wear.position, Vector2(HeroHealth.MARGIN, health_top - 10.0 - 20.0))
	assert_eq(wear.fill.size, Vector2(HeroHealth.BAR.x, 20.0))
	assert_eq(wear.fill.color, Color("5b9bd5"))
	assert_gt(wear.count.position.x, HeroHealth.BAR.x)


func test_its_edge_blinks_orange_for_about_a_second() -> void:
	assert_eq(wear.edge.color, Color.BLACK)
	wear.refresh(weapon, 0.0)
	assert_eq(wear.edge.color, OutcomeWords.ORANGE)
	wear.refresh(weapon, 0.2)
	assert_eq(wear.edge.color, Color.BLACK)
	wear.refresh(weapon, 0.35)
	assert_eq(wear.edge.color, OutcomeWords.ORANGE)
	wear.refresh(weapon, 0.95)
	assert_eq(wear.edge.color, Color.BLACK)


func test_in_the_location_it_is_there_and_whole_again_with_a_new_enemy() -> void:
	var room: Location = add_child_autofree(LOCATION.instantiate())
	for enemy: WalkingEnemy in room.enemies:
		enemy.prey = null
	var controls: Array[Node] = room.find_children("*", "Control", true, false)
	var there: HeroWear = controls.filter(func(node: Node) -> bool: return node is HeroWear)[0]
	await wait_process_frames(2)
	assert_eq(there.count.text, "Weapon 12 / 12")
	room.hero.combatant.weapon.durability = 2
	await wait_process_frames(2)
	assert_eq(there.count.text, "Weapon 2 / 12")
	for enemy: WalkingEnemy in room.enemies:
		enemy.struck(Hit.new(enemy.combatant, 40, true), Vector3.ZERO)
	await wait_seconds(Location.RETURN_AFTER + 0.3)
	assert_eq(there.count.text, "Weapon 12 / 12")
