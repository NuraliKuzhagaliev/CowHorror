extends GutTest
## Chapter 3's pure rules: the chase numbers, the seeded toolbox, the push time, the resource counts.

const SIMULATION_STEP: float = 0.1


## The gap after riding `seconds` at a speed, starting from a gap, with her rubber band.
func _ride(gap: float, speed: float, seconds: float) -> float:
	var rubber: ChaseRubber = Ch3Rules.make_rubber()
	var value: float = gap
	var ticks: int = int(seconds / SIMULATION_STEP)
	for tick: int in ticks:
		value = Ch3Rules.step_gap(rubber, value, speed, SIMULATION_STEP)
	return value


func test_the_rubber_band_data_is_what_the_doc_says() -> void:
	var rubber: ChaseRubber = Ch3Rules.make_rubber()
	assert_eq(rubber.desired_gap, 12.0)
	assert_eq(rubber.gain, 0.5)
	assert_eq(rubber.max_boost, 3.0)
	assert_eq(rubber.max_ease, 4.0)
	assert_eq(rubber.min_speed, 2.0)
	assert_eq(rubber.top_speed, 18.0)


func test_steady_pedalling_keeps_her_at_the_wanted_gap() -> void:
	assert_almost_eq(_ride(12.0, Ch3Rules.BIKE_ROAD_SPEED, 60.0), 12.0, 0.1)
	assert_almost_eq(_ride(12.0, Ch3Rules.BIKE_HARD_SPEED, 60.0), 12.0, 0.1, "pedalling hard does not gain either")


func test_a_big_gap_closes_to_the_wanted_gap_and_never_teleports() -> void:
	var rubber: ChaseRubber = Ch3Rules.make_rubber()
	assert_almost_eq(Ch3Rules.pursuit_speed(rubber, 6.5, 60.0), 9.5, 0.001, "at most 3 m/s faster")
	assert_almost_eq(_ride(60.0, 6.5, 40.0), 12.0, 0.5)


func test_slowing_down_makes_her_gain() -> void:
	var rubber: ChaseRubber = Ch3Rules.make_rubber()
	assert_eq(Ch3Rules.pursuit_speed(rubber, 3.0, 12.0), Ch3Rules.FLOOR_SPEED, "never slower than the floor")
	assert_lt(_ride(12.0, 3.0, 3.0), 12.0 - 6.0)
	assert_lt(_ride(12.0, 0.0, 2.0), Ch3Rules.CATCH_REACH, "a stopped bike is caught in about two seconds")


func test_a_careful_rider_survives_the_whole_hazard_budget() -> void:
	# Six potholes (0.55x for ~0.5 s) and three posts (0.35x for ~0.7 s) over the track.
	var gap: float = 25.0
	for index: int in 11:
		gap = _ride(gap, 6.5, 8.0)
		gap = _ride(gap, 6.5 * (Ch3Rules.POTHOLE_FACTOR if index % 3 != 2 else Ch3Rules.POST_FACTOR), 0.7)
		assert_gt(gap, Ch3Rules.CATCH_REACH, "hazard %d" % index)
	assert_gt(gap, 8.0)


func test_a_wrong_turn_into_the_field_is_survivable_for_four_seconds() -> void:
	assert_gt(_ride(12.0, Ch3Rules.BIKE_SOFT_SPEED, 4.0), Ch3Rules.CATCH_REACH + 1.5)
	assert_lt(_ride(12.0, Ch3Rules.BIKE_SOFT_SPEED, 9.0), Ch3Rules.CATCH_REACH, "but not forever")


func test_the_bike_speed_caps() -> void:
	assert_eq(Ch3Rules.bike_cap(true, false), 6.5)
	assert_eq(Ch3Rules.bike_cap(true, true), 8.0)
	assert_eq(Ch3Rules.bike_cap(false, true), 4.0, "soft ground wins over the sprint key")
	assert_almost_eq(Ch3Rules.hazard_factor(0), 0.55, 0.001)
	assert_almost_eq(Ch3Rules.hazard_factor(1), 0.35, 0.001)


func test_the_toolbox_spot_follows_the_seed_and_has_two_values() -> void:
	var seen: Dictionary = {}
	for seed_value: int in range(1, 60):
		var spot: int = Ch3Rules.toolbox_spot(seed_value)
		assert_between(spot, 0, 1)
		assert_eq(spot, Ch3Rules.toolbox_spot(seed_value), "same seed, same box")
		seen[spot] = true
	assert_eq(seen.size(), 2, "both boxes are used by some seeds")


func test_one_pusher_needs_six_seconds_and_two_or_more_three() -> void:
	assert_eq(Ch3Rules.push_seconds(1), 6.0)
	assert_eq(Ch3Rules.push_seconds(2), 3.0)
	assert_eq(Ch3Rules.push_seconds(4), 3.0)
	assert_eq(Ch3Rules.push_seconds(0), INF)
	assert_eq(Ch3Rules.push_rate(0), 0.0)
	assert_almost_eq(Ch3Rules.push_rate(1), 1.0 / 6.0, 0.0001)
	assert_almost_eq(Ch3Rules.push_rate(3), 1.0 / 3.0, 0.0001)


func test_a_slam_takes_progress_back_but_not_below_zero() -> void:
	assert_almost_eq(Ch3Rules.after_slam(0.8), 0.5, 0.0001)
	assert_eq(Ch3Rules.after_slam(0.1), 0.0)


func test_a_solo_player_closes_both_doors_before_the_breach() -> void:
	# Simulates the doc's solo case: leaf A, 1 s walk, leaf B, with a slam every 6.5 s from 4 s.
	var progress: float = 0.0
	var clock: float = 0.0
	var next_slam: float = 4.0
	var leaves_done: int = 0
	var slams: int = 0
	while leaves_done < 2 and clock < 60.0:
		clock += SIMULATION_STEP
		if clock >= next_slam:
			next_slam += Ch3Rules.SLAM_EVERY
			slams += 1
			progress = Ch3Rules.after_slam(progress)
		progress += Ch3Rules.push_rate(1) * SIMULATION_STEP
		if progress >= 1.0:
			leaves_done += 1
			progress = 0.0
			clock += 1.0
	assert_eq(leaves_done, 2)
	assert_lt(slams, Ch3Rules.BREACH_SLAM, "the doors are shut before the breach")


func test_resource_counts_per_player_count() -> void:
	var flares: Array[int] = [0, 1, 2, 3]
	for team: int in range(1, 5):
		assert_eq(Ch3Rules.found_flares(team), flares[team - 1], "flares for %d" % team)
		assert_eq(Ch3Rules.bike_count(team), team)
		assert_eq(Ch3Rules.spare_batteries(team), team)
		assert_eq(Ch3Rules.firecrackers(team), team)
	assert_eq(Ch3Rules.found_flares(0), 0, "no team counts as one")
	assert_eq(Ch3Rules.found_flares(9), 3, "more than four counts as four")


func test_flares_over_the_whole_game_match_the_table() -> void:
	# GDD 10.1: chapter 2 gives 3, chapter 3 gives 0/1/2/3, chapter 4 gives team, chapter 5 gives 2.
	var totals: Array[int] = [6, 8, 10, 12]
	for team: int in range(1, 5):
		assert_eq(3 + Ch3Rules.found_flares(team) + team + 2, totals[team - 1])
		assert_eq(totals[team - 1], DifficultyTable.for_players(team).flares_in_game)


func test_only_a_crouching_player_inside_plants_and_not_too_close_is_hidden() -> void:
	assert_true(Ch3Rules.is_concealed(true, true, 10.0))
	assert_false(Ch3Rules.is_concealed(true, false, 10.0), "standing")
	assert_false(Ch3Rules.is_concealed(false, true, 10.0), "no plants")
	assert_false(Ch3Rules.is_concealed(true, true, 2.0), "she is standing on you")


func test_the_chapter_needs_the_phone_and_both_leaves() -> void:
	assert_false(Ch3Rules.can_complete(false, 2))
	assert_false(Ch3Rules.can_complete(true, 1))
	assert_true(Ch3Rules.can_complete(true, 2))


func test_horn_cooldown_and_fence_states() -> void:
	assert_true(Ch3Rules.horn_ready(0.0))
	assert_false(Ch3Rules.horn_ready(10.0))
	assert_false(Ch3Rules.fence_is_open(Ch3Rules.Fence.CLOSED))
	assert_true(Ch3Rules.fence_is_open(Ch3Rules.Fence.CUT))
	assert_true(Ch3Rules.fence_is_open(Ch3Rules.Fence.LATCHED))


func test_the_lesson_route_has_a_silent_stop_under_the_bridge() -> void:
	var route: Array[Dictionary] = Ch3Rules.teaching_route()
	var waits: Array[float] = []
	for step: Dictionary in route:
		waits.append(float(step["wait"]))
		assert_almost_eq(float(step["speed"]), 1.8, 0.001, "she walks")
	assert_eq(waits.max(), 6.0)
	var stop: Dictionary = route[waits.find(6.0)]
	assert_lt(absf((stop["at"] as Vector3).x - Ch3Layout.BRIDGE_X), 12.0)
