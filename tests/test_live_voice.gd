extends GutTest
## The voices' sound sources outlive their speakers, or the game freezes now and then when a friend leaves (LiveVoice).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func test_the_same_source_serves_every_speaker_of_a_kind() -> void:
	assert_same(LiveVoice.stream(0.3), LiveVoice.stream(0.3))
	assert_ne(LiveVoice.stream(0.3), LiveVoice.stream(0.6))
	assert_gt(LiveVoice.stream(0.3).mix_rate, 0.0)


func test_a_friends_source_is_there_when_the_friend_has_gone() -> void:
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	friend.set_multiplayer_authority(2)
	add_child(friend)
	await wait_physics_frames(2)
	var speakers: Array[Node] = friend.find_children("*", "AudioStreamPlayer3D", true, false).filter(
		func(one: Node) -> bool: return (one as AudioStreamPlayer3D).stream is AudioStreamGenerator)
	assert_eq(speakers.size(), 1)
	var source: WeakRef = weakref((speakers[0] as AudioStreamPlayer3D).stream)
	speakers.clear()
	friend.free()
	assert_not_null(source.get_ref(), "the sound thread may still ask it for its rate")


func test_nobody_makes_a_source_of_their_own() -> void:
	var makers: Array[String] = []
	_look_for_makers("res://game", makers)
	_look_for_makers("res://autoload", makers)
	assert_eq(makers, ["res://game/audio/live_voice.gd"] as Array[String])


func _look_for_makers(folder: String, makers: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd") and _makes_one(FileAccess.get_file_as_string(folder.path_join(file))):
			makers.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		_look_for_makers(folder.path_join(inner), makers)


func _makes_one(code: String) -> bool:
	for line: String in code.split("\n"):
		if line.contains("AudioStreamGenerator.new()") and not line.strip_edges().begins_with("#"):
			return true
	return false
