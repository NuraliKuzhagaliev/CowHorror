extends GutTest
## The main menu remembers where the team stopped; a save that is missing or broken shows the evening before it all.

const PATH: String = "user://test_menu_place.json"


func after_each() -> void:
	SaveData.remove(PATH)


func _save(checkpoint: String, chapter: int) -> Dictionary:
	return {
		"save_version": SaveData.VERSION, "checkpoint_id": checkpoint, "chapter": chapter, "level_index": 12, "seed": 1, "play_time_s": 1.0,
		"spawn": [0.0, 0.0, 0.0], "world": {}, "inventories": {}, "flags": {}, "notebook": {},
	}


func _write_raw(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(SaveData.resolve(PATH).get_base_dir())
	var file: FileAccess = FileAccess.open(SaveData.resolve(PATH), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_each_stretch_of_the_story_has_its_picture() -> void:
	for pair: Array in [
		["cp1_0", 1, MenuPlace.Place.NIGHT], ["cp1_3", 1, MenuPlace.Place.NIGHT], ["cp1_4", 1, MenuPlace.Place.TREE], ["cp1_6", 1, MenuPlace.Place.TREE],
		["cp2_1", 2, MenuPlace.Place.FARM], ["cp9_unknown", 1, MenuPlace.Place.NIGHT],
	]:
		assert_true(SaveData.write(_save(pair[0], pair[1]), PATH))
		assert_eq(MenuPlace.of_the_save(PATH), pair[2], str(pair[0]))


func test_without_a_save_that_can_be_read_it_is_the_sunset() -> void:
	assert_eq(MenuPlace.of_the_save(PATH), MenuPlace.Place.SUNSET, "no save")
	for broken: String in ["", "{\"save_version\": ", "[]", "{\"save_version\": 1}", JSON.stringify({"save_version": SaveData.VERSION, "checkpoint_id": "cp1_5"})]:
		_write_raw(broken)
		assert_eq(MenuPlace.of_the_save(PATH), MenuPlace.Place.SUNSET, broken)


func test_the_checkpoints_after_the_tree_exist() -> void:
	for id: String in MenuPlace.AFTER_THE_TREE:
		assert_ne(CheckpointHistory.name_key(id), "", id)


func test_every_place_has_its_pictures_and_its_sound() -> void:
	for place: MenuPlace.Place in MenuPlace.Place.values() as Array[MenuPlace.Place]:
		assert_eq(Vector2i(MenuPlace.picture(place).get_size()), MenuStage.PICTURE, str(place))
		var life: Texture2D = MenuPlace.life(place)
		assert_eq(life.get_width() % MenuStage.LIFE_WIDTH, 0)
		assert_lte(MenuPlace.LIVES_FROM[place] + life.get_height(), MenuStage.PICTURE.y)
		assert_eq(MenuStage.CAMERA_AT + MenuPlace.camera(place).get_size(), Vector2(MenuStage.PICTURE), "the camcorder reaches the corner")
		assert_has(AiSfx.LOOPS, MenuPlace.SOUNDS[place])


func test_the_moments_go_there_and_back() -> void:
	var seen: Array[int] = []
	for count: int in 7:
		seen.append(MenuStage.moment_of(count, 3))
	assert_eq(seen, [0, 1, 2, 3, 2, 1, 0] as Array[int])
	assert_eq(MenuStage.moment_of(5, 0), 0, "a picture that does not move")
