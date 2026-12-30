extends GutTest
## The bar in the bottom left corner: the numbers, and what was just lost.

const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")

var health: HeroHealth
var combatant: Combatant


func before_each() -> void:
	health = add_child_autofree(HeroHealth.new())
	health.set_process(false)
	combatant = HERO.build()
	health.refresh(combatant, 0.0)


func test_it_shows_the_hit_points_and_the_armour() -> void:
	assert_eq(health.count.text, "14 / 14")
	assert_eq(health.armour.text, "Armour 1")
	assert_eq(health.fill.size.x, HeroHealth.BAR.x)
	assert_eq(health.count.get_theme_color("font_color"), Color.WHITE)
	assert_eq(health.count.get_theme_color("font_outline_color"), Color.BLACK)


func test_it_is_in_the_bottom_left_corner() -> void:
	var picture: Vector2 = health.get_viewport_rect().size
	assert_eq(health.position, Vector2(16.0, picture.y - 16.0 - HeroHealth.BAR.y))


func test_what_was_lost_stays_pale_and_then_drains_the_number_changing_at_once() -> void:
	combatant.take_damage(8)
	health.refresh(combatant, 0.016)
	assert_eq(health.count.text, "7 / 14")
	assert_eq(health.fill.size.x, HeroHealth.BAR.x / 2.0)
	assert_eq(health.pale.size.x, HeroHealth.BAR.x)
	health.refresh(combatant, 0.29)
	assert_eq(health.pale.size.x, HeroHealth.BAR.x)
	health.refresh(combatant, 0.1)
	assert_lt(health.pale.size.x, HeroHealth.BAR.x)
	assert_gt(health.pale.size.x, health.fill.size.x)
	health.refresh(combatant, 1.0)
	assert_eq(health.pale.size.x, health.fill.size.x)


func test_it_stops_at_nothing_left() -> void:
	combatant.take_damage(50)
	health.refresh(combatant, 0.016)
	assert_eq(health.count.text, "0 / 14")
	assert_eq(health.fill.size.x, 0.0)


func test_made_whole_it_is_full_at_once() -> void:
	combatant.take_damage(8)
	health.refresh(combatant, 0.016)
	health.refresh(HERO.build(), 0.016)
	assert_eq(health.fill.size.x, HeroHealth.BAR.x)
	assert_eq(health.pale.size.x, HeroHealth.BAR.x)
