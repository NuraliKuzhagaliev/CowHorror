extends GutTest
## The pure rules and numbers of chapter 2.


func test_wheel_steps_go_in_order() -> void:
	var done: Dictionary = {}
	assert_eq(N2Rules.refusal(N2Rules.Step.PULL_BLOCK, done, false), "N2_MSG_NEED_JACK")
	assert_eq(N2Rules.refusal(N2Rules.Step.JACK_UP, done, false), "")
	done[N2Rules.Step.JACK_UP] = true
	assert_eq(N2Rules.refusal(N2Rules.Step.WHEEL_ON, done, false), "N2_MSG_NEED_BLOCK")
	assert_eq(N2Rules.refusal(N2Rules.Step.JACK_UP, done, false), "N2_MSG_ALREADY_DONE")


func test_battery_and_rotor_need_the_hood() -> void:
	assert_eq(N2Rules.refusal(N2Rules.Step.BATTERY, {}, false), "N2_MSG_HOOD_CLOSED")
	assert_eq(N2Rules.refusal(N2Rules.Step.ROTOR, {}, true), "")
	assert_eq(N2Rules.refusal(N2Rules.Step.PETROL, {}, false), "")


func test_all_four_parts_are_needed() -> void:
	var done: Dictionary = {}
	assert_eq(N2Rules.missing_parts(done).size(), 4)
	for step: N2Rules.Step in N2Rules.WHEEL_STEPS:
		done[step] = true
	assert_true(N2Rules.part_done(&"wheel", done))
	assert_eq(N2Rules.missing_parts(done).size(), 3)
	done[N2Rules.Step.BATTERY] = true
	done[N2Rules.Step.ROTOR] = true
	assert_false(N2Rules.missing_parts(done).is_empty())
	done[N2Rules.Step.PETROL] = true
	assert_true(N2Rules.missing_parts(done).is_empty())


func test_second_holder_halves_only_the_nuts() -> void:
	assert_eq(N2Rules.hold_seconds(N2Rules.Step.NUTS, 1), 6.0)
	assert_eq(N2Rules.hold_seconds(N2Rules.Step.NUTS, 2), 3.0)
	assert_eq(N2Rules.hold_seconds(N2Rules.Step.JACK_UP, 2), N2Rules.HOLD_SECONDS[N2Rules.Step.JACK_UP])


func test_cow_speed_and_give_up() -> void:
	assert_true(N2Rules.COW_ROAD_TOP < 19.4)
	assert_false(N2Rules.gives_up(&"grass", 100.0))
	assert_false(N2Rules.gives_up(&"road", 59.0))
	assert_true(N2Rules.gives_up(&"road", 60.0))
	assert_eq(N2Rules.cow_top_speed(&"road", 20.0), 15.0)


func test_surface_follows_the_road() -> void:
	assert_eq(N2Rules.surface_at(Vector3(500.0, 0.0, N2Rules.ROAD_Z)), &"road")
	assert_eq(N2Rules.surface_at(Vector3(500.0, 0.0, N2Rules.ROAD_Z + 30.0)), &"grass")


func test_petrol_lasts_to_the_sign_after_the_chase() -> void:
	# 0.55 L, 600 m off-road and 30 s of idling still reaches the sign, or runs dry on the way: either way before the village.
	var x: float = N2Rules.stall_x(N2Rules.PETROL_LITRES, 600.0, 30.0)
	assert_lte(x, N2Rules.SIGN_AT.x)
	assert_gt(x, N2Rules.JUNCTION_X)


func test_cow_appears_on_any_trigger() -> void:
	assert_false(N2Rules.cow_should_appear(1.0, 50.0, false))
	assert_true(N2Rules.cow_should_appear(1.0, 11.0, false))
	assert_true(N2Rules.cow_should_appear(1.0, 50.0, true))
	assert_true(N2Rules.cow_should_appear(20.0, 50.0, false))


func test_everyone_aboard() -> void:
	assert_false(N2Rules.everyone_aboard(2, 1))
	assert_true(N2Rules.everyone_aboard(2, 2))
	assert_false(N2Rules.everyone_aboard(0, 0))


func test_checkpoint_arming_by_phase() -> void:
	var early: Dictionary[String, bool] = N2Story.armed_for(N2Story.Phase.EXPLORE, 0)
	assert_true(early["cp2_0"])
	assert_false(early["cp2_1"])
	assert_false(early["cp2_3"])
	var repair: Dictionary[String, bool] = N2Story.armed_for(N2Story.Phase.REPAIR, 2)
	assert_true(repair["cp2_1"])
	assert_true(repair["cp2_2"])
	var escape: Dictionary[String, bool] = N2Story.armed_for(N2Story.Phase.ESCAPE, 4)
	assert_true(escape["cp2_3"])


func test_every_text_key_has_english_and_russian() -> void:
	var file: FileAccess = FileAccess.open("res://localization/n2.csv", FileAccess.READ)
	assert_not_null(file)
	var known: Dictionary[String, bool] = {}
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			assert_ne(row[1], "", "en empty: " + row[0])
			assert_ne(row[2], "", "ru empty: " + row[0])
			known[row[0]] = true
	var wanted: Array[String] = []
	for part: StringName in N2Rules.PARTS:
		for rung: int in 3:
			wanted.append(N2Rules.hint_key(part, rung))
	for step: int in N2Repair.PROMPTS:
		wanted.append(N2Repair.PROMPTS[step])
	for key: String in ["N2_NOTE_CAR_TEXT", "N2_GRP_020_S", "N2_GRP_040_G", "N2_MSG_ALL_IN", "N2_OBJ_PARTS", "N2_PROMPT_NUTS"]:
		wanted.append(key)
	for key: String in wanted:
		assert_true(known.has(key), "missing key " + key)


func test_every_key_the_chapter_code_names_exists() -> void:
	var file: FileAccess = FileAccess.open("res://localization/n2.csv", FileAccess.READ)
	var known: Dictionary[String, bool] = {}
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			known[row[0]] = true
	var pattern: RegEx = RegEx.create_from_string("\"(N2_[A-Z0-9_]+)\"")
	for script_name: String in DirAccess.get_files_at("res://game/story/n2"):
		if not script_name.ends_with(".gd"):
			continue
		var text: String = FileAccess.get_file_as_string("res://game/story/n2/" + script_name)
		for hit: RegExMatch in pattern.search_all(text):
			var key: String = hit.get_string(1)
			var base: String = key.trim_suffix("_S").trim_suffix("_G")
			# Spoken lines and `N2_TITLE` style keys live in flow.csv or have _S/_G variants.
			var found: bool = known.has(key) or known.has(key + "_S") or known.has(key + "_G") or known.has(base) or TranslationServer.translate(key) != key
			assert_true(found, "%s names %s which has no text" % [script_name, key])
