extends GutTest
## TapeLog (the clips in the story flags) and TapeVerdict (what the police and the military believe).

var _story: ChapterDirector
var _log: TapeLog


func before_each() -> void:
	_story = add_child_autofree(ChapterDirector.new())
	_log = add_child_autofree(TapeLog.new())


func _clip(category: Filmable.Category, quality: int, uid: String = "") -> Dictionary:
	var name: String = Filmable.category_name(category)
	return {"uid": uid, "chapter": 1, "by": "kira", "device": "cam", "at": 1, "duration": 3.0, "scores": {name: quality}, "best": name, "quality": quality, "stills": 0}


func test_current_follows_the_node() -> void:
	assert_same(TapeLog.current, _log)
	_log.free()
	assert_null(TapeLog.current)


func test_an_empty_log_scores_nothing() -> void:
	assert_eq(_log.clips().size(), 0)
	assert_eq(_log.score(), 0)
	assert_eq(_log.top_uids(3).size(), 0)
	assert_eq(_log.best_quality(Filmable.Category.ZORKA), 0)


func test_a_scripted_clip_is_stored_in_the_flags_and_announced() -> void:
	watch_signals(_log)
	var uid: String = _log.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 35, [] as Array[Image])
	assert_eq(uid.length(), 8)
	assert_signal_emitted_with_parameters(_log, "clip_added", [uid])
	assert_eq(_log.clips().size(), 1)
	assert_eq(_log.best_quality(Filmable.Category.ARMAN_TAPE), 35)
	assert_eq(_story.flag(&"tape").size(), 1, "the flag carries it into the saves")
	assert_eq(_log.score(), 35, "weight 1.0")


func test_bad_scripted_clips_are_refused() -> void:
	assert_eq(_log.add_scripted_clip(99, 50, [] as Array[Image]), "")
	assert_push_error_count(1)
	assert_eq(_log.clips().size(), 0)
	var no_story: TapeLog = autofree(TapeLog.new())
	_story.free()
	assert_eq(no_story.add_scripted_clip(Filmable.Category.ZORKA, 50, [] as Array[Image]), "")


func test_the_log_is_full_at_the_cap() -> void:
	var list: Array = []
	for index: int in TapeLog.MAX_CLIPS:
		list.append(_clip(Filmable.Category.ZORKA, 10, "%08x" % index))
	_story.set_flag(&"tape", list)
	assert_eq(_log.add_scripted_clip(Filmable.Category.ZORKA, 50, [] as Array[Image]), "")
	assert_eq(_log.clips().size(), TapeLog.MAX_CLIPS)


func test_quality_is_clamped() -> void:
	_log.add_scripted_clip(Filmable.Category.ZORKA, 500, [] as Array[Image])
	assert_eq(_log.best_quality(Filmable.Category.ZORKA), 100)


func test_the_score_takes_the_best_per_category_times_the_weight() -> void:
	var list: Array[Dictionary] = [
		_clip(Filmable.Category.ZORKA, 40), _clip(Filmable.Category.ZORKA, 80),
		_clip(Filmable.Category.FARMER, 60), _clip(Filmable.Category.WRECK, 100),
	]
	# 80 * 2.0 + 60 * 1.5 + 100 * 0.5 = 160 + 90 + 50
	assert_eq(TapeLog.score_of(list), 300)
	var perfect: Array[Dictionary] = []
	for category: int in Filmable.WEIGHTS.size():
		var quality: int = 35 if category == Filmable.Category.ARMAN_TAPE else 100
		perfect.append(_clip(category as Filmable.Category, quality))
	assert_eq(TapeLog.score_of(perfect), 760, "the most the tape can give: Arman's 35 and 100 everywhere else")


func test_the_top_clips_are_by_weighted_quality_and_ties_by_age() -> void:
	_story.set_flag(&"tape", [
		_clip(Filmable.Category.WRECK, 100, "aaaaaaaa"), _clip(Filmable.Category.ZORKA, 60, "bbbbbbbb"),
		_clip(Filmable.Category.ZORKA, 60, "cccccccc"), _clip(Filmable.Category.ZORKA_ATTACK, 10, "dddddddd"),
	])
	assert_eq(_log.top_uids(3), ["bbbbbbbb", "cccccccc", "aaaaaaaa"] as Array[String])
	assert_eq(_log.top_uids(0).size(), 0)
	assert_eq(_log.top_uids(-3).size(), 0)
	assert_eq(_log.top_uids(99).size(), 4)
	assert_eq(_log.score(["aaaaaaaa", "dddddddd"] as Array[String]), 50 + 25)


func test_a_garbled_flag_is_read_as_an_empty_log() -> void:
	_story.set_flag(&"tape", "oops")
	assert_eq(_log.clips().size(), 0)
	_story.set_flag(&"tape", [1, "x", null, _clip(Filmable.Category.ZORKA, 50, "eeeeeeee")])
	assert_eq(_log.clips().size(), 1)


func test_the_police_believe_a_shown_tape_of_220() -> void:
	assert_true(TapeVerdict.police_believes(220, true))
	assert_false(TapeVerdict.police_believes(219, true))
	assert_false(TapeVerdict.police_believes(760, false), "not shown: no belief")


func test_the_military_want_300_or_one_clear_cow() -> void:
	assert_false(TapeVerdict.military_convinced([] as Array[Dictionary]))
	assert_true(TapeVerdict.military_convinced([_clip(Filmable.Category.ZORKA, 75)] as Array[Dictionary]), "one clear cow")
	assert_true(TapeVerdict.military_convinced([_clip(Filmable.Category.ZORKA_ATTACK, 75)] as Array[Dictionary]))
	assert_false(TapeVerdict.military_convinced([_clip(Filmable.Category.ZORKA, 74)] as Array[Dictionary]))
	assert_false(TapeVerdict.military_convinced([_clip(Filmable.Category.FARMER, 100)] as Array[Dictionary]), "150 only")
	var sum: Array[Dictionary] = [_clip(Filmable.Category.FARMER, 100), _clip(Filmable.Category.REMAINS, 100), _clip(Filmable.Category.WRECK, 100), _clip(Filmable.Category.ARMAN_TAPE, 100)]
	assert_true(TapeVerdict.military_convinced(sum), "150 + 75 + 50 + 100 = 375")
	assert_true(TapeVerdict.military_convinced([{"scores": {"ZORKA": 80}}] as Array[Dictionary]))
	assert_false(TapeVerdict.military_convinced([{"scores": "x"}, {"scores": {"UNICORN": 100}}] as Array[Dictionary]))
