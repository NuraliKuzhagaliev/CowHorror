extends GutTest
## The list of checkpoints of a run (the pause menu's "Return to a checkpoint").


func _save(id: String, chapter: int = 1, seed_value: int = 7) -> Dictionary:
	return {
		"save_version": SaveData.VERSION, "chapter": chapter, "level_index": 12, "checkpoint_id": id, "seed": seed_value,
		"spawn": [1.0, 2.0, 3.0], "world": {}, "inventories": {}, "notebook": {"objective": "", "entries": []},
		"flags": {}, "play_time_s": 5,
	}


func after_each() -> void:
	SaveData.remove(CheckpointHistory.PATH)


func _ids(history: CheckpointHistory) -> Array:
	return history.saves.map(func(save: Dictionary) -> String: return save["checkpoint_id"])


func test_the_order_is_kept_and_a_second_visit_replaces_the_first() -> void:
	var history: CheckpointHistory = CheckpointHistory.new()
	for id: String in ["cp1_1", "cp1_1_c", "cp1_2"]:
		history.add(_save(id))
	var again: Dictionary = _save("cp1_1_c")
	again["play_time_s"] = 99
	history.add(again)
	assert_eq(_ids(history), ["cp1_1", "cp1_1_c", "cp1_2"])
	assert_eq(history.saves[1]["play_time_s"], 99)
	again["play_time_s"] = 1
	assert_eq(history.saves[1]["play_time_s"], 99, "a copy of its own")


func test_it_comes_back_from_its_file_for_the_same_run_only() -> void:
	var history: CheckpointHistory = CheckpointHistory.new()
	history.clear(1)
	history.add(_save("cp1_1"))
	history.add(_save("cp1_2"))
	history.write()
	var same: CheckpointHistory = CheckpointHistory.new()
	same.read_for(_save("cp1_2"))
	assert_eq(_ids(same), ["cp1_1", "cp1_2"])
	assert_eq(same.began, 1)
	var other: CheckpointHistory = CheckpointHistory.new()
	other.read_for(_save("cp2_0", 2, 8))
	assert_eq(_ids(other), ["cp2_0"], "another run's file is not mixed in")
	assert_eq(other.began, 0)


func test_an_old_save_without_the_file_still_loads_with_itself_in_the_list() -> void:
	SaveData.remove(CheckpointHistory.PATH)
	var history: CheckpointHistory = CheckpointHistory.new()
	history.read_for(_save("cp1_3"))
	assert_eq(_ids(history), ["cp1_3"])


func test_damaged_entries_are_left_out() -> void:
	var broken: Dictionary = _save("cp1_2")
	broken["spawn"] = "here"
	SaveData.write({"save_version": SaveData.VERSION, "began": "x", "saves": [_save("cp1_1"), broken, 5]}, CheckpointHistory.PATH)
	var history: CheckpointHistory = CheckpointHistory.new()
	history.read_for(_save("cp1_1"))
	assert_eq(_ids(history), ["cp1_1"])
	assert_eq(history.began, 0)


func test_a_test_run_never_touches_the_players_file() -> void:
	assert_true(SaveData.resolve(CheckpointHistory.PATH).begins_with("user://saves_test/"))


func test_every_checkpoint_of_the_game_has_a_name_in_both_languages() -> void:
	var was: String = TranslationServer.get_locale()
	var ids: Array = DevJumps.all().map(func(save: Dictionary) -> String: return save["checkpoint_id"])
	ids.append_array(["cp2_0", FieldEnd.CHECKPOINT, "cp3_0", "cp4_0"])
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for id: String in ids:
			assert_ne(CheckpointHistory.name_key(id), CheckpointHistory.OTHER, "%s %s" % [id, locale])
	assert_eq(CheckpointHistory.name_key("cp9_9"), CheckpointHistory.OTHER)
	TranslationServer.set_locale(was)


func test_the_list_shows_the_latest_first_and_a_client_cannot_choose() -> void:
	var history: CheckpointHistory = CheckpointHistory.new()
	history.began = 1
	history.add(_save("cp1_1"))
	history.add(_save("cp1_2"))
	var list: CheckpointList = add_child_autofree(CheckpointList.new())
	list.open(history, true)
	watch_signals(list)
	var buttons: Array[Node] = list.find_children("*", "CheckpointButton", true, false)
	assert_eq(buttons.size(), 3)
	(buttons[0] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(list, "chosen", [1])
	(buttons[2] as Button).pressed.emit()
	assert_signal_emitted(list, "beginning_chosen")
	list.open(history, false)
	assert_eq(list.find_children("*", "CheckpointButton", true, false).size(), 0)
