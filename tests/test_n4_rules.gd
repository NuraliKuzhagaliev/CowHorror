extends GutTest
## Pure rules of chapter 4: the solo relay plan, the map numbers, the resources and every translation key.

const SOURCES: Array[String] = [
	"res://game/story/n4/n4_story.gd", "res://game/story/n4/n4_station.gd", "res://game/story/n4/n4_forest.gd",
	"res://game/story/n4/n4_scenes.gd", "res://levels/n4_forest/n4_forest.gd",
]


func test_the_solo_walk_plan_is_feasible_at_walking_speed_with_a_forest_detour() -> void:
	var order: Array[int] = N4Rules.best_order()
	assert_eq(order, [0, 2, 1] as Array[int], "A, C, B is the shortest round")
	for detour: float in [1.0, 1.25, 1.4]:
		var plan: Dictionary = N4Rules.solo_plan(order, N4Rules.WALK_SPEED, detour)
		assert_true(plan["feasible"], "detour %.2f: %s" % [detour, plan])
		assert_lte(float(plan["first"]), TimeRelay.MAX_SECONDS)
		for value: float in plan["relays"]:
			assert_gte(value, TimeRelay.MIN_SECONDS)


func test_the_solo_plan_relays_run_out_at_one_moment() -> void:
	var order: Array[int] = N4Rules.best_order()
	var plan: Dictionary = N4Rules.solo_plan(order, N4Rules.WALK_SPEED, 1.2)
	var relays: Array = plan["relays"]
	var clock: float = N4Rules.DIAL_SECONDS
	var ends: Array[float] = [clock + float(relays[0])]
	for visit: int in range(1, 3):
		var from: Vector3 = N4Rules.PANELS[order[visit - 1]]
		var to: Vector3 = N4Rules.PANELS[order[visit]]
		clock += Vector2(from.x, from.z).distance_to(Vector2(to.x, to.z)) * 1.2 / N4Rules.WALK_SPEED + N4Rules.DIAL_SECONDS
		ends.append(clock + float(relays[visit]))
	assert_almost_eq(ends[1], ends[0], 0.01)
	assert_almost_eq(ends[2], ends[0], 0.01)


func test_the_worst_order_is_too_long_for_a_detouring_walker() -> void:
	var plan: Dictionary = N4Rules.solo_plan([0, 1, 2] as Array[int], N4Rules.WALK_SPEED, 1.4)
	assert_false(plan["feasible"], "that is why the hint names the order")


func test_the_dial_snaps_to_five_second_steps() -> void:
	assert_eq(N4Rules.relay_step(97.0), 95.0)
	assert_eq(N4Rules.relay_step(3.0), 10.0)
	assert_eq(N4Rules.relay_step(999.0), 240.0)


func test_walking_distances_match_the_spec_times() -> void:
	var distances: Array[float] = N4Rules.panel_distances()
	var expected: Array[float] = [51.0, 46.0, 44.0]
	for index: int in 3:
		assert_almost_eq(distances[index] / N4Rules.WALK_SPEED, expected[index], 3.0)


func test_the_edge_ring_is_31_m_plus_or_minus_3() -> void:
	assert_eq(N4Rules.edge_radius(0.0), 31.0)
	assert_eq(N4Rules.edge_radius(1.0), 34.0)
	assert_eq(N4Rules.edge_radius(-5.0), 28.0)


func test_the_floodlights_stand_at_the_four_corners() -> void:
	var spots: Array[Vector3] = N4Rules.flood_positions()
	assert_eq(spots.size(), 4)
	for spot: Vector3 in spots:
		assert_almost_eq(absf(spot.x - N4Rules.TOWER.x), 16.0, 0.01)
		assert_almost_eq(absf(spot.z - N4Rules.TOWER.z), 16.0, 0.01)


func test_the_pistol_flares_follow_the_team_size() -> void:
	assert_eq([1, 2, 3, 4].map(func(n: int) -> int: return N4Rules.locker_flares(n)), [2, 3, 4, 5])


func test_the_cabin_footprint() -> void:
	assert_true(N4Rules.in_cabin(Vector3(0.0, 0.5, -262.0)))
	assert_false(N4Rules.in_cabin(Vector3(0.0, 0.5, -256.0)))
	assert_false(N4Rules.in_cabin(Vector3(7.0, 0.5, -262.0)))


func test_every_key_of_the_chapter_has_english_and_russian_text() -> void:
	var pattern: RegEx = RegEx.new()
	pattern.compile("\"(N4_[A-Z0-9_]+)\"")
	var keys: Dictionary[String, bool] = {}
	for path: String in SOURCES:
		var text: String = FileAccess.get_file_as_string(path)
		for found: RegExMatch in pattern.search_all(text):
			keys[found.get_string(1)] = true
	# The text keys played through the narrator are spoken with a _S / _G variant or plainly.
	for key: String in ["N4_TITLE", "N4_SUB", "N4_OBJ_TRAIL"]:
		keys[key] = true
	assert_gt(keys.size(), 30)
	for key: String in keys:
		if key.ends_with("_FILE"):
			continue
		for locale: String in ["en", "ru"]:
			TranslationServer.set_locale(locale)
			var variants: Array[String] = [key, key + "_G", key + "_S"]
			var ok: bool = false
			for candidate: String in variants:
				ok = ok or TranslationServer.translate(candidate) != candidate
			assert_true(ok, "%s has %s text" % [key, locale])
	TranslationServer.set_locale("en")


func test_the_russian_text_is_not_a_copy_of_the_english() -> void:
	var rows: PackedStringArray = FileAccess.get_file_as_string("res://localization/n4.csv").split("\n")
	for row: String in rows:
		var cells: PackedStringArray = row.split(",")
		if cells.size() >= 3 and cells[0].begins_with("N4_") and not cells[0].ends_with("_FILE"):
			assert_ne(cells[1], cells[2], cells[0])
