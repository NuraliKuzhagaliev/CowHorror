extends GutTest
## Pure rules of chapter 4: seeded codes, dates, spots, label order, resources, pacing, the key-item
## graph, the objective chain, checkpoint arming and the translation keys.

const SEEDS: Array[int] = [1, 77, 4242, 31337, 99999, 123456]


func test_the_ear_tags_spell_the_tank_code() -> void:
	for seed_value: int in SEEDS:
		var chosen: Array[int] = Ch4Rules.chosen_cows(seed_value)
		assert_eq(chosen.size(), 3)
		assert_ne(chosen[0], chosen[1])
		assert_ne(chosen[1], chosen[2])
		assert_ne(chosen[0], chosen[2])
		var tags: Array[int] = Ch4Rules.ear_tags(seed_value)
		var read: String = ""
		for cow: int in chosen:
			read += str(tags[cow])
		assert_eq(read, SeedService.code_for(&"farm_tank", 3, seed_value), "seed %d" % seed_value)


func test_the_loft_fuse_spot_and_the_canister_spot_stay_in_range() -> void:
	var loft: Dictionary = {}
	var fuel: Dictionary = {}
	for seed_value: int in range(1, 200):
		loft[Ch4Rules.fuse_b_spot(seed_value, 3)] = true
		fuel[Ch4Rules.canister_spot(seed_value)] = true
	assert_eq(loft.keys().size(), 3, "all three loft spots occur")
	assert_eq(fuel.keys().size(), 2, "both canister spots occur")


func test_the_label_order_is_a_permutation_that_varies() -> void:
	var seen: Dictionary = {}
	for seed_value: int in range(1, 100):
		var order: Array[StringName] = Ch4Rules.label_order(seed_value)
		assert_eq(order.size(), 3)
		for colour: StringName in Ch4Rules.FUSE_COLOURS:
			assert_true(order.has(colour))
		seen[str(order)] = true
	assert_gt(seen.size(), 3, "the order differs between seeds")


func test_the_date_code_follows_the_rule_of_the_seed() -> void:
	var photos: Dictionary = {}
	var days: Dictionary = {}
	var rules: Dictionary = {}
	for seed_value: int in range(1, 300):
		var setup: Dictionary = Ch4Rules.date_setup(seed_value)
		var code: String = Ch4Rules.date_code(seed_value)
		assert_eq(code.length(), 4, "DDMM")
		if setup["rule"] == Ch4Rules.RULE_RIBBON:
			assert_eq(code, String(setup["photo"]).replace(".", ""))
		else:
			assert_eq(code, String(setup["calendar"]).replace(".", ""))
			assert_true(code.ends_with(Ch4Rules.CALENDAR_MONTH))
		photos[setup["photo"]] = true
		days[setup["calendar"]] = true
		rules[setup["rule"]] = true
	assert_eq(photos.size(), 4)
	assert_eq(days.size(), 4)
	assert_eq(rules.size(), 2)


func test_resources_follow_the_player_count() -> void:
	var expected: Dictionary = {1: [1, 2, 2], 2: [2, 4, 4], 3: [3, 6, 6], 4: [4, 8, 8]}
	for players: int in expected:
		var counts: Dictionary = Ch4Rules.resources(players)
		assert_eq([counts["flares"], counts["batteries"], counts["firecrackers"]], expected[players], "%d players" % players)
	assert_eq(Ch4Rules.resources(9)["flares"], 4, "more than four counts as four")
	assert_eq(Ch4Rules.resources(0)["flares"], 1)


func test_the_spawn_lists_hold_enough_spots_for_four_players() -> void:
	assert_gte(FarmResources.FLARE_SPOTS.size(), 4)
	assert_gte(FarmResources.BATTERY_SPOTS.size(), 8)
	assert_gte(FarmResources.FIRECRACKER_SPOTS.size(), 8)


func test_zorka_enters_the_barn_after_three_minutes_and_roams_when_the_farm_wakes() -> void:
	assert_eq(Ch4Rules.zorka_zones(0.0, false), Ch4Rules.ZORKA_ZONES_EARLY)
	assert_eq(Ch4Rules.zorka_zones(179.0, false), Ch4Rules.ZORKA_ZONES_EARLY)
	assert_true(Ch4Rules.zorka_zones(180.0, false).has(&"barn"))
	assert_true(Ch4Rules.zorka_zones(10.0, true).has(&"gate"))
	for zones: Array[StringName] in [Ch4Rules.ZORKA_ZONES_EARLY, Ch4Rules.ZORKA_ZONES_NORMAL, Ch4Rules.ZORKA_ZONES_AWAKE]:
		assert_false(zones.has(&"house"), "she never patrols the house")
		assert_false(zones.has(&"cellar"))


func test_the_farmer_stays_home_until_the_farm_wakes_up() -> void:
	assert_eq(Ch4Rules.farmer_zones(false, false, false).size(), 0, "not in the world before the reveal")
	assert_eq(Ch4Rules.farmer_zones(true, false, false), Ch4Rules.FARMER_ZONES_HOUSE)
	assert_eq(Ch4Rules.farmer_zones(true, true, false), Ch4Rules.FARMER_ZONES_AWAKE)
	assert_eq(Ch4Rules.farmer_zones(true, true, true), Ch4Rules.FARMER_ZONES_CELLAR, "he guards the cellar while somebody is down there")


func test_the_key_item_graph_can_always_be_completed() -> void:
	assert_true(Ch4Rules.graph_is_completable(), "every step is reachable from nothing")
	assert_true(Ch4Rules.available([] as Array[StringName]).has(&"board"))
	assert_false(Ch4Rules.available([] as Array[StringName]).has(&"fuse_a"), "a fuse needs the code first")
	for step: StringName in Ch4Rules.GRAPH:
		for need: StringName in Ch4Rules.GRAPH[step]:
			assert_true(Ch4Rules.GRAPH.has(need), "%s needs an unknown step %s" % [step, need])


func test_every_step_has_a_solo_path() -> void:
	# The generator needs a wrench (solo) or a second player, never both: the graph lists the wrench as the solo way.
	assert_true(Ch4Rules.GRAPH[&"generator"].has(&"wrench"))
	assert_true(Ch4Rules.GRAPH[&"window"].has(&"crate"), "the window has a solo way: the crate")
	assert_true(Ch4Rules.GRAPH[&"loft"].has(&"ladder"), "the loft has a solo way: the ladder")


func test_the_objective_follows_the_facts() -> void:
	assert_eq(Ch4Progress.objective_for({}), "C4_OBJ_FUSES")
	assert_eq(Ch4Progress.objective_for({&"fuse_a": true, &"fuse_b": true}), "C4_OBJ_HATCH")
	assert_eq(Ch4Progress.objective_for({&"fuse_a": true, &"fuse_b": true, &"hatch": true}), "C4_OBJ_HOUSE")
	assert_eq(Ch4Progress.objective_for({&"hatch": true, &"inside": true}), "C4_OBJ_KEY")
	assert_eq(Ch4Progress.objective_for({&"reveal": true}), "C4_OBJ_ESCAPE")
	assert_eq(Ch4Progress.objective_for({&"reveal": true, &"escaped": true}), "C4_OBJ_GEN")
	assert_eq(Ch4Progress.objective_for({&"gen": true, &"escaped": true}), "C4_OBJ_FUSEBOX")
	assert_eq(Ch4Progress.objective_for({&"power": true}), "C4_OBJ_KEYS")
	assert_eq(Ch4Progress.objective_for({&"power": true, &"keys": true, &"badge": true}), "C4_OBJ_YARD")


func test_checkpoints_open_with_their_facts() -> void:
	var none: Dictionary[String, bool] = FarmCheckpoints.armed_for({})
	for id: String in none:
		assert_false(none[id], id)
	assert_true(FarmCheckpoints.armed_for({&"fuse_a": true})["cp4_1"])
	assert_false(FarmCheckpoints.armed_for({&"fuse_a": true})["cp4_2"], "cp4_2 needs both fuses")
	assert_true(FarmCheckpoints.armed_for({&"fuse_a": true, &"fuse_b": true})["cp4_2"])
	assert_true(FarmCheckpoints.armed_for({&"reveal": true})["cp4_4"])
	assert_true(FarmCheckpoints.armed_for({&"power": true})["cp4_6"])
	var ids: Array[String] = []
	for entry: Dictionary in FarmCheckpoints.TABLE:
		ids.append(entry["id"])
	assert_eq(ids, ["cp4_0", "cp4_1", "cp4_2", "cp4_3", "cp4_4", "cp4_5", "cp4_6", "cp4_7"] as Array[String])


func test_a_key_item_out_of_reach_is_found_but_the_cellar_is_not_out_of_reach() -> void:
	assert_true(KeyItemKeeper.is_out_of_reach(Vector3(0.0, -20.0, 0.0)))
	assert_true(KeyItemKeeper.is_out_of_reach(Vector3(200.0, 0.0, 0.0)))
	assert_false(KeyItemKeeper.is_out_of_reach(Vector3(30.0, -3.7, -40.0)), "the cellar floor is reachable")
	assert_false(KeyItemKeeper.is_out_of_reach(Vector3(20.0, -2.0, -50.0)), "the coal chute is reachable")
	assert_false(KeyItemKeeper.is_out_of_reach(Vector3(0.0, 2.8, -25.0)), "the loft is reachable")


func test_every_text_key_the_chapter_uses_has_english_and_russian() -> void:
	var known: Dictionary = {}
	for path: String in ["res://localization/strings.csv", "res://localization/ch4.csv", "res://localization/flow.csv"]:
		known.merge(_csv(path))
	var missing: Array[String] = []
	for key: String in _referenced_keys():
		var found: bool = _filled(known, key) or (_filled(known, key + "_G") and _filled(known, key + "_S"))
		if not found:
			missing.append(key)
	assert_eq(missing, [] as Array[String], "keys without text in both languages")


func _filled(rows: Dictionary, key: String) -> bool:
	if not rows.has(key):
		return false
	var line: PackedStringArray = rows[key]
	return line.size() >= 3 and line[1].strip_edges() != "" and line[2].strip_edges() != ""


func _csv(path: String) -> Dictionary:
	var rows: Dictionary = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() >= 3:
			rows[line[0]] = line
	return rows


## Every string literal of the chapter's scripts that looks like a text key, plus the generated hint keys.
func _referenced_keys() -> Array[String]:
	var pattern: RegEx = RegEx.new()
	pattern.compile("\"((?:C4|PROMPT|MSG|ITEM|DOC|HINT|OBJ|NOTE)_[A-Z0-9_]+)\"")
	var keys: Dictionary = {}
	var paths: Array[String] = ["res://levels/farm/farm.gd"]
	for dir_path: String in ["res://game/ch4/"]:
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.ends_with(".gd"):
				paths.append(dir_path + file_name)
			elif file_name.ends_with(".tres"):
				paths.append(dir_path + file_name)
		for file_name: String in DirAccess.get_files_at(dir_path + "data/"):
			if file_name.ends_with(".tres"):
				paths.append(dir_path + "data/" + file_name)
	for path: String in paths:
		for match: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			keys[match.get_string(1)] = true
	for tag: String in ["LOFT", "WINDOW", "DESK", "BOX", "HOIST", "GEN"]:
		for step: int in [1, 2, 3]:
			keys["C4_HINT_%s_%d" % [tag, step]] = true
	var list: Array[String] = []
	for key: String in keys.keys():
		list.append(key)
	return list
