extends GutTest
## The search for the thorns in a flat tyre by ear and palm (TyreFeel): numbers only.

const STEP: float = 1.0 / 60.0
const SEEDS: int = 200


func test_the_thorns_are_apart_and_not_under_the_hand_at_first() -> void:
	for number: int in SEEDS:
		var palm: float = -0.5
		var feel: TyreFeel = TyreFeel.new(number, palm)
		assert_eq(feel.holes.size(), TyreFeel.THORNS)
		var apart: float = absf(wrapf(feel.holes[0] - feel.holes[1], -PI, PI))
		if apart < TyreFeel.APART - 0.001:
			fail_test("%d: only %.0f degrees apart" % [number, rad_to_deg(apart)])
		for hole: float in feel.holes:
			if feel.gap(hole) < TyreFeel.NOT_AT_FIRST - 0.001:
				fail_test("%d: %.0f degrees from the palm" % [number, rad_to_deg(feel.gap(hole))])
	assert_eq(TyreFeel.holes_for(7, 0.2), TyreFeel.holes_for(7, 0.2), "the same on every peer")


func test_the_hiss_grows_louder_and_higher_towards_the_hole() -> void:
	var loud: float = -INF
	var high: float = -INF
	for step: int in 37:
		var gap: float = PI * (1.0 - step / 36.0)
		assert_gt(TyreFeel.hiss_db(gap) + 0.0001, loud, "nearer is never quieter")
		assert_gt(TyreFeel.hiss_pitch(gap), high)
		loud = TyreFeel.hiss_db(gap)
		high = TyreFeel.hiss_pitch(gap)
	assert_almost_eq(TyreFeel.hiss_db(PI), TyreFeel.FAR_DB, 0.01)
	assert_almost_eq(TyreFeel.hiss_db(0.0), 0.0, 0.01)


## Somebody who turns one way and lets go when it is loud: their ear needs a fifth of a second.
func test_whoever_stops_where_it_is_loudest_finds_it() -> void:
	var worst: float = 0.0
	for number: int in SEEDS:
		var feel: TyreFeel = TyreFeel.new(number, -0.5)
		for thorn: int in TyreFeel.THORNS:
			var spent: float = 0.0
			var found: int = -1
			while found < 0 and spent < 20.0:
				var near: float = feel.gap(feel.holes[feel.nearest()])
				var slow: float = 1.0 if near > 0.9 else 0.45
				feel.turn(slow if TyreFeel.hiss_db(near) < -2.0 else 0.0, STEP)
				found = feel.feel(STEP)
				spent += STEP
			worst = maxf(worst, spent)
		if feel.left() > 0:
			fail_test("%d: not found" % number)
	gut.p("the longest search for one thorn: %.1f s" % worst)
	assert_lt(worst, 5.0)


func test_rolling_past_it_pulls_nothing() -> void:
	var feel: TyreFeel = TyreFeel.new(3, -0.5)
	for step: int in int(8.0 / STEP):
		feel.turn(1.0, STEP)
		assert_eq(feel.feel(STEP), -1)
	assert_eq(feel.left(), 2)


func test_who_cannot_hear_it_is_helped() -> void:
	assert_eq(TyreFeel.palm_width(3.0), TyreFeel.PALM)
	assert_eq(TyreFeel.palm_width(TyreFeel.HELP_AFTER + 0.1), TyreFeel.PALM_WITH_HELP)
	var feel: TyreFeel = TyreFeel.new(11, 0.0)
	# The palm lies twenty degrees beside it, without a sound to go by.
	feel.angle = wrapf(-feel.holes[0] + deg_to_rad(20.0), -PI, PI)
	var spent: float = 0.0
	while feel.left() == 2 and spent < 20.0:
		feel.feel(STEP)
		spent += STEP
	assert_between(spent, TyreFeel.HELP_AFTER, TyreFeel.HELP_AFTER + 1.0)


func test_letting_go_begins_the_hold_anew() -> void:
	var feel: TyreFeel = TyreFeel.new(5, 0.0)
	feel.angle = -feel.holes[1]
	for step: int in int(0.3 / STEP):
		feel.feel(STEP)
	assert_gt(feel.grasp(), 0.5)
	feel.rest()
	assert_eq(feel.grasp(), 0.0)
	assert_eq(feel.left(), 2)
