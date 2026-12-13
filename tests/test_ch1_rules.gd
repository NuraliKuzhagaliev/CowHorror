extends GutTest
## The pure rules of chapter 1: seeds, sizes, the timeline, the path helpers, and the strings.


func test_branches_lie_on_three_different_spots_for_every_seed() -> void:
	for seed_value: int in [0, 1, 7, 99, 4242, 123456]:
		var spots: Array[int] = Ch1Rules.branch_spots(seed_value)
		assert_eq(spots.size(), 3, "seed %d" % seed_value)
		for spot: int in spots:
			assert_between(spot, 0, 5)
		assert_ne(spots[0], spots[1])
		assert_ne(spots[1], spots[2])
		assert_ne(spots[0], spots[2])


func test_the_same_seed_gives_the_same_spots_and_seeds_vary_them() -> void:
	assert_eq(Ch1Rules.branch_spots(77), Ch1Rules.branch_spots(77))
	var seen: Dictionary[int, bool] = {}
	var variants: Dictionary[String, bool] = {}
	for seed_value: int in 300:
		var spots: Array[int] = Ch1Rules.branch_spots(seed_value)
		variants[str(spots)] = true
		for spot: int in spots:
			seen[spot] = true
	assert_eq(seen.size(), 6, "every one of the 6 spots is used by some seed")
	assert_gt(variants.size(), 5, "the choice really varies")


func test_the_first_road_takes_about_four_minutes_at_armans_speed() -> void:
	# The bike path along the river (about 430 m) comes before the 1434 m steppe road.
	assert_between(Ch1Rules.ride_1_seconds(), 215.0, 245.0)
	assert_between(Ch1Rules.ride_1_length(), 1800.0, 1950.0)


func test_the_riverside_path_joins_the_steppe_road_without_a_gap() -> void:
	var route: PackedVector3Array = RiversideKit.ROUTE
	var end_of_river: Vector3 = RiversideKit.ROUTE[RiversideKit.ROUTE.size() - 1]
	assert_lt(end_of_river.distance_to(Ch1Rules.ROAD_1[0]), 10.0)
	for index: int in range(1, route.size()):
		assert_lt(route[index - 1].distance_to(route[index]), 25.0, "no jump in the route at %d" % index)


func test_the_second_road_takes_two_minutes_at_cruise_and_less_flat_out() -> void:
	assert_almost_eq(Ch1Rules.ride_2_seconds_at(Ch1Rules.RIDE_OUT_CRUISE), 120.0, 1.0)
	assert_lt(Ch1Rules.ride_2_seconds_at(Ch1Rules.BIKE_TOP_SPEED), 120.0)


func test_the_bike_in_the_code_is_as_fast_as_the_sizes_assume() -> void:
	var bike: Vehicle = autofree(Vehicle.create(Vehicle.Kind.BIKE))
	assert_eq(bike.max_speed, Ch1Rules.BIKE_TOP_SPEED)
	assert_gt(bike.max_speed, Ch1Rules.ARMAN_SPEED, "players can always catch Arman")


func test_the_kurgan_is_200_metres_from_the_camp_and_walkable() -> void:
	assert_between(Ch1Rules.KURGAN.distance_to(Ch1Rules.CAMP), 180.0, 220.0)
	var slope: float = rad_to_deg(atan2(Ch1Rules.KURGAN_HEIGHT, 45.0 - Ch1Rules.KURGAN_TOP_RADIUS))
	assert_lt(slope, 45.0)


func test_arman_slows_for_the_one_furthest_behind_but_never_stops() -> void:
	assert_eq(Ch1Rules.arman_speed(-30.0), Ch1Rules.ARMAN_SPEED)
	assert_eq(Ch1Rules.arman_speed(40.0), Ch1Rules.ARMAN_SPEED)
	assert_almost_eq(Ch1Rules.arman_speed(70.0), 5.5, 0.01)
	assert_eq(Ch1Rules.arman_speed(100.0), Ch1Rules.ARMAN_FLOOR_SPEED)
	assert_eq(Ch1Rules.arman_speed(5000.0), Ch1Rules.ARMAN_FLOOR_SPEED)


func test_the_danil_joke_needs_danil() -> void:
	assert_false(Ch1Rules.ride_line_applies("C1_ARM_003", [0, 1] as Array[int]))
	assert_true(Ch1Rules.ride_line_applies("C1_ARM_003", [2] as Array[int]))
	assert_true(Ch1Rules.ride_line_applies("C1_ARM_002", [] as Array[int]))


func test_the_kurgan_top_has_signal_and_the_foot_does_not() -> void:
	assert_true(Ch1Rules.kurgan_top_has(Ch1Rules.KURGAN + Vector3(2.0, 9.0, 0.0)))
	assert_false(Ch1Rules.kurgan_top_has(Ch1Rules.KURGAN + Vector3(30.0, 3.0, 0.0)))
	assert_false(Ch1Rules.kurgan_top_has(Ch1Rules.KURGAN + Vector3(0.0, 0.0, 0.0)))


# ---- timeline -----------------------------------------------------------------------------

func test_a_timeline_fires_each_step_once_in_order() -> void:
	var line: StoryTimeline = StoryTimeline.new().add(1.0, &"a").add(2.0, &"b").add(2.0, &"c").add(5.0, &"d")
	assert_eq(line.advance(0.5), [] as Array[StringName])
	assert_eq(line.advance(0.6), [&"a"] as Array[StringName])
	assert_eq(line.advance(1.0), [&"b", &"c"] as Array[StringName])
	assert_eq(line.advance(0.0), [] as Array[StringName])
	assert_false(line.is_finished())
	assert_eq(line.advance(10.0), [&"d"] as Array[StringName])
	assert_true(line.is_finished())
	assert_eq(line.advance(10.0), [] as Array[StringName])


func test_skipping_ahead_loses_no_step_and_never_goes_back() -> void:
	var line: StoryTimeline = StoryTimeline.new().add(10.0, &"a").add(20.0, &"b").add(30.0, &"c")
	assert_eq(line.skip_to(25.0), [&"a", &"b"] as Array[StringName])
	assert_eq(line.skip_to(5.0), [] as Array[StringName])
	assert_eq(line.clock, 25.0)
	assert_eq(line.time_of(&"c"), 30.0)
	assert_eq(line.time_of(&"zzz"), -1.0)


func test_a_restored_clock_fires_nothing_before_it() -> void:
	var line: StoryTimeline = StoryTimeline.new().add(1.0, &"a").add(2.0, &"b").add(3.0, &"c")
	line.set_clock(2.5)
	assert_eq(line.advance(1.0), [&"c"] as Array[StringName])


func test_the_watch_steps_follow_the_script() -> void:
	var line: StoryTimeline = StoryTimeline.new()
	for step: Array in Ch1Rules.WATCH_STEPS:
		line.add(float(step[0]), step[1] as StringName)
	assert_eq(line.time_of(&"line_16"), 60.0, "about 60 s of meteors")
	assert_eq(line.time_of(&"bell"), 72.0)
	var count: int = 0
	for step: Array in Ch1Rules.WATCH_STEPS:
		count += 1 if step[1] == &"meteor" else 0
	assert_eq(count, 8)
	assert_lt(Ch1Rules.SKIP_FROM, Ch1Rules.SKIP_TARGET)


# ---- path ---------------------------------------------------------------------------------

func test_the_path_walker_finds_points_and_headings() -> void:
	var path: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -10), Vector3(10, 0, -10)])
	assert_eq(PathWalker.length(path), 20.0)
	assert_eq(PathWalker.point_at(path, 5.0), Vector3(0, 0, -5))
	assert_eq(PathWalker.point_at(path, 15.0), Vector3(5, 0, -10))
	assert_eq(PathWalker.point_at(path, 99.0), Vector3(10, 0, -10))
	assert_eq(PathWalker.heading_at(path, 5.0), Vector3(0, 0, -1))
	assert_eq(PathWalker.heading_at(path, 15.0), Vector3(1, 0, 0))
	assert_almost_eq(PathWalker.project(path, Vector3(3, 0, -4)), 4.0, 0.001)
	assert_almost_eq(PathWalker.project(path, Vector3(5, 0, -14)), 15.0, 0.001)
	assert_almost_eq(PathWalker.yaw_of(Vector3(0, 0, -1)), 0.0, 0.001)


# ---- strings ------------------------------------------------------------------------------

## Every translation key the code of these chapters names must exist with an English and a Russian text.
func test_every_key_the_chapter_code_uses_has_both_languages() -> void:
	var known: Dictionary = _csv_rows("res://localization/strings.csv")
	known.merge(_csv_rows("res://localization/ch1.csv"))
	known.merge(_csv_rows("res://localization/ch2.csv"))
	var missing: Array[String] = []
	for key: String in ChapterStrings.keys_used(["res://game/ch1", "res://game/ch2", "res://levels/ch1_steppe", "res://levels/ch2_police"]):
		if not ChapterStrings.is_defined(key, known):
			missing.append(key)
	assert_eq(missing, [] as Array[String], "keys without text")


func test_the_chapter_csv_files_are_clean() -> void:
	for path: String in ["res://localization/ch1.csv", "res://localization/ch2.csv"]:
		var rows: Dictionary = _csv_rows(path)
		assert_gt(rows.size(), 10, path)
		for key: String in rows:
			var row: Array = rows[key]
			assert_ne(String(row[0]).strip_edges(), "", "%s en %s" % [path, key])
			assert_ne(String(row[1]).strip_edges(), "", "%s ru %s" % [path, key])


func _csv_rows(path: String) -> Dictionary:
	return ChapterStrings.read_csv(path)
