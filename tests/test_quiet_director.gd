extends GutTest
## The lulls (docs/AUDIO_PASS.md, section 9): when the host may make one, what ends it, and that a guest has the same one.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _main: Node
var _level: Node3D
var _quiet: QuietDirector
var _player: Player


func before_each() -> void:
	AudioMix.ensure_buses()
	AudioMix.set_hush(0.0)
	_main = _session(self, "Main")
	_level = _main.get_node(^"Screen/SubViewport/Level") as Node3D
	_quiet = _main.get_node(^"QuietDirector") as QuietDirector
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_level.add_child(_player)
	await wait_physics_frames(1)


func after_each() -> void:
	AudioMix.set_hush(0.0)
	_main.free()
	await wait_process_frames(1)
	assert_eq(AudioMix.lull(), 0.0, "nothing of it is left behind")


## What Main has of it: the level in its viewport and the director beside it.
static func _session(under: Node, called: String) -> Node:
	var main: Node = Node.new()
	main.name = called
	var screen: Node = Node.new()
	screen.name = "Screen"
	var port: SubViewport = SubViewport.new()
	port.name = "SubViewport"
	port.own_world_3d = true
	port.size = Vector2i(32, 32)
	var level: Node3D = Node3D.new()
	level.name = "Level"
	main.add_child(screen)
	screen.add_child(port)
	port.add_child(level)
	var quiet: QuietDirector = QuietDirector.new()
	quiet.name = "QuietDirector"
	main.add_child(quiet)
	under.add_child(main)
	quiet.set_process(false)
	return main


func _run(seconds: float) -> void:
	for step: int in int(seconds * 10.0):
		_quiet._process(0.1)


func _bed_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioMix.AMBIENCE))


func test_the_beds_sink_slowly_stay_down_and_come_back() -> void:
	_run(1.0)
	var usual: float = _bed_db()
	var score: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioMix.MUSIC))
	_quiet.begin(20.0, &"")
	_run(1.0)
	assert_between(AudioMix.lull(), 0.1, 0.5, "nobody notices how it goes")
	_run(8.0)
	assert_almost_eq(_bed_db(), usual + AudioMix.LULL_DB, 0.1)
	assert_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioMix.MUSIC)), score, "the score is not what sinks")
	_run(22.0)
	assert_almost_eq(_bed_db(), usual, 0.1)
	assert_eq(_quiet.played, [&""] as Array[StringName], "and nothing came")


func test_a_lull_and_the_hush_of_a_scare_do_not_undo_each_other() -> void:
	_run(0.2)
	var usual: float = _bed_db()
	AudioMix.set_lull(1.0)
	AudioMix.set_hush(1.0)
	assert_almost_eq(_bed_db(), usual + AudioMix.HUSH_DB, 0.1)
	AudioMix.set_hush(0.0)
	assert_almost_eq(_bed_db(), usual + AudioMix.LULL_DB, 0.1, "the scare is over, the lull is not")
	AudioMix.set_lull(0.0)
	assert_almost_eq(_bed_db(), usual, 0.1)


## A crumb of it was left for ever, and neither a lull nor a piece of music came again that evening.
func test_a_hush_that_is_over_is_over_to_the_last_crumb() -> void:
	AudioMix.set_hush(1.0)
	AudioMix.set_hush(0.000009)
	AudioMix.set_hush(0.0)
	assert_eq(AudioMix.hush(), 0.0)
	AudioMix.set_lull(0.000009)
	AudioMix.set_lull(0.0)
	assert_eq(AudioMix.lull(), 0.0)


func test_a_slider_moved_in_a_lull_keeps_it_and_zero_is_silent() -> void:
	AudioMix.set_lull(1.0)
	AudioMix.set_volume(AudioMix.AMBIENCE, 0.5)
	assert_almost_eq(_bed_db(), AudioMix.volume_db_for(AudioMix.AMBIENCE, 0.5) + AudioMix.LULL_DB, 0.1)
	AudioMix.set_volume(AudioMix.AMBIENCE, 0.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioMix.AMBIENCE)))
	AudioMix.set_lull(0.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioMix.AMBIENCE)), "and stays so")
	Settings.apply()


func test_lulls_come_by_themselves_at_no_regular_time_and_mostly_with_nothing() -> void:
	var began: Array[float] = []
	var was_on: bool = false
	for step: int in 72000:
		_quiet._process(0.1)
		if _quiet.is_on() and not was_on:
			began.append(step * 0.1)
		was_on = _quiet.is_on()
	assert_between(began.size(), 30, 80, "in two hours")
	var gaps: Array[float] = []
	for index: int in range(1, began.size()):
		gaps.append(began[index] - began[index - 1])
	assert_gt(float(gaps.max()) - float(gaps.min()), 60.0, "nobody can count it out")
	var empty: int = _quiet.played.count(&"")
	assert_gt(empty, _quiet.played.size() / 2, "mostly nothing follows")
	assert_lt(empty, _quiet.played.size(), "but not always")
	for index: int in range(1, _quiet.played.size()):
		assert_false(_quiet.played[index] != &"" and _quiet.played[index - 1] != &"", "never two running")


func test_the_one_sound_comes_inside_the_lull_from_behind_and_leaves_a_rest() -> void:
	_run(0.5)
	_quiet.begin(20.0, &"knock")
	var at: float = 0.0
	while _quiet.played.is_empty() and at < 20.0:
		_quiet._process(0.1)
		at += 0.1
	assert_eq(_quiet.played, [&"knock"] as Array[StringName])
	assert_gt(at, 5.0)
	assert_lte(at, 20.0 - QuietDirector.REST + 0.2)
	var speaker: AudioStreamPlayer3D = _level.get_node(^"Quiet") as AudioStreamPlayer3D
	assert_not_null(speaker.stream)
	var ahead: Vector3 = -_player.view_transform().basis.z
	assert_lt(ahead.dot((speaker.global_position - _player.global_position).normalized()), 0.35, "not from where they look")
	_run(25.0)
	assert_eq(_quiet.played.count(&"knock"), 1, "once")


func test_every_sound_has_its_files_and_every_place_its_sounds() -> void:
	for sound: StringName in QuietDirector.SOUNDS:
		for take: int in range(1, int(QuietDirector.SOUNDS[sound]["takes"]) + 1):
			assert_true(ResourceLoader.exists(QuietDirector.FOLDER % ("%s_%d" % [sound, take])), "%s %d" % [sound, take])
	for place: QuietDirector.Place in QuietDirector.OF_PLACE:
		for roll: float in [0.0, 0.3, 0.6, 0.99, 1.0]:
			assert_ne(_quiet.pick(place, false, roll), QuietDirector.WET, "no river here")
			assert_has(QuietDirector.SOUNDS, _quiet.pick(place, true, roll))


## A scare, a scene without music, a hunt's music, a line: each keeps lulls away and ends one that is on.
func test_it_makes_way_for_everything_else() -> void:
	var cow: N1Zorka = N1Zorka.new()
	var scene: Node = Node.new()
	var story: Node = autofree(Node.new())
	var scares: ScareDirector = ScareDirector.create(_level, story)
	_level.add_child(cow)
	_level.add_child(scene)
	await wait_physics_frames(1)
	var others: Dictionary[String, Array] = {
		"the hush of a scare": [func() -> void: AudioMix.set_hush(0.5), func() -> void: AudioMix.set_hush(0.0)],
		"a scare that plays": [func() -> void: scares._story_has_it = true, func() -> void: scares._story_has_it = false],
		"a scare that waits": [func() -> void: scares._chosen = ScareCard.new(), func() -> void: scares._chosen = null],
		"a silent scene": [func() -> void: scene.add_to_group(MusicDirector.SILENCE), func() -> void: scene.remove_from_group(MusicDirector.SILENCE)],
		"a still night": [func() -> void: scene.add_to_group(RiversideAmbience.STILL), func() -> void: scene.remove_from_group(RiversideAmbience.STILL)],
		"a chase": [func() -> void: cow.state = Zorka.State.CHASE, func() -> void: cow.state = Zorka.State.PATROL],
		"a line": [func() -> void: _quiet._is_said_for = 3.0, func() -> void: _quiet._is_said_for = 0.0],
		"the menu": [func() -> void: scene.add_to_group(MenuStage.GROUP), func() -> void: scene.remove_from_group(MenuStage.GROUP)],
	}
	for other: String in others:
		assert_true(_quiet.may_be_quiet(_level), "before " + other)
		_quiet.begin(30.0, &"")
		_run(1.0)
		assert_true(_quiet.is_on(), other)
		(others[other][0] as Callable).call()
		assert_false(_quiet.may_be_quiet(_level), other)
		_run(0.7)
		assert_false(_quiet.is_on(), other + " ends it")
		(others[other][1] as Callable).call()
		assert_gt(_quiet._next_in, QuietDirector.AFTER_ANYTHING - 1.5, "and for a while none comes")


func test_a_paused_game_holds_the_lull_where_it_is() -> void:
	_quiet.set_process(true)
	_quiet.begin(20.0, &"")
	await wait_seconds(0.5)
	get_tree().paused = true
	var left: float = _quiet._left
	var down: float = AudioMix.lull()
	# GUT's own waiting would stand still with the game.
	await get_tree().create_timer(0.4, true).timeout
	get_tree().paused = false
	assert_eq(_quiet._left, left)
	assert_eq(AudioMix.lull(), down)
	_quiet.set_process(false)


func test_without_a_level_nothing_is_lowered() -> void:
	_quiet.begin(20.0, &"")
	_run(3.0)
	assert_gt(AudioMix.lull(), 0.0)
	_level.name = "Gone"
	_run(0.1)
	assert_eq(AudioMix.lull(), 0.0)
	assert_false(_quiet.is_on())
	_level.name = "Level"


func test_under_a_roof_it_is_a_house() -> void:
	assert_false(RiversideAmbience.is_under_a_roof(_player))
	var roof: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(10.0, 0.2, 10.0)
	shape.shape = box
	roof.add_child(shape)
	roof.position.y = 3.5
	_level.add_child(roof)
	await wait_physics_frames(3)
	assert_true(RiversideAmbience.is_under_a_roof(_player))


# ---- two machines ---------------------------------------------------------------------------------------

func test_the_guest_has_the_same_lull_and_hears_the_same_sound() -> void:
	var host: Node = _session(self, "Host")
	var guest: Node = _session(self, "Guest")
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	var host_api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(host_api, host.get_path())
	host_api.multiplayer_peer = server
	# It was made before it had a network of its own.
	var on_host: QuietDirector = host.get_node(^"QuietDirector") as QuietDirector
	var on_guest: QuietDirector = guest.get_node(^"QuietDirector") as QuietDirector
	host_api.peer_connected.connect(on_host._on_peer)
	on_host.begin(30.0, &"")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var guest_api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(guest_api, guest.get_path())
	guest_api.multiplayer_peer = joiner
	await wait_until(func() -> bool: return on_guest.is_on(), 5.0)
	assert_true(on_guest.is_on(), "who comes in the middle of it has the rest of it")
	assert_almost_eq(on_guest._left, on_host._left, 0.5)
	on_guest.begin(40.0, &"knock")
	await wait_seconds(0.2)
	assert_lt(on_host._left, 31.0, "a guest decides nothing")
	on_host._apply_sound.rpc(&"chain", 2, Vector3(3.0, 1.0, 9.0), 1.0)
	on_host._apply_end.rpc()
	await wait_seconds(0.3)
	assert_eq(on_guest.played, [&"chain"] as Array[StringName])
	assert_eq((guest.get_node(^"Screen/SubViewport/Level/Quiet") as Node3D).global_position, Vector3(3.0, 1.0, 9.0))
	assert_false(on_guest.is_on())
	var paths: Array[NodePath] = [host.get_path(), guest.get_path()]
	guest.free()
	host.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	guest_api.multiplayer_peer.close()
	host_api.multiplayer_peer.close()
