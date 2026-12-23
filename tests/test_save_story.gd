extends GutTest
## Saves of the four-chapter story: the version, old saves, clip and dead_chars validation, still paths.

const PATH: String = "user://test_save_story.json"


func after_each() -> void:
	DirAccess.remove_absolute(PATH)


func _clip(uid: String = "0a1b2c3d") -> Dictionary:
	return {"uid": uid, "chapter": 1, "by": "arman", "device": "cam", "at": 30, "duration": 5.0, "scores": {"ARMAN_TAPE": 35}, "best": "ARMAN_TAPE", "quality": 35, "stills": 4}


func _save(version: int, story: Dictionary = {}) -> Dictionary:
	return {
		"save_version": version, "chapter": 1, "level_index": 8, "checkpoint_id": "cp1_0", "seed": 1, "play_time_s": 0,
		"spawn": [0.0, 0.5, 0.0], "world": {}, "inventories": {}, "notebook": {"entries": []},
		"flags": {"chapter": 1, "evidence": [], "story": story, "deaths": 0},
	}


func _write(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func test_the_version_is_two_and_a_current_save_loads() -> void:
	assert_eq(SaveData.VERSION, 2)
	_write(_save(2))
	var result: Dictionary = SaveData.load_save(PATH, 12)
	assert_true(result["ok"], str(result))
	assert_false(SaveData.is_old_version(PATH))


func test_a_save_of_the_old_story_is_reported_as_older_and_never_loaded() -> void:
	_write(_save(1))
	var result: Dictionary = SaveData.load_save(PATH, 12)
	assert_false(result["ok"])
	assert_eq(result["error"], SaveData.OLD_VERSION)
	assert_true(SaveData.is_old_version(PATH))


func test_a_missing_or_garbled_file_is_not_called_old() -> void:
	assert_false(SaveData.is_old_version(PATH))
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("not json")
	file.close()
	assert_false(SaveData.is_old_version(PATH))
	assert_eq(SaveData.load_save(PATH, 12)["error"], SaveData.DAMAGED)


func test_a_good_clip_survives_and_bad_ones_are_dropped() -> void:
	var bad_uid: Dictionary = _clip("xyz")
	var no_scores: Dictionary = _clip("11111111")
	no_scores["scores"] = {"UNICORN": 90}
	var path_trick: Dictionary = _clip("../../etc")
	var story: Dictionary = {"tape": [_clip(), bad_uid, no_scores, path_trick, "text", 5, _clip()]}
	var clean: Dictionary = SaveData.clean_story(story)
	assert_eq((clean["tape"] as Array).size(), 1, "one good clip, the duplicate uid dropped")
	assert_eq((clean["tape"] as Array)[0]["uid"], "0a1b2c3d")


func test_clip_fields_are_clamped_and_typed() -> void:
	var wild: Dictionary = _clip()
	wild["scores"] = {"ZORKA": 500, "FARMER": -4}
	wild["best"] = "nonsense"
	wild["stills"] = 99
	wild["duration"] = INF
	wild["chapter"] = 77
	wild["device"] = "toaster"
	var clip: Dictionary = SaveData.clean_clip(wild)
	assert_eq(clip["scores"], {"ZORKA": 100, "FARMER": 0})
	assert_eq(clip["best"], "ZORKA")
	assert_eq(clip["quality"], 100)
	assert_eq(clip["stills"], SaveData.STILL_SLOTS)
	assert_eq(clip["duration"], 0.0)
	assert_eq(clip["chapter"], Chapters.count())
	assert_eq(clip["device"], "cam")


func test_a_wrong_type_of_tape_or_dead_chars_is_removed() -> void:
	var clean: Dictionary = SaveData.clean_story({"tape": "x", "dead_chars": 5, "police_believed": true})
	assert_false(clean.has("tape"))
	assert_false(clean.has("dead_chars"))
	assert_true(clean["police_believed"], "other flags are untouched")


func test_dead_chars_keep_only_known_characters_once() -> void:
	var clean: Dictionary = SaveData.clean_story({"dead_chars": ["CHAR_KIRA", "CHAR_KIRA", "CHAR_ELVIS", 3]})
	assert_eq(clean["dead_chars"], ["CHAR_KIRA"])


func test_loading_cleans_the_story_of_the_file() -> void:
	_write(_save(2, {"tape": [_clip(), {"uid": "bad"}], "dead_chars": ["CHAR_TIMUR", "x"]}))
	var save: Dictionary = SaveData.load_save(PATH, 12)["save"]
	var story: Dictionary = (save["flags"] as Dictionary)["story"]
	assert_eq((story["tape"] as Array).size(), 1)
	assert_eq(story["dead_chars"], ["CHAR_TIMUR"])


func test_only_stills_inside_the_tape_folder_are_safe() -> void:
	assert_true(SaveData.is_safe_still_path("user://saves/tape/0a1b2c3d_0.png"))
	assert_true(SaveData.is_safe_still_path("user://saves/tape/0a1b2c3d_3.png"))
	for bad: String in [
		"user://saves/tape/0a1b2c3d_4.png", "user://saves/tape/../save_1.json", "user://saves/tape/../../x_0.png",
		"res://icon.svg", "/etc/passwd", "user://saves/tape/0A1B2C3D_0.png", "user://saves/tape/sub/0a1b2c3d_0.png", "",
	]:
		assert_false(SaveData.is_safe_still_path(bad), bad)
	assert_eq(SaveData.still_path("0a1b2c3d", 2), "user://saves/tape/0a1b2c3d_2.png")
	assert_eq(SaveData.still_path("../x", 2), "")
	assert_eq(SaveData.still_path("0a1b2c3d", 9), "")
