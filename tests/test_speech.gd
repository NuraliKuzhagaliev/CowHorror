extends GutTest
## Lines typed letter by letter with blips (SpeechVoice, SpeechTyper) and how the HUD shows them.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
const ARMAN: String = "N1_SPK_ARMAN"


func after_each() -> void:
	SpeechVoice.moods.erase("TEST_LINE")


func test_every_speaker_of_chapter_one_sounds_different() -> void:
	var pitches: Array = SpeechVoice.PROFILES.values().map(func(row: Array) -> float: return row[0])
	for pitch: float in pitches:
		assert_eq(pitches.count(pitch), 1)
	for speaker: String in PlayerRegistry.CHARACTERS + [ARMAN, "SPK_CASHIER"]:
		assert_true(SpeechVoice.PROFILES.has(speaker), speaker)
		assert_ne(tr(speaker), speaker, "a name for " + speaker)


func test_a_blip_starts_and_ends_in_silence_and_does_not_clip() -> void:
	for speaker: String in SpeechVoice.PROFILES:
		var data: PackedByteArray = SpeechVoice.blip(speaker).data
		var peak: int = 0
		for index: int in range(0, data.size(), 2):
			peak = maxi(peak, absi(data.decode_s16(index)))
		assert_lt(absi(data.decode_s16(0)), 400, speaker)
		assert_lt(absi(data.decode_s16(data.size() - 2)), 400, speaker)
		assert_between(peak, 4000, 31000, speaker)


func test_letters_come_one_after_another_then_the_line_stays_and_goes() -> void:
	var typer: SpeechTyper = SpeechTyper.new()
	var text: String = "Not far at all!"
	typer.say(ARMAN, "TEST_LINE", Color.WHITE)
	var blips: int = 0
	typer.advance(0.1, text)
	assert_between(typer.shown, 1, 5)
	for step: int in 17:
		blips += 1 if typer.advance(0.02, text) else 0
	assert_false(typer.is_typing(text))
	assert_between(blips, 3, 8, "about one for two letters")
	typer.advance(SpeechVoice.hold_seconds(text.length()) - 0.1, text)
	assert_false(typer.line.is_empty())
	typer.advance(0.2, text)
	assert_true(typer.line.is_empty())


func test_a_second_line_waits_for_the_first() -> void:
	var typer: SpeechTyper = SpeechTyper.new()
	typer.say(ARMAN, "ONE", Color.WHITE)
	typer.say(ARMAN, "TWO", Color.WHITE)
	typer.advance(0.1, "A line of words")
	assert_eq(typer.line["text"], "ONE")
	typer.advance(5.0, "A line of words")
	typer.advance(SpeechTyper.HOLD_WHEN_AWAITED + 0.01, "A line of words")
	assert_eq(typer.line["text"], "TWO", "the hold is short when somebody waits")
	assert_eq(typer.shown, 0)


func test_too_many_waiting_lines_drop_the_oldest() -> void:
	var typer: SpeechTyper = SpeechTyper.new()
	for index: int in SpeechTyper.MOST_WAITING + 3:
		typer.say(ARMAN, "LINE_%d" % index, Color.WHITE)
	assert_eq(typer.line["text"], "LINE_0", "the one on the screen is read to its end")
	assert_eq(typer.waiting.size(), SpeechTyper.MOST_WAITING)
	assert_eq(typer.waiting[-1]["text"], "LINE_%d" % (SpeechTyper.MOST_WAITING + 2))


func test_a_cut_stops_in_the_middle_of_a_word() -> void:
	var typer: SpeechTyper = SpeechTyper.new()
	typer.say(ARMAN, "ONE", Color.WHITE)
	typer.say(ARMAN, "TWO", Color.WHITE)
	typer.advance(0.1, "it's like ten minutes to the")
	typer.cut()
	assert_true(typer.line.is_empty())
	assert_false(typer.advance(1.0, ""), "and nothing comes after it")


func test_a_whisper_is_slow_and_dim_panic_is_fast_and_a_fading_voice_goes_away() -> void:
	assert_lt(SpeechVoice.letters_per_second(ARMAN, SpeechVoice.Mood.WHISPER), SpeechVoice.letters_per_second(ARMAN, SpeechVoice.Mood.PLAIN))
	assert_gt(SpeechVoice.letters_per_second(ARMAN, SpeechVoice.Mood.PANIC), SpeechVoice.letters_per_second(ARMAN, SpeechVoice.Mood.PLAIN))
	SpeechVoice.moods["TEST_LINE"] = SpeechVoice.Mood.FADE_OUT
	var typer: SpeechTyper = SpeechTyper.new()
	typer.say(ARMAN, "TEST_LINE", Color.WHITE)
	assert_eq(typer.opacity("Wait for me"), 1.0)
	typer.advance(10.0, "Wait for me")
	assert_lt(typer.opacity("Wait for me"), 0.2)


func test_the_hud_types_the_line_after_the_name() -> void:
	var hud: Hud = add_child_autofree(HUD.instantiate()) as Hud
	var label: RichTextLabel = hud.get_node(^"%Subtitle") as RichTextLabel
	hud.show_subtitle(ARMAN, "FR_FAR_1", Color.WHITE)
	(label as SpeechLabel).advance(0.2)
	assert_true(label.visible)
	assert_between(label.visible_characters, tr(ARMAN).length() + 3, label.get_total_character_count() - 1)
	(label as SpeechLabel).advance(20.0)
	assert_gte(label.visible_characters, label.get_total_character_count(), "the whole line can be read")
	hud.cut_speech()
	assert_false(label.visible)
