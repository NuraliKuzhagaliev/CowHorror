extends GutTest
## Chapter 1's talks: every line has words in both languages, somebody says it in every possible team, and nobody who is
## not in the game is spoken for.

const LINES: String = "res://localization/ch1_script.csv"
const TIM: int = 0
const ALI: int = 1
const DAN: int = 2
const KIR: int = 3

var _narrator: StoryNarrator
var _said: Array[String] = []
var _speakers: Array[String] = []


func before_each() -> void:
	_narrator = add_child_autofree(StoryNarrator.new()) as StoryNarrator
	_said.clear()
	_speakers.clear()
	_narrator.said.connect(func(speaker: String, key: String) -> void:
		_speakers.append(speaker)
		_said.append(key))


func _team(characters: Array[int]) -> void:
	for index: int in characters.size():
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = str(index + 1)
		player.character = characters[index]
		add_child_autofree(player)


func _hear(beats: Array) -> Array[String]:
	_said.clear()
	_speakers.clear()
	var talk: Conversation = Conversation.new(_narrator)
	talk.play(beats, Vector3.ZERO)
	for step: int in 4000:
		if talk.is_over():
			break
		talk.tick(0.1, Vector3.ZERO)
	assert_true(talk.is_over())
	return _said


static func _all_talks() -> Dictionary:
	var out: Dictionary = {}
	var constants: Dictionary = (ChapterOneTalks as Script).get_script_constant_map()
	for key: String in constants:
		if constants[key] is Array and not (constants[key] as Array).is_empty() and constants[key][0] is Array:
			if constants[key][0][0] is Array:
				for index: int in (constants[key] as Array).size():
					out["%s_%d" % [key, index]] = constants[key][index]
			else:
				out[key] = constants[key]
	for tag: String in ChapterOneTalks.MEET:
		out["MEET_" + tag] = ChapterOneTalks.MEET[tag]
	return out


func test_every_line_is_there_in_both_languages() -> void:
	var file: FileAccess = FileAccess.open(LINES, FileAccess.READ)
	file.get_csv_line()
	var count: int = 0
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 3:
			continue
		count += 1
		assert_false(row[1].strip_edges().is_empty(), row[0])
		assert_false(row[2].strip_edges().is_empty(), row[0])
		assert_ne(tr(row[0]), row[0], "loaded: " + row[0])
	assert_gt(count, 130)


func test_every_beat_has_words_for_whoever_says_it() -> void:
	for character: int in 4:
		for solo: bool in [true, false]:
			for talk: Array in _all_talks().values():
				for beat: Array in talk:
					var who: String = str(beat[0])
					if who.begins_with("1:") != solo and (who.begins_with("1:") or who.begins_with("2:")) or solo and who.ends_with("?"):
						continue
					if str(beat[1]).begins_with("S1_CREW") and solo or str(beat[1]) == "S1_MEET" and not solo:
						continue
					assert_ne(DialogueDirector.resolve(str(beat[1]), character, solo), "", "%s, character %d, solo %s" % [beat[1], character, solo])


func test_one_player_alone_gets_the_lines_for_one() -> void:
	_team([TIM])
	assert_eq(_hear(ChapterOneTalks.RIDE_2), ["S2_SKY_S", "S2_WORTH", "S2_HOW_FAR"] as Array[String])
	assert_eq(_hear(ChapterOneTalks.MEET_ALONE), ["S1_MEET_S_TIM", "S1_EMPTY"] as Array[String])
	assert_eq(_hear(ChapterOneTalks.NOBODY), ["S4_NOBODY_S", "S4_NOTE"] as Array[String])
	assert_eq(_speakers, ["N1_SPK_ARMAN", "CHAR_TIMUR"] as Array[String])


func test_the_friend_calls_a_lone_hero_by_their_name() -> void:
	_team([KIR])
	assert_eq(_hear(ChapterOneTalks.MEET_ALONE), ["S1_MEET_S_KIR", "S1_EMPTY"] as Array[String])
	assert_eq(_speakers[1], "CHAR_KIRA", "and she answers herself")
	assert_eq(_hear(ChapterOneTalks.GO_LOOK), ["S5_THING_S_KIR"] as Array[String])
	assert_eq(_hear(ChapterOneTalks.READY), ["S8_READY_S_KIR"] as Array[String])


func test_four_say_everything_that_is_theirs() -> void:
	_team([TIM, ALI, DAN, KIR])
	assert_eq(_hear(ChapterOneTalks.RIDE_2), ["S2_SKY_G", "S2_MIDNIGHT", "S2_EAT", "S2_SURVIVE"] as Array[String])
	assert_eq(_speakers, ["CHAR_ALINA", "CHAR_DANIL", "CHAR_KIRA", "CHAR_TIMUR"] as Array[String])
	assert_eq(_hear(ChapterOneTalks.RIDE_1), ["S2_WHERE", "S2_COUSIN", "S2_GAME", "S2_EYES", "S2_TIED"] as Array[String])


func test_nobody_answers_somebody_who_is_not_there() -> void:
	_team([ALI, KIR])
	assert_eq(_hear(ChapterOneTalks.RIDE_2), ["S2_SKY_G", "S2_FAR_ASK"] as Array[String], "no Danil: nobody asks him why he did not eat")
	assert_false("CHAR_TIMUR" in _speakers or "CHAR_DANIL" in _speakers)
	assert_eq(_hear(ChapterOneTalks.NOBODY)[0], "S4_NOBODY")
	assert_eq(_speakers[0], "N1_SPK_ARMAN", "the friend says Danil's line")


func test_the_one_who_did_it_speaks() -> void:
	_team([TIM, DAN])
	var talk: Conversation = Conversation.new(_narrator)
	talk.play(ChapterOneTalks.FLYER, Vector3.ZERO, 2)
	# Both test players belong to peer 1: an unknown peer falls back to the nearest.
	talk.tick(0.1, Vector3.ZERO)
	assert_eq(_said, ["S3_FLYER"] as Array[String])


func test_a_talk_can_be_stopped_and_leaves_nothing() -> void:
	_team([TIM])
	var talk: Conversation = Conversation.new(_narrator)
	talk.play(ChapterOneTalks.RIDE_1, Vector3.ZERO)
	talk.tick(0.1, Vector3.ZERO)
	assert_false(talk.is_over())
	talk.stop()
	assert_true(talk.is_over())


func test_moods_of_the_script() -> void:
	assert_eq(SpeechVoice.mood_of("S6_MOVE_S"), SpeechVoice.Mood.PANIC)
	assert_eq(SpeechVoice.mood_of("S5_THING_S_KIR"), SpeechVoice.Mood.PANIC)
	assert_eq(SpeechVoice.mood_of("S4_HOME"), SpeechVoice.Mood.WHISPER)
	assert_eq(SpeechVoice.mood_of("S6_GOT_IT"), SpeechVoice.Mood.PLAIN)
	assert_eq(SpeechVoice.mood_of("S6_GONE_G"), SpeechVoice.Mood.PLAIN, "not S6_GO")
