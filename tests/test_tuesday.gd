extends GutTest
## "On Tuesday I-": he drops back beside one of them and begins to tell it; the crickets drown his letters; the fence cuts him off.
## And what is different on a second evening.

const PATH: String = "user://evenings_unit.cfg"
const ARMAN: String = "N1_SPK_ARMAN"

var _level: Node3D
var _player: Player


func before_each() -> void:
	WhoAnswers.forget()
	_wipe(EveningCount.TEST_PATH)
	_wipe(PATH)


func after_all() -> void:
	WhoAnswers.forget()
	_wipe(EveningCount.TEST_PATH)
	_wipe(PATH)


func _wipe(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _story() -> SteppeStory:
	return _level.get(&"story") as SteppeStory


func _open_the_steppe() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	await wait_seconds(0.4)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.global_position = _level.get(&"spawn_point") as Vector3
	await wait_physics_frames(4)
	_story().set_physics_process(false)


func _tick(seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		_story().tick(0.05)
		_story().friend.advance(0.05)
		_story().swarm._process(0.05)


## The player rides at this pace, on the right of the road, until `done`.
func _ride_until(done: Callable, pace: float = 6.0) -> void:
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	var at: float = maxf(_story().friend.distance - 5.0, 0.0)
	for step: int in 900:
		if done.call():
			return
		at += pace * 0.1
		bike.global_position = PathWalker.point_at(_story()._route, at) + Vector3(0.0, 0.3, 0.8)
		_player.global_position = bike.global_position
		_tick(0.1)


func test_he_drops_back_beside_them_and_says_it() -> void:
	await _open_the_steppe()
	_tick(SteppeStory.SEAT_DELAY + 0.2)
	var tuesday: TuesdayTalk = _story().tuesday
	_ride_until(func() -> bool: return tuesday.step == TuesdayTalk.Step.TELLS)
	assert_eq(tuesday.whom, _player)
	assert_eq(_story().friend.companion, _player)
	var behind: float = _story().friend.distance - RideLead.progress(_story()._route, _player.global_position)
	assert_between(behind, -3.5, 3.6, "beside them, not before them")
	_ride_until(func() -> bool: return _story().swarm.state == LocustSwarm.State.BURST)
	var heard: Array[String] = _story().narrator.heard
	assert_has(heard, "TUE_QUIET", str(heard))
	assert_has(heard, "TUE_1")
	assert_gt(heard.find("SW_LOUD"), heard.find("TUE_QUIET"), "first he is kind to them")
	assert_gt(heard.find("TUE_1"), heard.find("SW_LOUD"), "somebody has said how loud the crickets are")
	_tick(0.1)
	assert_eq(tuesday.step, TuesdayTalk.Step.OVER, "the fence cracks")
	assert_null(_story().friend.companion)
	assert_true(_story().talk.is_over(), "in the middle of it")


## The words of the evening are typed to their end before the fence cracks, also the longest of them, and at the fastest pace.
func test_there_is_time_for_the_words() -> void:
	for evening: int in 2:
		EveningCount.count_this_one()
	await _open_the_steppe()
	_tick(SteppeStory.SEAT_DELAY + 0.2)
	var said_at: Array[float] = [-1.0]
	_story().narrator.said.connect(func(_who: String, key: String) -> void:
		if key == "TUE_3":
			said_at[0] = _story().phase_time)
	_ride_until(func() -> bool: return _story().swarm.state == LocustSwarm.State.BURST, 6.4)
	assert_gt(said_at[0], 0.0, "said")
	var words: float = tr("TUE_3").length() / SpeechVoice.letters_per_second(ARMAN, SpeechVoice.Mood.DROWNED)
	assert_gt(_story().phase_time - said_at[0], words, "to the end of what can be read")


func test_the_locusts_begin_where_they_always_did() -> void:
	await _open_the_steppe()
	_tick(SteppeStory.SEAT_DELAY + 0.2)
	_ride_until(func() -> bool: return _story().swarm.state == LocustSwarm.State.BURST)
	var before_it: float = _story()._swarm_at() - RideLead.progress(_story()._route, _player.global_position)
	assert_almost_eq(before_it, LocustSwarm.BREAKS_FROM + RideLead.BIKE_GAP, 2.0)


func test_who_rings_and_talks_always_answers() -> void:
	WhoAnswers.restore({"0": 1})
	assert_eq(TuesdayTalk.opening_for(0)[0][1], "TUE_QUIET")
	WhoAnswers.restore({"0": 2, "9": 5, "1": "many", "2": NAN})
	assert_eq(TuesdayTalk.opening_for(0)[0][1], "TUE_ANSWERS")
	assert_eq(WhoAnswers.state(), {"0": 2}, "nothing else out of a save")
	WhoAnswers.restore("broken")
	assert_eq(WhoAnswers.state(), {})


func test_a_ring_and_a_voice_are_counted() -> void:
	var noise: NoiseSystem = NoiseSystem.new()
	add_child_autofree(noise)
	var level: Node3D = add_child_autofree(Node3D.new())
	var friend: RoadFriend = RoadFriend.new()
	level.add_child(friend)
	var bell: ArmanBell = ArmanBell.create(level, friend)
	WhoAnswers.create(level, bell)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.character = 2
	add_child_autofree(player)
	bell.rung.emit(1, BikeBell.Voice.values()[0])
	NoiseSystem.report(Vector3.ZERO, 5.0, NoiseSystem.Kind.FOOTSTEP, 1)
	assert_false(WhoAnswers.answers_always(2))
	NoiseSystem.report(Vector3.ZERO, 5.0, NoiseSystem.Kind.VOICE, 1)
	NoiseSystem.report(Vector3.ZERO, 5.0, NoiseSystem.Kind.VOICE, 1)
	assert_eq(WhoAnswers.state(), {"2": 2}, "one sentence is one answer")


func test_every_evening_it_is_longer_and_then_it_is_clear() -> void:
	for locale: String in ["en", "ru"]:
		var before: String = TranslationServer.get_locale()
		TranslationServer.set_locale(locale)
		var last: int = 0
		for key: String in ChapterOneTalks.ON_TUESDAY:
			assert_ne(tr(key), key)
			assert_gt(tr(key).length(), last, locale + " " + key)
			assert_lte(tr(key).length(), 40, "read in the saddle: " + key)
			assert_eq(SpeechVoice.mood_of(key), SpeechVoice.Mood.DROWNED)
			last = tr(key).length()
		TranslationServer.set_locale(before)
	for evening: int in 4:
		assert_eq(TuesdayTalk.sentence(), ChapterOneTalks.ON_TUESDAY[mini(evening, 2)])
		EveningCount.count_this_one()


func test_the_count_of_evenings_survives_a_broken_file() -> void:
	assert_eq(EveningCount.number(PATH), 1)
	EveningCount.count_this_one(PATH)
	assert_eq(EveningCount.number(PATH), 2)
	for rubbish: String in ["[chapter_1]\nseen_the_tape=\"no\"", "[chapter_1]\nseen_the_tape=-7", "[chapter_1]\n", ""]:
		var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(rubbish)
		file.close()
		assert_eq(EveningCount.number(PATH), 1, rubbish)
	EveningCount.count_this_one(PATH)
	assert_eq(EveningCount.number(PATH), 2, "and it is written anew")


func test_a_drowned_line_goes_on_but_cannot_be_read() -> void:
	var label: SpeechLabel = SpeechLabel.new()
	label.bbcode_enabled = true
	var parent: Control = add_child_autofree(Control.new())
	parent.add_child(label)
	label.say(ARMAN, "TUE_1", Color.WHITE)
	var said: String = tr("TUE_1")
	assert_true(label.get_parsed_text().contains(said), label.get_parsed_text())
	assert_false(label.get_parsed_text().contains("x"), "the letters are never shown")
	assert_eq(label.get_parsed_text().length(), (tr(ARMAN) + ": " + said + SpeechVoice.drowned()).length(), "one sign for each letter")
	label.advance(said.length() / SpeechVoice.letters_per_second(ARMAN, SpeechVoice.Mood.DROWNED) + 0.05)
	assert_true(label.typer.is_typing(label._words()), "he talks on")
	assert_gt(label.typer.loudness(label._words()), 0.8)
	label.advance(1.2)
	assert_lt(label.typer.loudness(label._words()), 0.3, "and is hardly heard")
	assert_eq(label.typer.opacity(label._words()), 1.0, "what he has said before can still be read")


func test_on_a_second_evening_the_light_blinks_first() -> void:
	LightTalk.forget()
	var narrator: StoryNarrator = StoryNarrator.new()
	add_child_autofree(narrator)
	for evening: int in 2:
		LightTalk.forget()
		var light: FarLight = FarLight.create(self, Vector3(0.0, 0.0, -900.0), 0.05)
		var answers: LightTalk = LightTalk.create(self, light, Conversation.new(narrator))
		answers._is_hinted = true
		for step: int in 25:
			answers.tick([] as Array[Player], 2, 0.1)
		assert_eq(light.is_blinking(), evening == 1, "nobody has asked it")
		light.free()
		answers.free()
		EveningCount.count_this_one()
	LightTalk.forget()
