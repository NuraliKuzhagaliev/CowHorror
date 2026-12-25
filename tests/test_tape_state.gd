extends GutTest
## CamState (battery, zoom), TapeRecording (samples to a clip), TapeStills (every byte from outside is checked),
## the verdict edges and the playback timeline. Pure rules, no scene.

const TEMP: String = "user://test_tape_stills/"

var _stills: TapeStills


func before_each() -> void:
	_stills = TapeStills.new()
	_stills.root = TEMP


func after_each() -> void:
	var dir: DirAccess = DirAccess.open(TEMP)
	if dir != null:
		for file: String in dir.get_files():
			dir.remove(file)
	DirAccess.remove_absolute(TEMP)


func _png(width: int = 160, height: int = 120, colour: Color = Color(0.4, 0.5, 0.3)) -> PackedByteArray:
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGB8)
	image.fill(colour)
	return image.save_png_to_buffer()


# ---- CamState ----------------------------------------------------------------------------------------------

func test_twenty_minutes_of_recording_leave_the_last_tenth_which_only_the_story_takes() -> void:
	var state: CamState = CamState.new()
	state.recording = true
	for _i: int in 1199:
		state.tick(1.0)
	assert_gt(state.battery, 0.0)
	assert_false(state.tick(1.0), "never empty by use alone: no battery lies on the maps")
	assert_almost_eq(state.battery, CamState.LOWEST_BATTERY, 0.001)
	assert_false(state.is_empty())


func test_idle_viewfinder_and_nightshot_drain_rates() -> void:
	var state: CamState = CamState.new()
	assert_eq(state.drain_rate(), 0.0, "viewfinder down: nothing")
	state.viewfinder_up = true
	assert_eq(state.drain_rate(), 0.25)
	state.night_shot = true
	assert_eq(state.drain_rate(), 0.5)
	state.recording = true
	assert_eq(state.drain_rate(), 1.25)
	state.viewfinder_up = false
	state.recording = false
	assert_eq(state.drain_rate(), 0.0, "NightShot costs nothing with the camera idle and down")


func test_charging_is_one_percent_a_second_and_stops_at_full() -> void:
	var state: CamState = CamState.new()
	state.battery = 0.5
	state.charge(10.0)
	assert_almost_eq(state.battery, 0.6, 0.0001)
	state.charge(1000.0)
	assert_eq(state.battery, 1.0)


func test_zoom_steps_stop_at_the_ends() -> void:
	var state: CamState = CamState.new()
	assert_false(state.step_zoom(-1))
	for _i: int in 7:
		assert_true(state.step_zoom(1))
	assert_eq(state.zoom(), 10.0)
	assert_false(state.step_zoom(1))
	assert_false(state.set_zoom_index(8))
	assert_false(state.set_zoom_index(-1))
	assert_true(state.set_zoom_index(3))
	assert_eq(state.zoom(), 3.0)


# ---- TapeRecording -----------------------------------------------------------------------------------------

func _recording(samples: int, q: float, category: int = Filmable.Category.ZORKA, action: bool = false) -> TapeRecording:
	var rec: TapeRecording = TapeRecording.new()
	rec.uid = "0123abcd"
	for _i: int in samples:
		var found: Dictionary[int, Dictionary] = {category: {"q": q, "action": action}}
		rec.add_sample(found)
	return rec


func test_a_recording_becomes_a_clip_with_scores_and_a_headline() -> void:
	var rec: TapeRecording = _recording(25, 0.8)
	var clip: Dictionary = rec.to_clip(2)
	assert_eq(clip["scores"], {"ZORKA": 80})
	assert_eq(clip["best"], "ZORKA")
	assert_eq(clip["quality"], 80)
	assert_eq(clip["duration"], 5.0)
	assert_eq(clip["stills"], 2)
	assert_eq(SaveData.clean_clip(clip), clip, "it passes the save validation unchanged")


func test_a_clip_shorter_than_one_second_or_with_nothing_in_it_is_dropped() -> void:
	assert_true(_recording(4, 0.9).to_clip(0).is_empty(), "0.8 s")
	assert_false(_recording(5, 0.9).to_clip(0).is_empty(), "1.0 s is kept")
	assert_true(_recording(30, 0.0).to_clip(0).is_empty(), "nothing scored")


func test_a_category_that_appears_late_is_padded_with_zeros() -> void:
	var rec: TapeRecording = TapeRecording.new()
	for index: int in 20:
		var found: Dictionary[int, Dictionary] = {}
		if index >= 5:
			found[Filmable.Category.REMAINS] = {"q": 1.0, "action": false}
		rec.add_sample(found)
	assert_eq(rec.scores()["REMAINS"], 100, "15 good samples in a row")


func test_the_headline_is_the_best_weighted_category() -> void:
	assert_eq(TapeRecording.headline({"ZORKA": 40, "REMAINS": 60}), "ZORKA", "80 points beat 45")
	assert_eq(TapeRecording.headline({"ZORKA": 20, "FARMER": 60}), "FARMER")
	assert_eq(TapeRecording.headline({"WRECK": 50}), "WRECK")


func test_the_action_flag_gives_the_bonus_and_marks_the_strongest_sample() -> void:
	var rec: TapeRecording = _recording(15, 0.5, Filmable.Category.ZORKA_ATTACK, true)
	assert_eq(rec.scores()["ZORKA_ATTACK"], 65)
	assert_eq(rec.action_sample, 0, "the first sample set the strongest action value")


func test_new_best_samples_are_reported_for_the_stills() -> void:
	var rec: TapeRecording = TapeRecording.new()
	var weak: Dictionary[int, Dictionary] = {Filmable.Category.ZORKA: {"q": 0.2, "action": false}}
	var strong: Dictionary[int, Dictionary] = {Filmable.Category.ZORKA: {"q": 0.9, "action": false}}
	assert_true(rec.add_sample(weak).has("best"))
	assert_false(rec.add_sample(weak).has("best"))
	assert_true(rec.add_sample(strong).has("best"))
	assert_eq(rec.best_sample, 2)


# ---- TapeStills --------------------------------------------------------------------------------------------

func test_a_good_png_is_stored_and_read_back() -> void:
	assert_true(_stills.put("0123abcd", 0, _png()))
	assert_eq(_stills.count("0123abcd"), 1)
	assert_not_null(_stills.texture("0123abcd", 0))
	assert_null(_stills.texture("0123abcd", 1), "an empty slot is null, never an invented picture")


func test_bad_stills_are_refused() -> void:
	assert_false(_stills.put("0123abcd", 4, _png()), "slot out of range")
	assert_false(_stills.put("../../evil", 0, _png()), "uid is not 8 hex digits")
	assert_false(_stills.put("0123abcd", 0, PackedByteArray([1, 2, 3, 4])), "not a PNG")
	assert_false(_stills.put("0123abcd", 0, PackedByteArray()), "empty")
	assert_false(_stills.put("0123abcd", 0, _png(161, 120)), "too wide")
	assert_false(_stills.put("0123abcd", 0, _png(160, 121)), "too tall")
	var noise: Image = Image.create(160, 120, false, Image.FORMAT_RGB8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for y: int in 120:
		for x: int in 160:
			noise.set_pixel(x, y, Color(rng.randf(), rng.randf(), rng.randf()))
	assert_gt(noise.save_png_to_buffer().size(), TapeStills.MAX_BYTES)
	assert_false(_stills.put("0123abcd", 0, noise.save_png_to_buffer()), "over 24 KB")
	assert_eq(_stills.count("0123abcd"), 0)


func test_encode_shrinks_big_pictures_and_drops_hopeless_ones() -> void:
	var big: Image = Image.create(640, 360, false, Image.FORMAT_RGBA8)
	big.fill(Color(0.2, 0.3, 0.2))
	var bytes: PackedByteArray = TapeStills.encode(big)
	assert_false(bytes.is_empty())
	assert_not_null(TapeStills.decode(bytes))
	assert_eq(TapeStills.decode(bytes).get_size(), Vector2i(160, 120))
	assert_true(TapeStills.encode(null).is_empty())
	var noise: Image = Image.create(160, 120, false, Image.FORMAT_RGB8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for y: int in 120:
		for x: int in 160:
			noise.set_pixel(x, y, Color(rng.randf(), rng.randf(), rng.randf()))
	var shrunk: PackedByteArray = TapeStills.encode(noise)
	assert_true(shrunk.is_empty() or shrunk.size() <= TapeStills.MAX_BYTES, "never above the limit")


func test_the_files_round_trip_and_stay_inside_the_folder() -> void:
	_stills.put("0123abcd", 0, _png())
	_stills.put("0123abcd", 3, _png(88, 72))
	assert_eq(_stills.write_files("0123abcd"), 2)
	assert_true(FileAccess.file_exists(TEMP + "0123abcd_0.png"))
	assert_true(FileAccess.file_exists(TEMP + "0123abcd_3.png"))
	var other: TapeStills = TapeStills.new()
	other.root = TEMP
	assert_eq(other.read_files("0123abcd"), 2)
	assert_eq(other.count("0123abcd"), 2)
	assert_eq(_stills.path("../x", 0), "")
	assert_true(SaveData.is_safe_still_path(SaveData.still_path("0123abcd", 2)))
	assert_false(SaveData.is_safe_still_path("user://saves/tape/../../x_0.png"))
	assert_false(SaveData.is_safe_still_path("user://other/0123abcd_0.png"))


func test_a_corrupt_file_is_ignored_on_read() -> void:
	DirAccess.make_dir_recursive_absolute(TEMP)
	var handle: FileAccess = FileAccess.open(TEMP + "0123abcd_1.png", FileAccess.WRITE)
	handle.store_buffer(PackedByteArray([9, 9, 9]))
	handle.close()
	assert_eq(_stills.read_files("0123abcd"), 0)


func test_delete_and_sweep_remove_only_what_they_should() -> void:
	for uid: String in ["0123abcd", "0123abce"]:
		_stills.put(uid, 0, _png())
		_stills.write_files(uid)
	var stranger: FileAccess = FileAccess.open(TEMP + "notes.txt", FileAccess.WRITE)
	stranger.store_string("keep me")
	stranger.close()
	_stills.delete("0123abcd")
	assert_false(FileAccess.file_exists(TEMP + "0123abcd_0.png"))
	assert_true(FileAccess.file_exists(TEMP + "0123abce_0.png"))
	var keep: Array[String] = []
	assert_eq(_stills.sweep(keep), 1)
	assert_false(FileAccess.file_exists(TEMP + "0123abce_0.png"))
	assert_true(FileAccess.file_exists(TEMP + "notes.txt"), "files that are not stills are never touched")
	assert_false(_stills.has_clip("0123abce"))


# ---- verdict edges and playback timeline -------------------------------------------------------------------

func _clip(category: String, quality: int) -> Dictionary:
	return {"scores": {category: quality}}


func test_the_military_edges() -> void:
	assert_true(TapeVerdict.military_convinced([_clip("ZORKA", 75)] as Array[Dictionary]), "a clear cow at 75")
	assert_false(TapeVerdict.military_convinced([_clip("ZORKA", 74)] as Array[Dictionary]))
	assert_true(TapeVerdict.military_convinced([_clip("ZORKA_ATTACK", 75)] as Array[Dictionary]))
	assert_false(TapeVerdict.military_convinced([_clip("FARMER", 100)] as Array[Dictionary]), "150 is not 300 and not a cow")
	var sum: Array[Dictionary] = [_clip("FARMER", 100), _clip("ZORKA", 70), _clip("REMAINS", 100)]
	assert_true(TapeVerdict.military_convinced(sum), "150 + 140 + 75 = 365")
	var short: Array[Dictionary] = [_clip("FARMER", 100), _clip("REMAINS", 100), _clip("WRECK", 100)]
	assert_eq(TapeLog.score_of(short), 275)
	assert_false(TapeVerdict.military_convinced(short), "275 is not 300")
	short.append(_clip("ARMAN_TAPE", 35))
	assert_true(TapeVerdict.military_convinced(short), "Arman's tape makes it 310")
	assert_false(TapeVerdict.military_convinced([] as Array[Dictionary]))


func test_the_playback_timeline() -> void:
	assert_eq(TapePlayback.duration_of(4), 22.0)
	assert_eq(TapePlayback.duration_of(0), 2.0)
	assert_eq(TapePlayback.frame_at(0.5, 2)["clip"], -1)
	assert_eq(TapePlayback.frame_at(1.0, 2), {"clip": 0, "slot": 0, "into": 0.0})
	assert_eq(TapePlayback.frame_at(2.3, 2)["slot"], 1)
	assert_eq(TapePlayback.frame_at(5.9, 2)["slot"], 3, "the last still is held to the end of the clip")
	assert_eq(TapePlayback.frame_at(6.1, 2)["clip"], 1)
	assert_eq(TapePlayback.frame_at(11.5, 2)["clip"], 2, "the outro")


func test_the_playback_scene_takes_only_valid_distinct_uids_at_most_four() -> void:
	var raw: Array = ["0123abcd", "0123abcd", "../x", 7, "0123abce", "0123abcf", "01230000", "01230001"]
	var clean: Array[String] = TapePlayback.clean_uids(raw)
	assert_eq(clean, ["0123abcd", "0123abce", "0123abcf", "01230000"] as Array[String])
	assert_eq(TapePlayback.clean_uids("nope"), [] as Array[String])
	var scene: CutsceneScript = TapePlayback.build({"uids": ["0123abcd", "0123abce"]})
	assert_eq(scene.duration(), 12.0)
	assert_true(scene.takes_camera and scene.skippable)
	assert_eq(scene.signature(), TapePlayback.build({"uids": ["0123abcd", "0123abce"]}).signature(), "every peer builds the same scene")
