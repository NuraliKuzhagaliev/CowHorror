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


## Steam speaks last: were we to give up first, nobody would learn why.
func test_we_wait_longer_than_steam_tries() -> void:
	assert_gt((load("res://core/main.gd") as GDScript).get_script_constant_map()["STEAM_CONNECT_SECONDS"] as float, SteamService.CONNECT_MSEC / 1000.0)


## Voice and the tape's pictures have channels of their own; Steam's layer has to know that many.
func test_steam_has_enough_channels() -> void:
	assert_gt(int(ProjectSettings.get_setting("steam/multiplayer_peer/max_channels")), 5)


func test_a_connection_steam_ended_leaves_its_reason() -> void:
	var service: SteamService = autofree(SteamService.new())
	service.call(&"_on_connection_changed", 1, {"connection_state": 4, "end_reason": 5003, "end_debug": "x"}, 1)
	service.call(&"_on_connection_changed", 1, {"connection_state": 0, "end_reason": 0}, 4)
	assert_eq(service.end_reason, 5003)
