extends GutTest
## The voice under the bridge: only who sits there is heard, nobody can flood the others, and a mute is a mute.

var _voice: LobbyVoice


func before_each() -> void:
	Net.registry = PlayerRegistry.new()
	Net.registry.entries[1] = {"character": 0, "ready": false}
	Net.registry.entries[7] = {"character": 1, "ready": false}
	_voice = add_child_autofree(LobbyVoice.new()) as LobbyVoice
	_voice.unpack = func(data: PackedByteArray) -> PackedByteArray: return data
	_voice.open()


func after_each() -> void:
	_voice.close()
	Net.registry = PlayerRegistry.new()


func _sound(samples: int = 200) -> PackedByteArray:
	var made: PackedByteArray = PackedByteArray()
	made.resize(samples * 2)
	made.fill(40)
	return made


func test_a_friend_is_heard() -> void:
	_voice.hear(7, _sound())
	assert_true(_voice.is_speaking(7))
	assert_eq(_voice.get_child_count(), 1, "one loudspeaker for one friend")
	_voice.hear(7, _sound())
	assert_eq(_voice.get_child_count(), 1)
	_voice.forget(7)
	assert_false(_voice.is_speaking(7))


func test_a_stranger_and_a_closed_lobby_are_silent() -> void:
	_voice.hear(99, _sound())
	assert_false(_voice.is_speaking(99))
	_voice.close()
	_voice.hear(7, _sound())
	assert_false(_voice.is_speaking(7))


func test_too_big_or_empty_is_not_a_voice() -> void:
	var big: PackedByteArray = PackedByteArray()
	big.resize(VoiceChat.MAX_PACKET + 2)
	_voice.hear(7, big)
	_voice.hear(7, PackedByteArray())
	assert_false(_voice.is_speaking(7))


func test_the_muted_are_not_heard_until_they_are_let_speak_again() -> void:
	_voice.hear(7, _sound())
	_voice.toggle_mute(7)
	_voice.hear(7, _sound())
	assert_false(_voice.is_speaking(7))
	_voice.toggle_mute(7)
	_voice.hear(7, _sound())
	assert_true(_voice.is_speaking(7))


func test_a_flood_is_cut() -> void:
	var measure: LobbyVoice.Measure = LobbyVoice.Measure.new()
	var taken: int = 0
	for packet: int in 200:
		taken += 1 if measure.takes_one(5000) else 0
	assert_eq(taken, VoiceChat.MAX_PACKETS_PER_SECOND)
	assert_true(measure.takes_one(6001), "the next second is a new one")
	var kept: int = 0
	for packet: int in 20:
		kept += measure.cut(_sound(24000), 24000).size()
	assert_lte(kept, int(24000 * VoiceChat.MAX_SOUND_PER_SECOND) * 2)


func test_alone_the_microphone_stays_off() -> void:
	var before: Settings.VoiceMode = Settings.voice_mode
	Settings.voice_mode = Settings.VoiceMode.OPEN_MIC
	assert_false(bool(_voice.call(&"_wants_to_record")))
	Settings.voice_mode = before
