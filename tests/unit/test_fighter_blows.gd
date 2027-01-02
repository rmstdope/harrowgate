extends GutTest
## The blow and the parry shown on the people Content Studio has chosen: the arms move with the
## shared sword movements while the legs go on as they were, and the weapon is in the hand.

const Play := preload("res://tests/unit/support/play.gd")
const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"
const STEP: float = 1.0 / 60.0


func after_each() -> void:
	Play.let_go()


func test_drawing_back_raises_the_right_hand_and_leaves_the_legs_alone() -> void:
	var figure: PersonFigure = _figure()
	var foot: Vector3 = _bone(figure, "LeftFoot")
	var hand: Vector3 = _bone(figure, "RightHand")

	figure.draw(1.0)
	_settle(figure)

	assert_gt(_bone(figure, "RightHand").y, hand.y + 0.4, "the hand is up")
	assert_almost_eq(_bone(figure, "LeftFoot"), foot, Vector3.ONE * 0.02)


func test_the_strike_brings_the_hand_down_in_front() -> void:
	var figure: PersonFigure = _figure()
	figure.draw(1.0)
	_settle(figure)
	var raised: Vector3 = _bone(figure, "RightHand")

	figure.strike(HeldWeapon.SWEEP)
	_settle(figure)

	var down: Vector3 = _bone(figure, "RightHand")
	assert_lt(down.y, raised.y - 0.4)
	assert_lt(down.z, raised.z - 0.3, "forward is -Z")


func test_the_guard_holds_the_hand_in_front() -> void:
	var figure: PersonFigure = _figure()

	figure.guard()
	_settle(figure)

	var hand: Vector3 = _bone(figure, "RightHand")
	assert_lt(hand.z, -0.25)
	assert_gt(hand.y, 1.0)


func test_let_go_the_arms_go_back_to_standing_within_a_moment() -> void:
	var figure: PersonFigure = _figure()
	figure.player.seek(0.0, true)
	var hand: Vector3 = _bone(figure, "RightHand")
	figure.draw(1.0)
	_settle(figure)

	figure.free_arms()
	figure._process(PersonFigure.ARMS_BLEND / 2.0)
	figure.player.seek(0.0, true)
	var half: Vector3 = _bone(figure, "RightHand")
	figure._process(PersonFigure.ARMS_BLEND)
	figure.player.seek(0.0, true)

	assert_gt(half.distance_to(hand), 0.1, "on its way, not there at once")
	assert_almost_eq(_bone(figure, "RightHand"), hand, Vector3.ONE * 0.01)


func test_from_a_blow_into_the_guard_the_arms_go_over_without_a_jump() -> void:
	var figure: PersonFigure = _figure()
	figure.strike(HeldWeapon.SWEEP)
	_settle(figure)
	var down: Vector3 = _bone(figure, "RightHand")

	figure.guard()
	figure.player.seek(0.0, true)
	assert_almost_eq(_bone(figure, "RightHand"), down, Vector3.ONE * 0.01, "still where it was")

	figure._process(PersonFigure.ARMS_BLEND / 2.0)
	figure.player.seek(0.0, true)
	var half: Vector3 = _bone(figure, "RightHand")
	_settle(figure)
	var up: Vector3 = _bone(figure, "RightHand")
	assert_gt(half.distance_to(down), 0.05)
	assert_gt(half.distance_to(up), 0.05)
	assert_gt(up.y, 1.0)


func test_the_grip_is_at_the_right_hand_and_is_not_scaled_with_the_model() -> void:
	var figure: PersonFigure = _figure()
	figure.draw(1.0)
	_settle(figure)

	var hand: Vector3 = _bone(figure, "RightHand")
	# What hangs on the skeleton follows it at the end of the frame. Here, now.
	(figure.grip.get_parent() as BoneAttachment3D).on_skeleton_update()
	var at: Vector3 = figure.global_transform.affine_inverse() * figure.grip.global_position
	assert_almost_eq(at, hand, Vector3.ONE * 0.01)
	assert_almost_eq(figure.grip.global_basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)


func test_a_weapon_held_in_a_grip_reaches_out_from_it_as_long_as_it_is_posed() -> void:
	var figure: PersonFigure = _figure()
	var weapon: HeroWeapon = HeroWeapon.new()
	add_child_autofree(weapon)

	weapon.hold_in(figure.grip)
	weapon.show_swing(Swing.new())

	assert_eq(weapon.blade.get_parent(), figure.grip)
	var length: float = (weapon.blade.mesh as BoxMesh).size.z
	assert_almost_eq(length, 1.3, 0.001)
	assert_eq(weapon.blade.transform, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -length / 2.0)))

	weapon.draw_back(0.4)
	weapon.show_guard(INF)
	assert_almost_eq((weapon.blade.mesh as BoxMesh).size.z, length, 0.001, "no longer in the guard")
	assert_eq(weapon.blade.basis, Basis.IDENTITY)
	var behind: float = weapon.blade.position.z + length / 2.0
	assert_almost_eq(behind, 0.4, 0.001, "out behind the hand")


func test_the_hero_s_weapon_is_in_its_person_s_hand() -> void:
	var hero: Hero = _hero()

	assert_eq(hero.weapon.blade.get_parent(), hero.figure.grip)


func test_the_hero_guards_while_parry_is_held_and_lets_go_with_it() -> void:
	var hero: Hero = _hero()

	Play.right_click(true)
	await wait_physics_frames(3)
	assert_true(hero.figure.guarding)

	Play.right_click(false)
	await wait_physics_frames(3)
	assert_false(hero.figure.guarding)


func test_the_hero_draws_back_and_strikes_with_its_swing() -> void:
	var hero: Hero = _hero()

	Play.click(true)
	await wait_physics_frames(3)
	assert_eq(hero.figure.arms, PersonFigure.BLOW)
	assert_lt(hero.figure.arms_at, PersonFigure.RAISED + 0.001, "drawing back")

	# A wind-up begun is seen through, so one blow and no more.
	Play.click(false)
	await wait_physics_frames(_ticks(Swing.WINDUP))
	assert_gt(hero.figure.arms_at, PersonFigure.RAISED, "striking")

	await wait_physics_frames(_ticks(Swing.RECOVERY))
	assert_eq(hero.figure.arms, &"")


func test_an_enemy_draws_back_in_its_warning_and_lets_go_after_the_blow() -> void:
	var foe: HumanoidEnemy = HumanoidEnemy.new(HUMANOID)
	foe.show_as(PERSON, CHOSEN)
	add_child_autofree(foe)
	assert_eq(foe.weapon.blade.get_parent(), foe.figure.grip)

	foe.behaviour.state = EnemyBehaviour.State.WINDUP
	foe.behaviour.elapsed = EnemyBehaviour.WINDUP
	foe._show()
	assert_eq(foe.figure.arms, PersonFigure.BLOW)
	assert_almost_eq(foe.figure.arms_at, PersonFigure.RAISED, 0.001)

	foe.behaviour.state = EnemyBehaviour.State.RECOVERY
	foe.behaviour.since_strike = HeldWeapon.SWEEP
	foe._show()
	assert_almost_eq(foe.figure.arms_at, PersonFigure.DOWN, 0.001)

	foe.behaviour.since_strike = EnemyBehaviour.RECOVERY
	foe._show()
	assert_eq(foe.figure.arms, &"")


func test_an_enemy_beaten_in_its_warning_lets_its_arms_go() -> void:
	var foe: HumanoidEnemy = HumanoidEnemy.new(HUMANOID)
	foe.show_as(PERSON, CHOSEN)
	add_child_autofree(foe)
	foe.behaviour.state = EnemyBehaviour.State.WINDUP
	foe._show()
	assert_eq(foe.figure.arms, PersonFigure.BLOW)

	foe.struck(Hit.new(foe.combatant, 99, false), Vector3(0.0, 0.0, 2.0))
	for tick: int in 5:
		foe._physics_process(STEP)

	assert_eq(foe.figure.arms, &"")


func _ticks(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _figure() -> PersonFigure:
	var figure: PersonFigure = PersonFigure.chosen(PERSON, CHOSEN)
	add_child_autofree(figure)
	figure.player.seek(0.0, true)
	return figure


func _hero() -> Hero:
	var camera: FollowCamera = FollowCamera.new()
	add_child_autofree(camera)
	var hero: Hero = Hero.new(HERO, Dice.new(1))
	hero.shown_as = PERSON
	hero.studio_folder = CHOSEN
	add_child_autofree(hero)
	return hero


## Past the blend, with the standing movement held where it is.
func _settle(figure: PersonFigure) -> void:
	figure._process(PersonFigure.ARMS_BLEND * 2.0)
	figure.player.seek(0.0, true)


## Where the bone is, in the figure's space.
func _bone(figure: PersonFigure, bone: String) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	skeleton.force_update_all_bone_transforms()
	var at: Transform3D = (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	)
	return figure.global_transform.affine_inverse() * at.origin
