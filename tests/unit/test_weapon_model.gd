extends GutTest
## The weapon Content Studio has chosen for a listed mesh, in the hand of a fighter shown as a
## person, and the plain blade while none is chosen.

const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const PERSON: StringName = &"placeholder_person"
const WEAPON: StringName = &"placeholder_hero_weapon"
## A person and weapons chosen, the weapons standing in as a barrel; and a person alone.
const CHOSEN := "res://tests/unit/support/weapon_choice"
const PERSON_ONLY := "res://tests/unit/support/person_choice"
const STEP: float = 1.0 / 60.0


func test_a_chosen_weapon_lies_along_the_way_a_blade_points_as_long_as_it_is_listed() -> void:
	var model: Node3D = HeldWeapon.model_of(WEAPON, CHOSEN)
	var hand: Node3D = add_child_autofree(Node3D.new())
	hand.add_child(model)

	var bounds: AABB = StudioModel.bounds(model)
	var listed: float = MeshList.height_of(WEAPON)

	assert_almost_eq(bounds.size.z, listed, 0.001, "what stood up now points along -Z")
	assert_almost_eq(bounds.end.z, listed * HeldWeapon.HELD_AT, 0.001, "the hand is near its foot")
	assert_almost_eq(bounds.get_center().x, 0.0, 0.001)
	assert_almost_eq(bounds.get_center().y, 0.0, 0.001)


func test_no_weapon_chosen_or_listed_gives_none() -> void:
	assert_null(HeldWeapon.model_of(WEAPON, PERSON_ONLY), "none chosen")
	assert_null(HeldWeapon.model_of(&"nothing_listed", CHOSEN), "not on the list")


func test_held_with_its_model_the_plain_blade_is_hidden_and_keeps_its_size() -> void:
	var hand: Node3D = add_child_autofree(Node3D.new())
	var weapon: HeroWeapon = add_child_autofree(HeroWeapon.new())
	var model: Node3D = HeldWeapon.model_of(WEAPON, CHOSEN)

	weapon.hold_in(hand, model)
	weapon.show_swing(Swing.new())

	assert_eq(model.get_parent(), hand)
	assert_false(weapon.blade.visible)
	assert_almost_eq((weapon.blade.mesh as BoxMesh).size.z, 1.3, 0.001)


func test_held_without_a_model_the_plain_blade_shows() -> void:
	var hand: Node3D = add_child_autofree(Node3D.new())
	var weapon: HeroWeapon = add_child_autofree(HeroWeapon.new())

	weapon.hold_in(hand)

	assert_true(weapon.blade.visible)
	assert_null(weapon.model)


func test_a_stopped_hit_flashes_the_model_white() -> void:
	var hand: Node3D = add_child_autofree(Node3D.new())
	var weapon: HeroWeapon = add_child_autofree(HeroWeapon.new())
	weapon.hold_in(hand, HeldWeapon.model_of(WEAPON, CHOSEN))
	var skin: MeshInstance3D = weapon.model.find_children("*", "MeshInstance3D", true, false)[0]

	weapon.block(0.0)
	weapon.advance(STEP)
	assert_eq((skin.material_overlay as StandardMaterial3D).albedo_color, Color.WHITE)

	weapon.advance(HeroWeapon.BLOCK_FLASH)
	assert_null(skin.material_overlay)


func test_the_hero_s_person_holds_the_chosen_weapon() -> void:
	var hero: Hero = _hero(CHOSEN)

	assert_eq(hero.weapon.model.get_parent(), hero.figure.grip)
	assert_false(hero.weapon.blade.visible)


func test_the_hero_s_person_holds_the_plain_blade_while_no_weapon_is_chosen() -> void:
	var hero: Hero = _hero(PERSON_ONLY)

	assert_null(hero.weapon.model)
	assert_true(hero.weapon.blade.visible)


func test_a_hero_shown_as_its_plain_shape_keeps_the_plain_blade() -> void:
	var hero: Hero = Hero.new(HERO, Dice.new(1))
	hero.weapon_shown_as = WEAPON
	hero.studio_folder = CHOSEN
	add_child_autofree(hero)

	assert_null(hero.weapon.model)
	assert_true(hero.weapon.blade.visible)


func test_an_enemy_s_person_holds_the_chosen_weapon_and_it_fades_with_it() -> void:
	var foe: HumanoidEnemy = HumanoidEnemy.new(HUMANOID)
	foe.weapon_shown_as = &"placeholder_humanoid_weapon"
	foe.show_as(PERSON, CHOSEN)
	add_child_autofree(foe)
	assert_eq(foe.weapon.model.get_parent(), foe.figure.grip)
	var skin: MeshInstance3D = foe.weapon.model.find_children("*", "MeshInstance3D", true, false)[0]

	foe.struck(Hit.new(foe.combatant, 99, false), Vector3(0.0, 0.0, 2.0))
	for tick: int in 36:
		foe._physics_process(STEP)
	assert_gt(skin.transparency, 0.2)

	foe.stand_again()
	assert_eq(skin.transparency, 0.0)


func test_the_room_asks_for_a_weapon_for_the_hero_and_for_the_enemy() -> void:
	for listed: StringName in [Location.HERO_WEAPON_MESH, Location.HUMANOID_WEAPON_MESH]:
		assert_gt(MeshList.height_of(listed), 0.0, "%s is on the list" % listed)


func _hero(studio_folder: String) -> Hero:
	var hero: Hero = Hero.new(HERO, Dice.new(1))
	hero.shown_as = PERSON
	hero.weapon_shown_as = WEAPON
	hero.studio_folder = studio_folder
	add_child_autofree(hero)
	return hero
