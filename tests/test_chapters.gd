extends GutTest
## The story rules: the four-chapter table, endings, saves of the run, the kit and the menus
## (docs/story/NEW_STORY_SPEC.md section 0).


func test_four_chapters_each_in_its_own_level_after_the_old_ones() -> void:
	assert_eq(Chapters.count(), 4)
	var levels: Array = load("res://core/main.gd").LEVELS
	assert_eq(levels.size(), 15)
	# Chapters 1 and 2 are on the artist's maps (12 and 14); chapters 3 and 4 follow the old ones.
	assert_eq(Chapters.level_index(1), 12)
	assert_eq(Chapters.first_chapter_in(12), 1)
	assert_eq(Chapters.level_index(2), 14)
	assert_eq(Chapters.first_chapter_in(14), 2)
	for chapter: int in range(3, 5):
		assert_eq(Chapters.level_index(chapter), 7 + chapter, "chapter %d is level %d" % [chapter, 7 + chapter])
		assert_eq(Chapters.first_chapter_in(7 + chapter), chapter)
	for chapter: int in [1, 2, 3]:
		assert_true(Chapters.needs_new_level(chapter))
	assert_false(Chapters.needs_new_level(4))
	assert_eq(Chapters.first_chapter_in(3), 1, "a level that is no chapter falls back to chapter 1")


func test_the_old_levels_keep_their_indices() -> void:
	var levels: Array = load("res://core/main.gd").LEVELS
	var old: Array[String] = ["sandbox/sandbox", "sandbox/sandbox_b", "arena/arena", "barn_east/barn_east", "ch1_steppe/ch1_steppe", "ch2_police/ch2_police", "ch3_hunt/ch3_hunt", "farm/farm"]
	for index: int in old.size():
		assert_eq(levels[index], "res://levels/%s.tscn" % old[index])


func test_every_level_of_the_table_exists_in_main() -> void:
	for entry: Dictionary in Chapters.TABLE:
		var levels: Array = load("res://core/main.gd").LEVELS
		var path: String = levels[int(entry["level"])]
		assert_true(ResourceLoader.exists(path), path)


func test_only_the_forest_is_permanent_death() -> void:
	for entry: Dictionary in Chapters.TABLE:
		assert_eq(bool(entry["permadeath"]), int(entry["id"]) == 4)
		assert_eq(Chapters.is_permadeath(int(entry["id"])), int(entry["id"]) == 4)
		assert_eq(entry["checkpoint"], "cp%d_0" % int(entry["id"]))


func test_the_ending_follows_the_military() -> void:
	assert_eq(Chapters.ending_for({}), Chapters.ENDING_STATIC)
	assert_eq(Chapters.ending_for({"military_convinced": true}), Chapters.ENDING_SIGNAL)
	assert_eq(Chapters.ending_for({"military_convinced": false}), Chapters.ENDING_STATIC)
	assert_eq(Chapters.ending_for({"military_convinced": "yes"}), Chapters.ENDING_STATIC, "only a real true counts")


func test_evidence_is_retired() -> void:
	for chapter: int in range(1, 6):
		assert_eq(Chapters.missing_evidence(chapter, []), [] as Array[StringName])
	var constants: Dictionary = (Chapters as GDScript).get_script_constant_map()
	assert_false(constants.has("REQUIRED_BY_CHAPTER"))
	assert_false(constants.has("EVIDENCE"))


func test_every_ending_card_and_chapter_text_exists_in_both_languages() -> void:
	var rows: Dictionary = _csv_rows("res://localization/flow.csv")
	for ending: StringName in [Chapters.ENDING_SIGNAL, Chapters.ENDING_STATIC]:
		for key: String in Chapters.ENDING_CARDS[ending]:
			assert_true(rows.has(key), key)
	for entry: Dictionary in Chapters.TABLE:
		for field: String in ["title", "subtitle", "objective"]:
			assert_true(rows.has(String(entry[field])), String(entry[field]))
	for key: String in rows:
		assert_ne((rows[key] as PackedStringArray)[1], "", key)
		assert_ne((rows[key] as PackedStringArray)[2], "", key)


func test_chapter_text_keys_follow_the_naming_rule() -> void:
	for entry: Dictionary in Chapters.TABLE:
		var id: int = int(entry["id"])
		assert_eq(entry["title"], "N%d_TITLE" % id)
		assert_eq(entry["subtitle"], "N%d_SUB" % id)
	var firsts: Array[String] = ["N1_OBJ_RIDE", "N2_OBJ_HELP", "N3_OBJ_FUEL", "N4_OBJ_TRAIL"]
	for index: int in 4:
		assert_eq(Chapters.TABLE[index]["objective"], firsts[index])


func test_a_broken_saved_run_is_tolerated() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.restore({"chapter": 99, "evidence": ["E1", "E1", 5, "Z9"], "story": "no", "deaths": "x"})
	assert_eq(director.chapter, 4)
	assert_eq(director.flags, {})


func test_flags_survive_a_snapshot() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.set_flag(&"military_convinced")
	director.set_flag(&"shells", 3)
	var other: ChapterDirector = ChapterDirector.new()
	add_child_autofree(other)
	other.restore(director.snapshot())
	assert_true(other.flag(&"military_convinced"))
	assert_eq(other.flag(&"shells"), 3)


func test_finishing_the_game_shows_the_ending_once() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.profile_path = "user://test_chapters_profile.cfg"
	director.finish_game(Chapters.ENDING_SIGNAL)
	assert_eq(director.ending, Chapters.ENDING_SIGNAL)
	director.finish_game(Chapters.ENDING_STATIC)
	assert_eq(director.ending, Chapters.ENDING_SIGNAL)
	assert_eq(Profile.new(director.profile_path).endings_found(), 1)
	DirAccess.remove_absolute(director.profile_path)


func test_finishing_without_a_forced_ending_asks_the_flags() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.profile_path = "user://test_chapters_profile2.cfg"
	director.set_flag(&"military_convinced")
	director.finish_game()
	assert_eq(director.ending, Chapters.ENDING_SIGNAL)
	DirAccess.remove_absolute(director.profile_path)
	var wiped: ChapterDirector = ChapterDirector.new()
	add_child_autofree(wiped)
	wiped.profile_path = "user://test_chapters_profile3.cfg"
	wiped.finish_game()
	assert_eq(wiped.ending, Chapters.ENDING_STATIC)
	DirAccess.remove_absolute(wiped.profile_path)


func test_the_summary_lists_time_deaths_survivors_clips_best_and_endings_of_two() -> void:
	var summary: Dictionary = {"seconds": 125, "deaths": 2, "survivors": 3, "team": 4, "clips": 5, "best": 82, "endings": 1}
	var text: String = EndingScreen.summary_text(summary, func(key: String) -> String: return key)
	assert_string_contains(text, "02:05")
	assert_string_contains(text, "END_STAT_SURVIVORS: 3 / 4")
	assert_string_contains(text, "END_STAT_CLIPS: 5")
	assert_string_contains(text, "END_STAT_BEST_CLIP: 82")
	assert_string_contains(text, "1 / 2")
	assert_false(text.contains("/ 3"))


func test_the_ending_summary_counts_clips_and_survivors_from_the_flags() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.set_flag(&"tape", [{"quality": 35}, {"quality": 90}, "junk"])
	director.set_flag(&"dead_chars", ["CHAR_KIRA"])
	var summary: Dictionary = director.ending_summary(61, 2)
	assert_eq(summary["clips"], 3)
	assert_eq(summary["best"], 90)
	assert_eq(summary["team"], 1)
	assert_eq(summary["survivors"], 0, "one player, one dead")


func test_profile_counts_only_the_two_endings_and_the_new_progress() -> void:
	var path: String = "user://test_profile_endings.cfg"
	var profile: Profile = Profile.new(path)
	profile.record_ending("A")
	assert_eq(profile.endings_found(), 0, "the retired story's endings do not count")
	profile.record_ending("SIGNAL")
	profile.record_ending("STATIC")
	profile.record_ending("STATIC")
	assert_eq(Profile.new(path).endings_found(), 2)
	assert_eq(Profile.ENDINGS_TOTAL, 2)
	DirAccess.remove_absolute(path)


func test_old_story_progress_does_not_unlock_new_chapters() -> void:
	var path: String = "user://test_profile_old_progress.cfg"
	var old: ConfigFile = ConfigFile.new()
	old.set_value("story", "reached", 5)
	old.save(path)
	assert_eq(Profile.new(path).reached_chapter(), 1)
	DirAccess.remove_absolute(path)


func _csv_rows(path: String) -> Dictionary:
	var rows: Dictionary = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() >= 3:
			rows[line[0]] = line
	return rows


func test_the_chapter_list_grows_with_progress() -> void:
	var path: String = "user://test_reached_profile.cfg"
	var profile: Profile = Profile.new(path)
	assert_eq(profile.reached_chapter(), 1)
	profile.record_chapter(3)
	profile.record_chapter(2)
	assert_eq(Profile.new(path).reached_chapter(), 3)
	profile.record_chapter(9)
	assert_eq(Profile.new(path).reached_chapter(), 4, "at most the last chapter")
	DirAccess.remove_absolute(path)


func test_main_menu_offers_only_reached_chapters() -> void:
	var menu: MainMenu = add_child_autofree(MainMenu.new())
	watch_signals(menu)
	menu._toggle_chapters()
	assert_true(menu._chapter_list.visible)
	assert_gte(menu._chapter_list.get_child_count(), 1)
	menu._on_chapter(1)
	assert_signal_emitted_with_parameters(menu, "chapter_requested", [1])


func test_two_completions_at_once_advance_only_one_chapter() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.complete_chapter(1)
	director.complete_chapter(1)
	assert_eq(director.chapter, 2)
	director.complete_chapter(1)
	assert_eq(director.chapter, 2, "a stale trigger for chapter 1 is ignored")


func test_team_deaths_survive_a_checkpoint_restore() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.record_team_death()
	director.restore({"chapter": 1, "evidence": [], "story": {}, "deaths": 0})
	assert_eq(director.deaths, 1)


func test_a_flag_may_change_its_type_without_an_error() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.set_flag(&"tape", "text")
	director.set_flag(&"tape", [1, 2])
	assert_eq(director.flag(&"tape"), [1, 2])
	director.set_flag(&"tape", [1, 2])
	assert_eq(director.flag(&"tape"), [1, 2], "the same value again changes nothing")
