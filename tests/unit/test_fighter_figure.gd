extends GutTest
## The hero and the enemies shown as the people Content Studio has chosen for their listed meshes,
## and as their plain shapes while none is chosen.

const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const MONSTER: CombatantDefinition = preload("res://data/combatants/placeholder_monster.tres")
const PERSON: StringName = &"placeholder_person"
## A choice of a trial humanoid, of a mesh that cannot move, and of nothing.
const CHOSEN := "res://tests/unit/support/person_choice"
const UNRIGGED := "res://tests/unit/support/unrigged_choice"
const NOTHING := "res://tests/unit/support/no_choice"
const STEP: float = 1.0 / 60.0


func test_the_chosen_person_comes_at_the_listed_height() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)

	assert_almost_eq(StudioModel.bounds(figure).size.y, 1.8, 0.001)


func test_nobody_chosen_or_listed_or_able_to_move_gives_nothing() -> void:
	assert_null(PersonFigure.chosen(PERSON, NOTHING), "nobody chosen")
	assert_null(PersonFigure.chosen(&"nobody_listed", CHOSEN), "not on the list")
	assert_null(PersonFigure.chosen(PERSON, UNRIGGED), "cannot move")


func test_a_wash_lies_over_the_whole_figure_until_it_is_taken_off() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)
	var skins: Array[Node] = figure.find_children("*", "MeshInstance3D", true, false)
	assert_gt(skins.size(), 0)

	figure.tint(Color(1.0, 1.0, 1.0, 0.5))
	for skin: MeshInstance3D in skins:
		var over: StandardMaterial3D = skin.material_overlay as StandardMaterial3D
		assert_eq(over.albedo_color, Color(1.0, 1.0, 1.0, 0.5))
		assert_eq(over.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA)

	figure.tint(Color(1.0, 1.0, 1.0, 0.0))
	for skin: MeshInstance3D in skins:
		assert_null(skin.material_overlay)


func test_fading_makes_it_see_through_and_shadowless() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)
	var skin: MeshInstance3D = figure.find_children("*", "MeshInstance3D", true, false)[0]

	figure.fade(0.25)
	assert_almost_eq(skin.transparency, 0.75, 0.001)
	assert_eq(skin.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	figure.fade(1.0)
	assert_eq(skin.transparency, 0.0)
	assert_eq(skin.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func test_a_fading_person_lays_its_depth_down_first_so_no_inner_face_shows() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)
	var skins: Array[Node] = figure.find_children("*", "MeshInstance3D", true, false)

	figure.fade(0.5)
	for skin: MeshInstance3D in skins:
		var first: ShaderMaterial = skin.material_overlay as ShaderMaterial
		assert_not_null(first, "a pass of depth alone")
		if first == null:
			continue
		assert_string_contains(first.shader.code, "depth_draw_always")
		assert_string_contains(first.shader.code, "ALPHA = 0.0")
		assert_lt(first.render_priority, 0, "before anything of the figure is coloured")

	figure.fade(1.0)
	for skin: MeshInstance3D in skins:
		assert_null(skin.material_overlay, "a whole figure needs none")


func test_a_wash_stays_on_a_figure_that_fades() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)
	var skin: MeshInstance3D = figure.find_children("*", "MeshInstance3D", true, false)[0]
	var color: Color = Color(1.0, 1.0, 1.0, 0.5)

	figure.tint(color)
	figure.fade(0.5)
	var over: StandardMaterial3D = skin.material_overlay.next_pass as StandardMaterial3D
	assert_not_null(over, "laid after the depth")
	if over != null:
		assert_eq(over.albedo_color, color)

	figure.tint(Color(1.0, 1.0, 1.0, 0.0))
	assert_null(skin.material_overlay.next_pass, "taken off while faded")

	figure.tint(color)
	figure.fade(1.0)
	assert_eq((skin.material_overlay as StandardMaterial3D).albedo_color, color)


func test_it_walks_while_it_covers_ground_and_stands_when_it_does_not() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)

	figure.show_speed(3.5)
	assert_eq(figure.player.current_animation, &"Walk")
	figure.show_speed(0.2)
	assert_eq(figure.player.current_animation, &"Walk", "a walker slowed is still walking")
	figure.show_speed(0.0)
	assert_eq(figure.player.current_animation, &"Idle")
	figure.show_speed(0.2)
	assert_eq(figure.player.current_animation, &"Idle", "too slow to start walking")


func test_the_feet_of_one_that_is_not_seen_are_left_alone() -> void:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)
	figure.walk(1.5)
	figure.player.advance(0.5)
	var holder: Node3D = figure.get_node("Model")
	holder.position.y = 7.0

	figure.visible = false
	figure.player.advance(STEP)
	assert_eq(holder.position.y, 7.0)

	figure.visible = true
	figure.player.advance(STEP)
	assert_lt(holder.position.y, 1.0)


func test_an_enemy_with_nobody_chosen_is_its_plain_shape() -> void:
	var foe: HumanoidEnemy = _foe(NOTHING)

	assert_null(foe.figure)
	assert_true(_stand_ins(foe.body).all(func(shape: MeshInstance3D) -> bool: return shape.visible))


func test_an_enemy_shows_the_chosen_person_in_place_of_its_plain_shape() -> void:
	var foe: HumanoidEnemy = _foe(CHOSEN)

	assert_eq(foe.figure.get_parent(), foe.body, "it leans and falls with the body")
	for shape: MeshInstance3D in _stand_ins(foe.body):
		assert_false(shape.visible)
	assert_true(foe.weapon.visible, "the weapon is still in its hand")
	assert_eq(foe.color(), HumanoidEnemy.BODY_COLOR, "the shape still tells its colour")


func test_the_monster_takes_a_person_too() -> void:
	var foe: Monster = Monster.new(MONSTER)
	foe.show_as(PERSON, CHOSEN)
	add_child_autofree(foe)

	assert_eq(foe.figure.get_parent(), foe.body, "it leans and falls with the body")
	for shape: MeshInstance3D in _stand_ins(foe.body):
		assert_false(shape.visible)


func test_a_hit_washes_the_enemy_white_and_the_warning_pales_it() -> void:
	var foe: HumanoidEnemy = _foe(CHOSEN)
	var skin: MeshInstance3D = foe.figure.find_children("*", "MeshInstance3D", true, false)[0]
	assert_null(skin.material_overlay)

	foe.struck(Hit.new(foe.combatant, 4, false), Vector3(0.0, 0.0, 2.0))
	assert_eq((skin.material_overlay as StandardMaterial3D).albedo_color, Color.WHITE)

	foe.stand_again()
	assert_null(skin.material_overlay)
	foe.behaviour.state = EnemyBehaviour.State.WINDUP
	foe._show()
	assert_eq(
		(skin.material_overlay as StandardMaterial3D).albedo_color,
		Color(1.0, 1.0, 1.0, HumanoidEnemy.PALE)
	)

	foe.stand_again()
	assert_null(skin.material_overlay, "the warning's colour goes with the warning")

	foe.behaviour.state = EnemyBehaviour.State.FUMBLE
	foe._show()
	assert_eq(
		(skin.material_overlay as StandardMaterial3D).albedo_color,
		Color(Hero.FUMBLE_COLOR, Hero.FUMBLE_WASH)
	)


func test_a_beaten_enemy_fades_with_its_person() -> void:
	var foe: HumanoidEnemy = _foe(CHOSEN)
	var skin: MeshInstance3D = foe.figure.find_children("*", "MeshInstance3D", true, false)[0]

	foe.struck(Hit.new(foe.combatant, 99, false), Vector3(0.0, 0.0, 2.0))
	for tick: int in 36:
		foe._physics_process(STEP)

	assert_gt(skin.transparency, 0.2)
	foe.stand_again()
	assert_eq(skin.transparency, 0.0)


func test_an_enemy_beaten_in_a_fumble_falls_in_its_own_colours() -> void:
	var foe: HumanoidEnemy = _foe(CHOSEN)
	var skin: MeshInstance3D = foe.figure.find_children("*", "MeshInstance3D", true, false)[0]
	foe.behaviour.fumble()
	foe._show()

	foe.struck(Hit.new(foe.combatant, 99, false), Vector3(0.0, 0.0, 2.0))
	# The blow that beats it flashes it white, as any blow does.
	for tick: int in ceili(Enemy.FLASH / STEP) + 1:
		foe._physics_process(STEP)

	assert_eq(foe.color(), HumanoidEnemy.BODY_COLOR)
	assert_null(_wash_of(skin), "while it falls")
	for tick: int in 36:
		foe._physics_process(STEP)
	assert_null(_wash_of(skin), "while it fades")


func test_an_enemy_walks_as_it_comes_and_stands_as_it_warns() -> void:
	var hero: Hero = Hero.new(HERO, Dice.new(1))
	add_child_autofree(hero)
	var foe: HumanoidEnemy = _foe(CHOSEN)
	foe.prey = hero
	foe.dice = Dice.new(1)
	foe.settle(Vector3(0.0, 0.0, -6.0), PI)
	assert_eq(foe.figure.player.current_animation, &"Idle")

	foe._physics_process(STEP)
	foe._physics_process(STEP)
	assert_eq(foe.figure.player.current_animation, &"Walk")

	for tick: int in 240:
		if foe.behaviour.state == EnemyBehaviour.State.WINDUP:
			break
		foe._physics_process(STEP)
	foe._physics_process(STEP)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.WINDUP)
	assert_eq(foe.figure.player.current_animation, &"Idle")


func test_the_hero_with_nobody_chosen_is_its_plain_shape() -> void:
	var hero: Hero = _hero(NOTHING)

	assert_null(hero.figure)
	assert_true(
		_stand_ins(hero.body).all(func(shape: MeshInstance3D) -> bool: return shape.visible)
	)


func test_the_hero_shows_the_chosen_person_with_the_weapon_still_in_hand() -> void:
	var hero: Hero = _hero(CHOSEN)

	assert_eq(hero.figure.get_parent(), hero.body)
	for shape: MeshInstance3D in _stand_ins(hero.body):
		assert_false(shape.visible)
	assert_true(hero.weapon.visible)


func test_a_blow_washes_the_hero_white() -> void:
	var hero: Hero = _hero(CHOSEN)
	var skin: MeshInstance3D = hero.figure.find_children("*", "MeshInstance3D", true, false)[0]

	hero.struck(Hit.new(hero.combatant, 4, true), Vector3(0.0, 0.0, -2.0))

	assert_eq((skin.material_overlay as StandardMaterial3D).albedo_color, Color.WHITE)
	assert_eq(hero.color(), Color.WHITE, "the shape still tells its colour")


func test_the_room_asks_for_the_mage_the_scout_and_the_brute() -> void:
	assert_eq(Location.HERO_MESH, &"placeholder_mage")
	assert_eq(Location.HUMANOID_MESH, &"placeholder_scout")
	assert_eq(Location.MONSTER_MESH, &"placeholder_brute")
	for listed: StringName in [Location.HERO_MESH, Location.HUMANOID_MESH, Location.MONSTER_MESH]:
		assert_gt(MeshList.height_of(listed), 0.0, "%s is on the list" % listed)
	assert_almost_eq(
		MeshList.height_of(Location.MONSTER_MESH), 2.5, 0.001, "near the monster's size"
	)


func _foe(studio_folder: String) -> HumanoidEnemy:
	var foe: HumanoidEnemy = HumanoidEnemy.new(HUMANOID)
	foe.show_as(PERSON, studio_folder)
	add_child_autofree(foe)
	return foe


func _hero(studio_folder: String) -> Hero:
	var hero: Hero = Hero.new(HERO, Dice.new(1))
	hero.shown_as = PERSON
	hero.studio_folder = studio_folder
	add_child_autofree(hero)
	return hero


## The plain shapes under [param body]: the round body and the block that marks its front, which
## hang straight under it. A weapon's meshes hang under the weapon.
func _stand_ins(body: Node3D) -> Array[MeshInstance3D]:
	var shapes: Array[MeshInstance3D] = []
	for node: Node in body.get_children():
		if node is MeshInstance3D:
			shapes.append(node)
	assert_eq(shapes.size(), 2)
	return shapes


## The wash laid over [param skin], or null: under the depth while it is faded.
func _wash_of(skin: MeshInstance3D) -> StandardMaterial3D:
	var over: Material = skin.material_overlay
	if over is ShaderMaterial:
		over = over.next_pass
	return over as StandardMaterial3D
