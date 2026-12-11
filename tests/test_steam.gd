extends GutTest
## The parts of Steam support that do not need Steam running.


func test_the_invite_argument_gives_the_lobby() -> void:
	var arguments: PackedStringArray = ["--x", "+connect_lobby", "109775240000000001"]
	assert_eq(SteamService.lobby_from_arguments(arguments), 109775240000000001)


func test_other_arguments_give_no_lobby() -> void:
	assert_eq(SteamService.lobby_from_arguments(PackedStringArray()), 0)
	assert_eq(SteamService.lobby_from_arguments(["+connect_lobby"]), 0)
	assert_eq(SteamService.lobby_from_arguments(["+connect_lobby", "soon"]), 0)
	assert_eq(SteamService.lobby_from_arguments(["+connect_lobby", "-5"]), 0)


func test_voice_samples_become_frames() -> void:
	var sound: PackedByteArray = PackedByteArray()
	sound.resize(4)
	sound.encode_s16(0, 16384)
	sound.encode_s16(2, -32768)
	var frames: PackedVector2Array = VoiceChat.pcm_to_frames(sound)
	assert_eq(frames.size(), 2)
	assert_almost_eq(frames[0].x, 0.5, 0.001)
	assert_almost_eq(frames[1].y, -1.0, 0.001)


func test_without_steam_nothing_is_recorded_or_decoded() -> void:
	var service: SteamService = add_child_autofree(SteamService.new())
	assert_false(service.is_available)
	assert_true(service.read_voice().is_empty())
	assert_true(service.decode_voice(PackedByteArray([1, 2, 3])).is_empty())


func test_loudness_of_sound() -> void:
	var sound: PackedByteArray = PackedByteArray()
	sound.resize(4)
	sound.encode_s16(0, 16384)
	sound.encode_s16(2, -16384)
	assert_almost_eq(VoiceChat.loudness(sound), 0.5, 0.001)
	assert_eq(VoiceChat.loudness(PackedByteArray()), 0.0)


func test_louder_voices_carry_further() -> void:
	assert_eq(VoiceChat.noise_radius(0.0), 0.0)
	assert_almost_eq(VoiceChat.noise_radius(VoiceChat.TALK_LOUDNESS), VoiceChat.TALK_RADIUS, 0.001)
	assert_almost_eq(VoiceChat.noise_radius(1.0), VoiceChat.SHOUT_RADIUS, 0.001)

