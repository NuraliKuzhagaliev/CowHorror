extends GutTest
## The story rules: chapter table, evidence, endings, saves of the run (docs/GDD.md sections 8, 13, 15).


func test_five_chapters_and_the_farm_is_shared_by_four_and_five() -> void:
	assert_eq(Chapters.count(), 5)
	assert_eq(Chapters.level_index(4), Chapters.level_index(5))
	assert_false(Chapters.needs_new_level(4))
	assert_true(Chapters.needs_new_level(3))
	assert_eq(Chapters.first_chapter_in(Chapters.level_index(5)), 4)


func test_every_level_of_the_table_exists_in_main() -> void:
	for entry: Dictionary in Chapters.TABLE:
		var levels: Array = load("res://core/main.gd").LEVELS
		var path: String = levels[int(entry["level"])]
		assert_true(ResourceLoader.exists(path), path)


func test_endings_follow_c_then_b_then_a() -> void:
	var all: Array = Chapters.EVIDENCE.duplicate()
	assert_eq(Chapters.ending_for([], false), Chapters.ENDING_A)
	assert_eq(Chapters.ending_for([], true), Chapters.ENDING_B)
	assert_eq(Chapters.ending_for(all, false), Chapters.ENDING_C)
	assert_eq(Chapters.ending_for(all, true), Chapters.ENDING_C)
	all.erase(&"E5")
	assert_eq(Chapters.ending_for(all, false), Chapters.ENDING_A)


func test_every_ending_card_has_text_in_both_languages() -> void:
	var rows: Dictionary = _csv_rows("res://localization/flow.csv")
	for ending: StringName in Chapters.ENDING_CARDS:
		for key: String in Chapters.ENDING_CARDS[ending]:
			assert_true(rows.has(key), key)
	for entry: Dictionary in Chapters.TABLE:
		for field: String in ["title", "subtitle", "objective"]:
			assert_true(rows.has(String(entry[field])), String(entry[field]))


func test_evidence_is_counted_once_and_saved() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.collect_evidence(&"E3")
	director.collect_evidence(&"E3")
	director.collect_evidence(&"nonsense")
	assert_eq(director.evidence, [&"E3"] as Array[StringName])
	var saved: Dictionary = director.snapshot()
	var other: ChapterDirector = ChapterDirector.new()
	add_child_autofree(other)
	other.restore(saved)
	assert_eq(other.evidence, [&"E3"] as Array[StringName])
	assert_eq(other.chapter, director.chapter)


func test_a_broken_saved_run_is_tolerated() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.restore({"chapter": 99, "evidence": ["E1", "E1", 5, "Z9"], "story": "no", "deaths": "x"})
	assert_eq(director.chapter, 5)
	assert_eq(director.evidence, [&"E1"] as Array[StringName])
	assert_eq(director.flags, {})


func test_flags_drive_the_ending() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.set_flag(&"barn_burned")
	assert_true(director.flag(&"barn_burned"))
	assert_eq(Chapters.ending_for(director.evidence, bool(director.flag(&"barn_burned"))), Chapters.ENDING_B)


func test_finishing_the_game_shows_the_ending_once() -> void:
	var director: ChapterDirector = ChapterDirector.new()
	add_child_autofree(director)
	director.profile_path = "user://test_chapters_profile.cfg"
	director.finish_game(Chapters.ENDING_A)
	DirAccess.remove_absolute(director.profile_path)
	assert_eq(director.ending, Chapters.ENDING_A)
	director.finish_game(Chapters.ENDING_B)
	assert_eq(director.ending, Chapters.ENDING_A)


func test_summary_lists_time_deaths_evidence_endings() -> void:
	var text: String = EndingScreen.summary_text({"seconds": 125, "deaths": 2, "evidence": 5, "endings": 1}, func(key: String) -> String: return key)
	assert_string_contains(text, "02:05")
	assert_string_contains(text, "5 / 7")
	assert_string_contains(text, "1 / 3")


func test_kit_places_the_pistol_and_the_flares_of_the_chapter() -> void:
	var level: Node3D = Node3D.new()
	add_child_autofree(level)
	var placed: Array[WorldItem] = StartKit.place(level, Vector3.ZERO, 3)
	assert_eq(placed.size(), 3, "chapter 3: the pistol and two flares")
	var later: Node3D = Node3D.new()
	add_child_autofree(later)
	assert_eq(StartKit.place(later, Vector3.ZERO, 4).size(), 2, "chapter 4: the pistol and one flare")
	var empty: Node3D = Node3D.new()
	add_child_autofree(empty)
	assert_eq(StartKit.place(empty, Vector3.ZERO, 1).size(), 0)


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
