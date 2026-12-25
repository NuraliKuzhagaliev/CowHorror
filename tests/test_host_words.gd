extends GutTest
## What another peer sends and this one shows, loads or plays: names and pages are text and never tags, only sounds of the
## game are loaded, and no voice packet is worked on for longer than it can be heard.


func test_a_name_and_a_page_are_never_tags() -> void:
	assert_eq(NotebookPanel._plain("[img]//share/x.tres[/img]"), "[lb]img]//share/x.tres[lb]/img]")
	var label: RichTextLabel = add_child_autofree(RichTextLabel.new())
	label.bbcode_enabled = true
	label.text = NotebookPanel._plain("[x] Fuel [Tab]")
	assert_eq(label.get_parsed_text(), "[x] Fuel [Tab]", "read as it was written")


func test_only_sounds_of_the_game_are_loaded() -> void:
	assert_true(StoryNarrator.is_sound_file(BridgeIntro.BEEP))
	for path: String in ["res://core/main.tscn", "res://assets/audio/../../core/main.tscn", "//share/x.wav", "res://assets/audio/none.wav"]:
		assert_false(StoryNarrator.is_sound_file(path), path)


func test_a_packet_is_cut_to_what_can_be_heard() -> void:
	var voice: VoiceChat = autofree(VoiceChat.new())
	var long: PackedByteArray = PackedByteArray()
	long.resize(24000 * 2 * 2)
	assert_eq(voice._within_measure(long, 24000).size(), int(24000 * VoiceChat.MAX_PACKET_SOUND) * 2)
	for index: int in 20:
		voice._within_measure(long, 24000)
	assert_eq(voice._window_bytes, int(24000 * VoiceChat.MAX_SOUND_PER_SECOND) * 2)
	assert_eq(voice._within_measure(long, 24000).size(), 0, "enough for this second")
