extends GutTest
## The pure rules of chapter 1 (N1Rules): the abduction rule, the rubber table, reach, edge line, surfaces.


# ---- the abduction rule (NEW_MECHANICS M1.3) -------------------------------------------------

func test_abduction_waits_20_seconds_even_when_nobody_is_near() -> void:
	assert_eq(N1Rules.abduction_step(19.9, 19.9, 100.0, false), &"wait")
	assert_eq(N1Rules.abduction_step(20.0, 20.0, 100.0, false), &"fire")


func test_abduction_does_not_fire_while_a_player_is_within_15_m() -> void:
	assert_eq(N1Rules.abduction_step(30.0, 30.0, 15.0, false), &"hover")
	assert_eq(N1Rules.abduction_step(30.0, 30.0, 15.1, false), &"fire")


func test_arman_walks_on_at_90_seconds_and_only_once() -> void:
	assert_eq(N1Rules.abduction_step(89.0, 89.0, 5.0, false), &"hover")
	assert_eq(N1Rules.abduction_step(90.0, 90.0, 5.0, false), &"move_on")
	assert_eq(N1Rules.abduction_step(10.0, 100.0, 5.0, true), &"wait")
	assert_eq(N1Rules.abduction_step(25.0, 115.0, 5.0, true), &"hover")


func test_the_hard_limit_of_150_seconds_fires_with_a_player_beside_him() -> void:
	assert_eq(N1Rules.abduction_step(60.0, 149.9, 1.0, true), &"hover")
	assert_eq(N1Rules.abduction_step(60.0, 150.0, 1.0, true), &"fire")
	assert_eq(N1Rules.abduction_step(0.0, 150.0, 1.0, true), &"fire")


func test_the_spot_follows_the_move_on() -> void:
	assert_eq(N1Rules.abduction_spot(false), N1Rules.ABDUCTION)
	assert_eq(N1Rules.abduction_spot(true), N1Rules.ABDUCTION_2)
	assert_gt(N1Rules.ABDUCTION.distance_to(N1Rules.ABDUCTION_2), 24.0, "he goes about 25 m further")


func test_the_tree_is_hidden_from_the_forecourt_by_distance() -> void:
	assert_gt(N1Rules.ABDUCTION.distance_to(N1Rules.RIDE_END), N1Rules.ABDUCTION_WATCH_RADIUS * 3.0)


# ---- the rubber table (NEW_MECHANICS M8.3) ---------------------------------------------------------

func test_a_rider_at_top_speed_keeps_the_road_gap() -> void:
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.ROAD, 14.0, 16.0), 14.0, 0.001)


func test_the_road_cow_speeds_up_when_far_and_eases_when_close() -> void:
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.ROAD, 14.0, 40.0), 16.0, 0.001, "top 16 m/s")
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.ROAD, 10.0, 6.0), 6.0, 0.001, "eases by at most 4, never below the floor")
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.ROAD, 10.0, 22.0), 13.0, 0.001, "gap error 6 m x 0.5 = +3")


func test_a_rider_in_the_ruts_keeps_the_corn_gap() -> void:
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.CORN, 9.0, 12.0), 9.0, 0.001)
	assert_lte(N1Rules.pursuit_speed(N1Rules.Stretch.CORN, 14.0, 12.0), 12.0, "the corn cow never passes 12 m/s")


func test_a_rider_who_turns_back_in_a_dead_end_loses_one_and_a_half_metres_a_second() -> void:
	var cow: float = N1Rules.pursuit_speed(N1Rules.Stretch.CORN, 3.0, 12.0)
	assert_almost_eq(cow, 4.5, 0.001, "the floor")
	assert_almost_eq(cow - 3.0, 1.5, 0.001)


func test_off_the_ruts_the_rider_is_caught_in_about_eight_seconds() -> void:
	# 3.5 m/s in the corn against the 4.5 floor, from the 12 m gap, to the 3.8 m reach.
	var closing: float = N1Rules.pursuit_speed(N1Rules.Stretch.CORN, 3.5, 12.0) - 3.5
	assert_almost_eq(closing, 1.0, 0.001)
	assert_almost_eq((12.0 - N1Rules.KILL_REACH_RIDER) / closing, 8.2, 0.05)


func test_a_stopped_player_is_caught_at_the_floor_speed() -> void:
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.ROAD, 0.0, 16.0), 6.0, 0.001)
	assert_almost_eq(N1Rules.pursuit_speed(N1Rules.Stretch.CORN, 0.0, 12.0), 4.5, 0.001)


func test_the_stretch_follows_the_target_into_the_field() -> void:
	assert_eq(N1Rules.stretch_at(Vector3(30.0, 0.0, -1000.0)), N1Rules.Stretch.ROAD)
	assert_eq(N1Rules.stretch_at(Vector3(36.0, 0.0, -1290.0)), N1Rules.Stretch.CORN)


# ---- reach, trigger, edge ----------------------------------------------------------------------------

func test_kill_reach_is_longer_for_a_rider() -> void:
	assert_true(N1Rules.catches(3.8, true))
	assert_false(N1Rules.catches(3.9, true))
	assert_true(N1Rules.catches(1.5, false))
	assert_false(N1Rules.catches(1.6, false))


func test_the_chase_starts_close_or_when_somebody_rides_away() -> void:
	assert_true(N1Rules.chase_triggered(50.0, 0.0))
	assert_false(N1Rules.chase_triggered(50.1, 2.0))
	assert_true(N1Rules.chase_triggered(120.0, 2.1))


func test_the_cow_approach_timeline() -> void:
	assert_eq(N1Rules.cow_approach(0.0), &"stand")
	assert_eq(N1Rules.cow_approach(3.9), &"stand")
	assert_eq(N1Rules.cow_approach(4.0), &"walk")
	assert_eq(N1Rules.cow_approach(9.9), &"walk")
	assert_eq(N1Rules.cow_approach(10.0), &"trot")
	assert_almost_eq(N1Rules.approach_speed(&"walk"), 1.8, 0.001)
	assert_almost_eq(N1Rules.approach_speed(&"trot"), 4.0, 0.001)
	assert_almost_eq(N1Rules.approach_speed(&"stand"), 0.0, 0.001)


func test_the_edge_line_is_x_372() -> void:
	assert_false(N1Rules.edge_reached(371.9))
	assert_true(N1Rules.edge_reached(372.0))
	assert_lt(N1Rules.EDGE_X, N1Rules.CORN_MAX.x, "the line is inside the field")
	assert_gte(N1Rules.FARM_ZONE_CENTRE.x - N1Rules.FARM_ZONE_SIZE.x / 2.0, N1Rules.CORN_MAX.x - 0.001)


func test_the_shop_is_a_refuge() -> void:
	assert_true(N1Rules.in_shop(Vector3(58.0, 0.5, -950.0)))
	assert_false(N1Rules.in_shop(Vector3(50.0, 0.5, -950.0)))


# ---- surfaces, route, rack ---------------------------------------------------------------------------

func test_surfaces_of_the_map() -> void:
	assert_eq(N1Rules.surface_at(Vector3(0.0, 0.0, -200.0)), &"road")
	assert_eq(N1Rules.surface_at(Vector3(30.0, 0.0, -1000.0)), &"road")
	assert_eq(N1Rules.surface_at(Vector3(150.0, 0.0, -1410.0)), &"ruts", "junction 1")
	assert_eq(N1Rules.surface_at(Vector3(140.0, 0.0, -1417.0)), &"ruts", "its dead end")
	assert_eq(N1Rules.surface_at(Vector3(150.0, 0.0, -1380.0)), &"corn")
	assert_eq(N1Rules.surface_at(Vector3(300.0, 0.0, -1000.0)), &"grass")


func test_every_rut_point_is_inside_the_field() -> void:
	for path: PackedVector3Array in N1Rules.rut_paths():
		for point: Vector3 in path:
			assert_true(N1Rules.in_corn(point) or point.x < N1Rules.CORN_MIN.x + 3.0, str(point))


func test_the_corn_track_is_about_465_metres() -> void:
	assert_between(PathWalker.length(N1Rules.CORN_TRACK), 440.0, 490.0)


func test_the_ride_ends_at_the_forecourt_and_is_long_enough_for_the_lines() -> void:
	var route: PackedVector3Array = N1Rules.arman_route()
	assert_eq(route[route.size() - 1], N1Rules.RIDE_END)
	assert_gt(N1Rules.ride_length(), 780.0, "line 004 is due at 780 m")
	assert_lt(N1Rules.ride_length() / Ch1Rules.ARMAN_SPEED, N1Rules.RIDE_LIMIT, "the ride fits in the watchdog")


func test_danil_joke_needs_danil() -> void:
	assert_false(N1Rules.ride_line_applies("N1_ARM_003", [0, 1] as Array[int]))
	assert_true(N1Rules.ride_line_applies("N1_ARM_003", [0, 2] as Array[int]))
	assert_true(N1Rules.ride_line_applies("N1_ARM_001", [0] as Array[int]))


func test_the_rack_is_a_row_behind_the_first_bike() -> void:
	assert_eq(N1Rules.rack_spot(0), Vector3(40.0, 0.1, -935.0))
	assert_almost_eq(N1Rules.rack_spot(3).z, -939.5, 0.001)


func test_restore_phases() -> void:
	assert_eq(N1Story.restore_phase(int(N1Story.Phase.RIDE)), N1Story.Phase.RIDE)
	for phase: N1Story.Phase in [N1Story.Phase.STATION, N1Story.Phase.TOILET, N1Story.Phase.SCARED, N1Story.Phase.CHECK, N1Story.Phase.TREE]:
		assert_eq(N1Story.restore_phase(int(phase)), N1Story.Phase.STATION, "restart at the end of the station")
	assert_eq(N1Story.restore_phase(int(N1Story.Phase.SCREAM)), N1Story.Phase.FIND)
	assert_eq(N1Story.restore_phase(int(N1Story.Phase.FIND)), N1Story.Phase.FIND)
	assert_eq(N1Story.restore_phase(int(N1Story.Phase.TAPE)), N1Story.Phase.TAPE)
	for phase: N1Story.Phase in [N1Story.Phase.COW, N1Story.Phase.CHASE_ROAD, N1Story.Phase.CHASE_CORN, N1Story.Phase.EDGE, N1Story.Phase.DONE]:
		assert_eq(N1Story.restore_phase(int(phase)), N1Story.Phase.COW)
	assert_eq(N1Story.restore_phase(-5), N1Story.Phase.RIDE)
	assert_eq(N1Story.restore_phase(9999), N1Story.Phase.COW)
