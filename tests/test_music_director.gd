extends GutTest
## The score is an event: pieces at their moments, once an evening, and the hunt by distance. For the rest there is none.

class Story extends Node:
	var phase: int = 0


const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _main: Node
var _level: Node3D
var _music: MusicDirector


func before_each() -> void:
	AudioMix.ensure_buses()
	AudioMix.set_hush(0.0)
	MusicDirector.evening.clear()
	_main = Node.new()
	_main.name = "Main"
	var screen: Node = Node.new()
	screen.name = "Screen"
	var port: SubViewport = SubViewport.new()
	port.name = "SubViewport"
	port.own_world_3d = true
	port.size = Vector2i(32, 32)
	_level = Node3D.new()
	_level.name = "Level"
	_main.add_child(screen)
	screen.add_child(port)
	port.add_child(_level)
	_music = MusicDirector.new()
	_music.name = "MusicDirector"
	_main.add_child(_music)
	add_child(_main)
	_music.set_process(false)
	await wait_until(_is_read, 10.0)


func after_each() -> void:
	AudioMix.set_hush(0.0)
	MusicDirector.evening.clear()
	_main.free()


## Everything is read beside the game, a step at a time.
func _is_read() -> bool:
	_music._read_ahead()
	return _music._hunt_is_ready


func _run(seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		_music._process(0.05)


func _is_heard(piece: StringName) -> bool:
	return _music._players[piece].playing and _music._players[piece].volume_db > -50.0


func test_only_a_hunt_has_music_and_more_of_it_the_nearer_she_is() -> void:
	assert_eq(MusicDirector.tension_for(3.0, false), 0.0, "she stands in the same room, and nothing says so")
	assert_eq(MusicDirector.tension_for(100.0, true), 0.0)
	assert_gt(MusicDirector.tension_for(10.0, true), MusicDirector.tension_for(30.0, true))
	assert_eq(MusicDirector.tension_for(3.0, true), 1.0)
	var far: Dictionary[StringName, float] = MusicDirector.layer_levels(MusicDirector.tension_for(40.0, true))
	assert_gt(far[&"hunt_far"], 0.9)
	assert_eq(far[&"hunt_near"], 0.0)
	var close: Dictionary[StringName, float] = MusicDirector.layer_levels(1.0)
	for layer: StringName in MusicDirector.HUNT:
		assert_eq(close[layer], 1.0, layer)


func test_every_piece_is_there_and_only_the_menus_goes_round() -> void:
	for piece: StringName in MusicDirector.PIECES:
		var stream: AudioStreamOggVorbis = _music._players[piece].stream as AudioStreamOggVorbis
		assert_not_null(stream, piece)
		assert_eq(stream.loop, piece == &"menu", piece)
	assert_gte((_music._players[&"menu"].stream as AudioStream).get_length(), 90.0, "the owner asked for this much before it repeats")
	var together: AudioStreamSynchronized = _music._hunt.stream as AudioStreamSynchronized
	assert_eq(together.stream_count, 3)
	var long: float = together.get_sync_stream(0).get_length()
	for index: int in 3:
		assert_almost_eq(together.get_sync_stream(index).get_length(), long, 0.001, "in step for ever")
		assert_true((together.get_sync_stream(index) as AudioStreamOggVorbis).loop)


func test_every_hunt_to_choose_from_has_its_three_layers_in_step() -> void:
	assert_true(MusicDirector.HUNT_LEVELS.has(MusicDirector.HUNT_IS))
	for which: StringName in MusicDirector.HUNT_LEVELS:
		var long: float = 0.0
		for layer: String in ["far", "near", "close"]:
			var stream: AudioStream = load(MusicDirector.FOLDER % ("hunt_%s_%s" % [which, layer])) as AudioStream
			assert_not_null(stream, "%s %s" % [which, layer])
			long = stream.get_length() if long == 0.0 else long
			assert_almost_eq(stream.get_length(), long, 0.001, "%s %s" % [which, layer])
		assert_between(long, 25.0, 35.0, which)


func test_most_of_the_evening_has_none() -> void:
	_run(60.0)
	for child: Node in _music.get_children():
		assert_false((child as AudioStreamPlayer).playing, child.name)
	assert_eq(_music.played.size(), 0)


func test_a_piece_comes_once_an_evening_and_goes_when_its_moment_is_over() -> void:
	MusicDirector.tell(&"ride")
	_run(1.0)
	assert_true(_is_heard(&"ride"))
	_music.begin(&"")
	_run(5.0)
	assert_false(_music._players[&"ride"].playing)
	MusicDirector.tell(&"ride")
	_run(1.0)
	assert_eq(_music.played, [&"ride"] as Array[StringName], "not after a checkpoint either")


## The engine says a frame later that a piece is over: until then it looked as if it had never begun, and began again for ever.
func test_a_piece_that_has_come_to_its_end_does_not_begin_again() -> void:
	_music.set_process(true)
	MusicDirector.tell(&"caught")
	await wait_until(func() -> bool: return _music._players[&"caught"].playing, 2.0)
	_music._players[&"caught"].seek((_music._players[&"caught"].stream as AudioStream).get_length() - 0.3)
	await wait_seconds(1.5)
	assert_eq(_music.played, [&"caught"] as Array[StringName])
	assert_eq(_music.playing(), &"")
	assert_false(_music._players[&"caught"].playing)
	_music.set_process(false)


func test_the_phases_of_the_stories_that_have_music_exist() -> void:
	for pair: Array in [["res://game/story/road/riverside_story.gd", "RiversideStory"], ["res://game/story/steppe/steppe_story.gd", "SteppeStory"],
			["res://game/story/farmstead/farmstead_story.gd", "FarmsteadStory"]]:
		var phases: Dictionary = (load(pair[0]) as Script).get_script_constant_map()["Phase"]
		for phase: String in MusicDirector.MOMENTS[pair[1]]:
			assert_true(phases.has(phase), "%s.%s" % pair)
			var piece: StringName = MusicDirector.MOMENTS[pair[1]][phase]
			assert_true(piece == &"" or MusicDirector.PIECES.has(piece), piece)
	assert_null(MusicDirector.moment_of(autofree(Story.new()) as Node, 0), "a story that is not named says nothing")


## The silence belongs to the scare: what played goes and does not come back after it.
func test_no_piece_over_the_silence_of_a_scare() -> void:
	MusicDirector.tell(&"tape")
	_run(1.0)
	AudioMix.set_hush(1.0)
	_run(4.0)
	assert_false(_music._players[&"tape"].playing)
	AudioMix.set_hush(0.0)
	_run(4.0)
	assert_eq(_music.played.size(), 1)
	AudioMix.set_hush(1.0)
	MusicDirector.tell(&"farm")
	_run(2.0)
	assert_eq(_music.playing(), &"", "and none begins in it")


func test_a_piece_waits_for_the_end_of_a_quiet_scene_but_not_for_ever() -> void:
	var scene: Node = Node.new()
	scene.add_to_group(MusicDirector.QUIET)
	_main.add_child(scene)
	_run(1.5)
	MusicDirector.tell(&"basement")
	_run(7.0)
	assert_eq(_music.playing(), &"", "he is being looked at")
	scene.remove_from_group(MusicDirector.QUIET)
	_run(1.5)
	assert_true(_is_heard(&"basement"))
	_music.begin(&"")
	_run(5.0)
	scene.add_to_group(MusicDirector.QUIET)
	_run(1.5)
	MusicDirector.tell(&"ending")
	_run(MusicDirector.LATE + 1.0)
	scene.remove_from_group(MusicDirector.QUIET)
	_run(2.0)
	assert_eq(_music.playing(), &"", "its moment is long over")


func test_a_scene_without_music_takes_it_away_at_once() -> void:
	MusicDirector.tell(&"ride")
	_run(1.0)
	var scene: Node = Node.new()
	scene.add_to_group(MusicDirector.SILENCE)
	_main.add_child(scene)
	_run(0.6)
	assert_false(_is_heard(&"ride"))


func test_it_goes_down_under_a_line_and_comes_up_again() -> void:
	MusicDirector.tell(&"ride")
	_run(1.0)
	var usual: float = _music._players[&"ride"].volume_db
	_music._on_line("arman", "X", 2.0)
	_run(1.0)
	assert_almost_eq(_music._players[&"ride"].volume_db, usual + MusicDirector.DUCK_DB, 0.3)
	_run(3.0)
	assert_almost_eq(_music._players[&"ride"].volume_db, usual, 0.3)


func test_a_hunt_brings_its_layers_and_ends_the_piece() -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	_level.add_child(player)
	var cow: N1Zorka = N1Zorka.new()
	_level.add_child(cow)
	await wait_physics_frames(1)
	cow.set_physics_process(false)
	cow.visible = true
	cow.global_position = player.global_position + Vector3(0.0, 0.0, 4.0)
	_run(2.0)
	assert_false(_music._hunt.playing, "she is only there")
	MusicDirector.tell(&"ride")
	_run(1.0)
	cow.state = Zorka.State.CHASE
	_run(3.0)
	assert_true(_music._hunt.playing)
	assert_almost_eq((_music._hunt.stream as AudioStreamSynchronized).get_sync_stream_volume(2), 0.0, 0.1, "right behind")
	_run(3.0)
	assert_false(_music._players[&"ride"].playing)
	cow.state = Zorka.State.PATROL
	_run(2.0)
	assert_true(_music._hunt.playing, "it lets go slowly")
	_run(8.0)
	assert_false(_music._hunt.playing)


func test_behind_the_menu_its_piece_goes_round_and_the_lobby_has_it_quieter() -> void:
	MusicDirector.evening.append(&"ride")
	var stage: MenuStage = MenuStage.create(MenuPlace.Place.ROAD)
	add_child(stage)
	stage.set_process(false)
	_run(8.0)
	assert_eq(_music.playing(), &"menu")
	assert_almost_eq(_music._players[&"menu"].volume_db, MusicDirector.PIECES[&"menu"].x, 0.1)
	assert_eq(MusicDirector.evening.size(), 0, "a new evening")
	stage.haunt.is_dark = true
	_run(0.5)
	assert_almost_eq(_music._players[&"menu"].volume_db, MusicDirector.PIECES[&"menu"].x + MusicDirector.DARK_DB, 0.1, "the light is out")
	stage.haunt.is_dark = false
	_run(3.0)
	stage.place = MenuPlace.Place.LOBBY
	_run(0.1)
	assert_almost_eq(_music._players[&"menu"].volume_db, MusicDirector.PIECES[&"menu"].x + MusicDirector.LOBBY_DB, 0.1)
	stage.free()
	_run(3.0)
	assert_false(_music._players[&"menu"].playing, "the evening begins without it")


func test_a_slider_at_zero_silences_the_score() -> void:
	var before: float = Settings.volume_music
	Settings.volume_music = 0.0
	Settings.apply()
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(Settings.BUS_MUSIC)))
	Settings.volume_music = before
	Settings.apply()
	for child: Node in _music.get_children():
		assert_true((child as AudioStreamPlayer).bus in [Settings.BUS_MUSIC, Settings.BUS_AMBIENCE], child.name)


## Under the sunset by the river the night has not come yet.
func test_an_echoing_level_has_its_hall() -> void:
	assert_false(_music.in_hall())
	_run(1.0)
	assert_false(_music._hall_player.playing)


# ---- two machines ---------------------------------------------------------------------------------------

func test_the_host_tells_the_piece_and_the_guest_plays_it() -> void:
	var sides: Array[Node] = []
	for called: String in ["Host", "Guest"]:
		var side: Node = Node.new()
		side.name = called
		var music: MusicDirector = MusicDirector.new()
		music.name = "MusicDirector"
		side.add_child(music)
		add_child(side)
		sides.append(side)
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var apis: Array[SceneMultiplayer] = [SceneMultiplayer.new(), SceneMultiplayer.new()]
	apis[0].multiplayer_peer = server
	apis[1].multiplayer_peer = joiner
	for index: int in 2:
		get_tree().set_multiplayer(apis[index], sides[index].get_path())
	await wait_until(func() -> bool: return apis[1].multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	var on_host: MusicDirector = sides[0].get_node(^"MusicDirector") as MusicDirector
	var on_guest: MusicDirector = sides[1].get_node(^"MusicDirector") as MusicDirector
	await wait_until(func() -> bool: return on_host._hunt_is_ready and on_guest._hunt_is_ready, 10.0)
	on_host.begin(&"farm")
	await wait_until(func() -> bool: return on_guest.played.has(&"farm"), 3.0)
	assert_eq(on_guest.playing(), &"farm")
	assert_eq(on_host.playing(), &"farm")
	on_host.begin(&"")
	await wait_seconds(0.4)
	assert_eq(on_guest.playing(), &"", "and it goes for both")
	var paths: Array[NodePath] = [sides[0].get_path(), sides[1].get_path()]
	for side: Node in sides:
		side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in apis:
		api.multiplayer_peer.close()
