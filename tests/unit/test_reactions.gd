extends GutTest
## The fighters shown as people: who is jolted by a hit, and how the beaten fall.

const HERO: CombatantDefinition = preload("res://data/combatants/placeholder_hero.tres")
const HUMANOID: CombatantDefinition = preload("res://data/combatants/placeholder_humanoid.tres")
const MONSTER: CombatantDefinition = preload("res://data/combatants/placeholder_monster.tres")
const PERSON: StringName = &"placeholder_person"
const CHOSEN := "res://tests/unit/support/person_choice"
const STEP: float = 1.0 / 60.0
## A striker in front of one that faces -Z.
const AHEAD := Vector3(0.0, 0.0, -2.0)


func test_a_hit_throws_the_upper_body_away_and_leaves_the_feet() -> void:
	var foe: HumanoidEnemy = _foe()
	var head: Vector3 = _bone(foe.figure, "Head")
	var foot: Vector3 = _bone(foe.figure, "LeftFoot")

	_hit(foe, AHEAD)
	_let(foe, 0.1)

	assert_gt(_bone(foe.figure, "Head").z, head.z + 0.2, "back, from a blow in front")
	assert_almost_eq(_bone(foe.figure, "LeftFoot"), foot, Vector3.ONE * 0.03)
	assert_eq(foe.position, Vector3.ZERO, "not moved")
	_let(foe, 0.4)
	assert_almost_eq(_bone(foe.figure, "Head"), head, Vector3.ONE * 0.05, "back again")


func test_a_hit_from_behind_or_the_side_throws_it_that_way() -> void:
	for from: Vector3 in [Vector3(0.0, 0.0, 2.0), Vector3(-2.0, 0.0, 0.0)]:
		var foe: HumanoidEnemy = _foe()
		var head: Vector3 = _bone(foe.figure, "Head")

		_hit(foe, from)
		_let(foe, 0.1)

		var went: Vector3 = _bone(foe.figure, "Head") - head
		assert_gt(went.dot(-from.normalized()), 0.2, str(from))


func test_the_warning_goes_on_under_a_jolt() -> void:
	var foe: HumanoidEnemy = _foe()
	foe.behaviour.state = EnemyBehaviour.State.WINDUP

	_hit(foe, AHEAD)

	foe.jolt.advance(0.1)
	assert_ne(foe.jolt.trunk(), Vector3.ZERO)


func test_the_brute_gives_half_as_far_and_not_while_it_strikes() -> void:
	var foe: Monster = _brute()
	_hit(foe, AHEAD)
	foe.jolt.advance(0.1)
	assert_almost_eq(foe.jolt.trunk().length(), Jolt.TRUNK / 2.0, 0.001)

	for state: EnemyBehaviour.State in [
		EnemyBehaviour.State.WINDUP, EnemyBehaviour.State.RECOVERY, EnemyBehaviour.State.REELING
	]:
		var busy: Monster = _brute()
		busy.behaviour.state = state
		_hit(busy, AHEAD)
		busy.jolt.advance(0.1)
		assert_eq(busy.jolt.trunk(), Vector3.ZERO, str(state))


func test_a_stopped_blow_is_no_jolt_and_nor_is_a_hit_on_the_thrown_wide() -> void:
	var foe: HumanoidEnemy = _foe()
	foe.behaviour.state = EnemyBehaviour.State.WINDUP
	foe.behaviour._left = 0.3

	foe.struck(Hit.new(foe.combatant, 3, true), AHEAD, true)
	foe.jolt.advance(0.1)
	assert_eq(foe.behaviour.state, EnemyBehaviour.State.REELING)
	assert_eq(foe.jolt.trunk(), Vector3.ZERO, "stopped")

	_hit(foe, AHEAD)
	foe.jolt.advance(0.1)
	assert_eq(foe.jolt.trunk(), Vector3.ZERO, "hit again")


func test_a_critical_that_stops_no_blow_is_a_jolt() -> void:
	var foe: HumanoidEnemy = _foe()

	foe.struck(Hit.new(foe.combatant, 3, true), AHEAD, true)
	foe.jolt.advance(0.1)

	assert_ne(foe.jolt.trunk(), Vector3.ZERO)


func test_the_hero_is_jolted_but_not_in_a_dodge_or_by_what_armour_takes() -> void:
	var hero: Hero = _hero()
	hero.struck(Hit.new(hero.combatant, 0, true), AHEAD)
	hero.jolt.advance(0.1)
	assert_eq(hero.jolt.trunk(), Vector3.ZERO, "nothing got through")

	hero.guard.dodge()
	hero.struck(Hit.new(hero.combatant, 2, true), AHEAD)
	hero.jolt.advance(0.1)
	assert_eq(hero.jolt.trunk(), Vector3.ZERO, "in a dodge")

	hero.guard.reset()
	hero.guard.raise()
	hero.struck(Hit.new(hero.combatant, 2, true), AHEAD)
	hero.jolt.advance(0.1)
	assert_ne(hero.jolt.trunk(), Vector3.ZERO, "through a parry")


func test_the_beaten_go_limp_away_from_the_blow_and_stand_again() -> void:
	for foe: Enemy in [_foe(), _brute()]:
		var head: Vector3 = _bone(foe.figure, "Head")

		foe.struck(Hit.new(foe.combatant, 99, true), Vector3(-2.0, 0.0, 0.0))
		_let(foe, Topple.FALL + STEP)

		assert_eq(foe.body.basis, Basis.IDENTITY, "the whole figure is not tipped")
		assert_lt(_bone(foe.figure, "Head").y, head.y * 0.5, "down")
		assert_gt(_bone(foe.figure, "Head").x, 0.5, "away from the blow")

		foe.stand_again()
		_let(foe, 0.3)
		assert_almost_eq(_bone(foe.figure, "Head"), head, Vector3.ONE * 0.06, "standing")
		assert_eq(foe.jolt.trunk(), Vector3.ZERO)


func test_the_beaten_hero_lies_until_the_fight_starts_over() -> void:
	var hero: Hero = _hero()
	var head: Vector3 = _bone(hero.figure, "Head")
	var from: Vector3 = hero.position + hero.facing * 2.0

	hero.struck(Hit.new(hero.combatant, 99, true), from)
	for tick: int in 30:
		hero._physics_process(STEP)
		hero.figure.player.advance(STEP)

	assert_eq(hero.body.basis, Basis.IDENTITY)
	assert_lt(_bone(hero.figure, "Head").y, head.y * 0.5)
	assert_lt((_bone(hero.figure, "Head") - hero.position).dot(hero.facing), -0.5, "on its back")

	hero.start_over(Vector3.ZERO)
	hero._physics_process(STEP)
	hero.figure.player.advance(0.3)
	assert_almost_eq(_bone(hero.figure, "Head"), head, Vector3.ONE * 0.06)


func test_a_brute_beaten_with_its_arms_wide_still_ends_flat() -> void:
	var still: Monster = _brute()
	var reeling: Monster = _brute()
	reeling.behaviour.state = EnemyBehaviour.State.WINDUP
	reeling.behaviour._left = 0.5
	reeling.struck(Hit.new(reeling.combatant, 3, true), AHEAD, true)
	reeling.behaviour.elapsed = 0.4
	reeling._show()
	assert_ne(reeling.body.basis, Basis.IDENTITY, "leaning")

	for foe: Monster in [still, reeling]:
		foe.struck(Hit.new(foe.combatant, 99, true), Vector3(0.0, 0.0, 2.0))
		_let(foe, Topple.FALL + STEP)

	for bone: String in ["Hips", "Head", "LeftFoot", "LeftHand", "RightHand"]:
		assert_almost_eq(_bone(reeling.figure, bone).y, _bone(still.figure, bone).y, 0.06, bone)


func test_the_hero_s_person_reels_in_a_fumble_and_stands_when_it_starts_over() -> void:
	var hero: Hero = _hero()
	var head: Vector3 = _bone(hero.figure, "Head")

	hero._swing.fumble()
	_live(hero, 0.2)

	assert_gt((_bone(hero.figure, "Head") - head).dot(-hero.facing), 0.15, "reeling back")
	hero.start_over(Vector3.ZERO)
	_live(hero, 0.3)
	assert_almost_eq(_bone(hero.figure, "Head"), head, Vector3.ONE * 0.06)


func test_the_hero_is_jolted_in_a_fumble_and_the_fumble_goes_on() -> void:
	var hero: Hero = _hero()
	hero._swing.fumble()

	hero.struck(Hit.new(hero.combatant, 2, true), AHEAD)
	_live(hero, 0.1)

	assert_ne(hero.jolt.trunk(), Vector3.ZERO)
	assert_not_null(hero.figure.pose)


func test_the_hero_is_not_jolted_in_the_moment_after_a_dodge() -> void:
	var hero: Hero = _hero()
	hero.guard.state = Guard.State.SPENT

	hero.struck(Hit.new(hero.combatant, 2, true), AHEAD)
	hero.jolt.advance(0.1)

	assert_eq(hero.jolt.trunk(), Vector3.ZERO)


func test_walking_in_a_fumble_the_legs_walk_and_the_foot_goes_out_gently() -> void:
	var foe: HumanoidEnemy = _foe()
	var figure: PersonFigure = foe.figure
	figure.pose = Reel.fumbled(0.2, Swing.FUMBLE_HOLD)
	figure.player.advance(0.0)
	var forward: float = _bone(figure, "LeftFoot").z

	figure.show_speed(2.0)
	figure._process(STEP)
	figure.player.advance(0.0)

	assert_almost_eq(_bone(figure, "LeftFoot").z, forward, 0.08, "no snap")
	for tick: int in 30:
		figure._process(STEP)
	figure.player.advance(0.0)
	assert_gt(_bone(figure, "LeftFoot").z, forward + 0.15, "no step in a walk")


func test_the_thin_enemy_s_person_reels_and_throws_its_arms_wide() -> void:
	for state: EnemyBehaviour.State in [EnemyBehaviour.State.FUMBLE, EnemyBehaviour.State.REELING]:
		var foe: HumanoidEnemy = _foe()
		var hand: Vector3 = _bone(foe.figure, "LeftHand")
		foe.behaviour.state = state
		foe.behaviour.elapsed = 0.2

		foe._show()
		foe.figure.player.advance(0.0)

		assert_gt(_bone(foe.figure, "LeftHand").y, hand.y + 0.5, str(state))
		assert_eq(foe.body.basis, Basis.IDENTITY, "the whole figure is not tipped")
		foe.stand_again()
		_let(foe, 0.3)
		assert_almost_eq(_bone(foe.figure, "LeftHand"), hand, Vector3.ONE * 0.08)


## [param seconds] of the hero's ticks, with its person moving.
func _live(hero: Hero, seconds: float) -> void:
	for tick: int in roundi(seconds / STEP):
		hero._physics_process(STEP)
		hero.figure.player.advance(STEP)


func _hit(foe: Enemy, from: Vector3) -> void:
	foe.struck(Hit.new(foe.combatant, 3, true), from)


## [param seconds] of the enemy's ticks, with its person moving.
func _let(foe: Enemy, seconds: float) -> void:
	for tick: int in roundi(seconds / STEP):
		foe._physics_process(STEP)
		foe.figure.player.advance(STEP)


func _foe() -> HumanoidEnemy:
	var foe: HumanoidEnemy = HumanoidEnemy.new(HUMANOID)
	foe.show_as(PERSON, CHOSEN)
	add_child_autofree(foe)
	foe.figure.player.advance(1.0)
	return foe


func _brute() -> Monster:
	var foe: Monster = Monster.new(MONSTER)
	foe.show_as(PERSON, CHOSEN)
	add_child_autofree(foe)
	foe.figure.player.advance(1.0)
	return foe


func _hero() -> Hero:
	var hero: Hero = Hero.new(HERO, Dice.new(1))
	hero.shown_as = PERSON
	hero.studio_folder = CHOSEN
	add_child_autofree(hero)
	hero.figure.player.advance(1.0)
	return hero


func _bone(figure: PersonFigure, bone: String) -> Vector3:
	var skeleton: Skeleton3D = figure.find_child("GeneralSkeleton", true, false) as Skeleton3D
	return (
		skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	)
