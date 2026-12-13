extends GutTest
## The pure rules of chapter 2: what the seed decides, the dial, the officers, the visitor's routes.


func test_the_key_spot_follows_the_seed_and_all_three_occur() -> void:
	var seen: Dictionary = {}
	for seed_value: int in range(1, 200):
		var spot: int = Ch2Rules.key_spot(seed_value)
		assert_between(spot, 0, Ch2Rules.KEY_SPOTS.size() - 1)
		assert_eq(spot, Ch2Rules.key_spot(seed_value), "the same seed gives the same spot")
		seen[spot] = true
	assert_eq(seen.size(), Ch2Rules.KEY_SPOTS.size(), "every spot is used by some seed")


func test_every_key_spot_lies_inside_the_post() -> void:
	for spot: Vector3 in Ch2Rules.KEY_SPOTS:
		assert_true(Ch2Rules.inside_post(spot), str(spot))
	assert_eq(Ch2Rules.KEY_SPOTS.size(), Ch2Rules.KEY_SPOT_NAMES.size())


func test_the_four_channels_are_different_and_on_the_dial() -> void:
	for channel: float in Ch2Rules.FREQUENCIES:
		assert_between(channel, Ch2Rules.DIAL_MIN, Ch2Rules.DIAL_MAX)
		assert_almost_eq(Ch2Rules.snap_frequency(channel), channel, 0.0001, "every channel is reachable on the 25 kHz grid")
	for first: int in Ch2Rules.FREQUENCIES.size():
		for second: int in range(first + 1, Ch2Rules.FREQUENCIES.size()):
			assert_gt(absf(Ch2Rules.FREQUENCIES[first] - Ch2Rules.FREQUENCIES[second]), 1.0)


func test_only_the_seeds_channel_is_the_right_one() -> void:
	for seed_value: int in range(1, 60):
		var right: float = Ch2Rules.radio_frequency(seed_value)
		assert_true(Ch2Rules.is_tuned(right, seed_value))
		assert_true(Ch2Rules.is_tuned(right + 0.01, seed_value), "a hair off still counts")
		assert_false(Ch2Rules.is_tuned(right + 0.025, seed_value), "one step off does not")
		for channel: float in Ch2Rules.FREQUENCIES:
			if not is_equal_approx(channel, right):
				assert_false(Ch2Rules.is_tuned(channel, seed_value))


func test_the_dial_snaps_clamps_and_survives_nonsense() -> void:
	assert_eq(Ch2Rules.snap_frequency(-5.0), Ch2Rules.DIAL_MIN)
	assert_eq(Ch2Rules.snap_frequency(500.0), Ch2Rules.DIAL_MAX)
	assert_almost_eq(Ch2Rules.snap_frequency(148.2509), 148.250, 0.0001)
	assert_eq(Ch2Rules.frequency_text(148.25), "148.250")
	assert_almost_eq(Ch2Rules.channel_distance(148.0), 0.25, 0.0001)
	assert_eq(Ch2Rules.channel_distance(150.775), 0.0)


func test_the_locker_code_is_one_officers_birthday() -> void:
	var codes: Array[String] = []
	for officer: Dictionary in Ch2Rules.OFFICERS:
		codes.append(String(officer["birthday"]))
		assert_eq(String(officer["birthday"]).length(), 4)
		assert_eq(String(officer["initial"]).length(), 1)
	for seed_value: int in range(1, 100):
		assert_has(codes, Ch2Rules.locker_code(seed_value))
		assert_eq(Ch2Rules.OFFICERS[Ch2Rules.officer_index(seed_value)]["initial"], Ch2Rules.note_initial(seed_value))


func test_the_officers_are_told_apart_by_initial_and_birthday() -> void:
	var initials: Dictionary = {}
	var birthdays: Dictionary = {}
	for officer: Dictionary in Ch2Rules.OFFICERS:
		initials[officer["initial"]] = true
		birthdays[officer["birthday"]] = true
	assert_eq(initials.size(), Ch2Rules.OFFICERS.size())
	assert_eq(birthdays.size(), Ch2Rules.OFFICERS.size())
	assert_eq(Ch2Rules.birthday_text("1403"), "14.03")


func test_the_payphone_always_rings_alone_and_sometimes_in_a_group() -> void:
	var rings: int = 0
	for seed_value: int in range(1, 200):
		assert_true(Ch2Rules.payphone_rings(seed_value, 1))
		if Ch2Rules.payphone_rings(seed_value, 3):
			rings += 1
	assert_gt(rings, 40, "about half of the groups hear it")
	assert_lt(rings, 160)


func test_exposure_needs_being_in_the_post_or_close_and_not_hidden() -> void:
	var visitor: Vector3 = Vector3(10.0, 0.0, -1.0)
	assert_true(Ch2Rules.is_exposed(Vector3(0.0, 0.5, 3.0), visitor, false), "inside the post")
	assert_false(Ch2Rules.is_exposed(Vector3(0.0, 0.5, 3.0), visitor, true), "hidden")
	assert_true(Ch2Rules.is_exposed(Vector3(14.0, 0.5, 0.0), visitor, false), "close in the yard")
	assert_false(Ch2Rules.is_exposed(Vector3(30.0, 0.5, 30.0), visitor, false), "far away")


func test_the_routes_are_continuous_and_end_where_they_should() -> void:
	var approach: PackedVector3Array = Ch2Rules.approach_route()
	assert_eq(approach[0], Ch2Rules.YARD_START)
	assert_eq(approach[approach.size() - 1], Ch2Rules.FRIDGE_POINT)
	for spot_name: String in Ch2Rules.SPOT_TAILS:
		var in_route: PackedVector3Array = Ch2Rules.to_spot_route(spot_name)
		assert_eq(in_route[0], Ch2Rules.FRIDGE_POINT)
		var stop: Vector3 = in_route[in_route.size() - 1]
		var out_route: PackedVector3Array = Ch2Rules.leave_route(stop, spot_name)
		assert_eq(out_route[0], stop)
		assert_eq(out_route[out_route.size() - 1], Ch2Rules.YARD_START)
		assert_gt(PathWalker.length(out_route), 5.0)
	var from_fridge: PackedVector3Array = Ch2Rules.leave_route(Ch2Rules.FRIDGE_POINT, "")
	assert_eq(from_fridge[from_fridge.size() - 1], Ch2Rules.YARD_START)


func test_every_route_passes_the_back_door() -> void:
	for route: PackedVector3Array in [Ch2Rules.approach_route(), Ch2Rules.leave_route(Ch2Rules.FRIDGE_POINT, ""), Ch2Rules.to_spot_route("DeskSpot")]:
		var along: float = Ch2Rules.door_distance(route)
		assert_gte(along, 0.0)
		assert_lte(along, PathWalker.length(route))


func test_the_event_fits_inside_its_watchdog() -> void:
	var walk_in: float = PathWalker.length(Ch2Rules.approach_route()) / Ch2Rules.VISITOR_SPEED
	var worst: float = 0.0
	for spot_name: String in Ch2Rules.SPOT_TAILS:
		var in_route: PackedVector3Array = Ch2Rules.to_spot_route(spot_name)
		var to_spot: float = PathWalker.length(in_route) / Ch2Rules.VISITOR_SPEED
		var out: float = PathWalker.length(Ch2Rules.leave_route(in_route[in_route.size() - 1], spot_name)) / Ch2Rules.VISITOR_SPEED
		worst = maxf(worst, to_spot + out)
	var total: float = 6.0 + walk_in + Ch2Rules.FRIDGE_DWELL + worst + Ch2Rules.SPOT_DWELL + Ch2Rules.MERCY_SECONDS * Ch2Rules.MERCY_LIMIT + Ch2Rules.LIGHTS_BACK
	assert_lt(total, Ch2Rules.EVENT_MAX, "the longest honest event ends before the watchdog (%.0f s)" % total)


func test_the_tape_and_radio_steps_are_in_order() -> void:
	for steps: Array in [Ch2Rules.TAPE_STEPS, Ch2Rules.RADIO_STEPS]:
		var last: float = -1.0
		for step: Array in steps:
			assert_gt(float(step[0]), last - 0.0001)
			last = float(step[0])
	assert_eq(Ch2Rules.RADIO_STEPS[Ch2Rules.RADIO_STEPS.size() - 1][1], &"after")
