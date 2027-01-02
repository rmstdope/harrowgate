extends GutTest
## The jolt of a hit taken, by the seconds of the fight: out by 0.06, held to 0.15, back by 0.4.

const STEP: float = 1.0 / 60.0
## A blow going away from a fighter that faces -Z and is struck from in front.
const BACKWARDS := Vector3(0.0, 0.0, 1.0)


func test_it_is_all_the_way_out_early_held_and_back() -> void:
	var jolt: Jolt = Jolt.new()
	assert_eq(jolt.trunk(), Vector3.ZERO)
	jolt.hit(BACKWARDS)

	jolt.advance(0.06)
	assert_almost_eq(jolt.trunk().length(), Jolt.TRUNK, 0.001)
	assert_almost_eq(jolt.head().length(), Jolt.HEAD, 0.001)
	jolt.advance(0.09)
	assert_almost_eq(jolt.trunk().length(), Jolt.TRUNK, 0.001)
	jolt.advance(0.125)
	assert_between(jolt.trunk().length(), Jolt.TRUNK * 0.2, Jolt.TRUNK * 0.8)
	jolt.advance(0.125)
	assert_eq(jolt.trunk(), Vector3.ZERO)
	assert_eq(jolt.head(), Vector3.ZERO)


func test_the_head_comes_last() -> void:
	var jolt: Jolt = Jolt.new()
	jolt.hit(BACKWARDS)

	jolt.advance(0.03)

	assert_lt(jolt.head().length() / Jolt.HEAD, jolt.trunk().length() / Jolt.TRUNK)


func test_up_goes_the_way_the_blow_goes() -> void:
	for way: Vector3 in [BACKWARDS, Vector3.FORWARD, Vector3.RIGHT]:
		var jolt: Jolt = Jolt.new()
		jolt.hit(way)
		jolt.advance(0.1)

		var tipped: Vector3 = Vector3.UP.rotated(jolt.trunk().normalized(), jolt.trunk().length())

		assert_gt(tipped.dot(way), 0.3, str(way))


func test_the_big_give_half_as_far() -> void:
	var jolt: Jolt = Jolt.new()
	jolt.hit(BACKWARDS, 0.5)
	jolt.advance(0.1)

	assert_almost_eq(jolt.trunk().length(), Jolt.TRUNK * 0.5, 0.001)


func test_a_newer_blow_starts_from_where_the_body_is() -> void:
	var jolt: Jolt = Jolt.new()
	jolt.hit(BACKWARDS)
	jolt.advance(0.2)
	var was: Vector3 = jolt.trunk()

	jolt.hit(Vector3.RIGHT)

	assert_eq(jolt.trunk(), was, "no jump")
	jolt.advance(0.06)
	assert_almost_eq(jolt.trunk().normalized().dot(Vector3.UP.cross(Vector3.RIGHT)), 1.0, 0.001)


func test_it_can_be_forgotten() -> void:
	var jolt: Jolt = Jolt.new()
	jolt.hit(BACKWARDS)
	jolt.advance(0.1)

	jolt.clear()

	assert_eq(jolt.trunk(), Vector3.ZERO)
	jolt.advance(STEP)
	assert_eq(jolt.trunk(), Vector3.ZERO)


func test_giving_way_to_a_rock_it_goes_from_where_it_is_to_nothing_as_the_rock_comes_in() -> void:
	var jolt: Jolt = Jolt.new()
	jolt.hit(BACKWARDS)
	jolt.advance(0.1)
	var out: Vector3 = jolt.trunk()

	jolt.give_way()

	assert_eq(jolt.trunk(), out, "no jump")
	jolt.advance(Recoil.RISE / 2.0)
	assert_almost_eq(jolt.trunk(), out / 2.0, Vector3.ONE * 0.001)
	jolt.advance(Recoil.RISE / 2.0)
	assert_almost_eq(jolt.trunk(), Vector3.ZERO, Vector3.ONE * 0.001)
	assert_almost_eq(jolt.head(), Vector3.ZERO, Vector3.ONE * 0.001)
	jolt.hit(BACKWARDS)
	jolt.advance(0.1)
	assert_eq(jolt.trunk(), out, "and jolts again")
