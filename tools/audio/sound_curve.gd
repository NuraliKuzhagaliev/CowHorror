extends Node
## Five minutes of one place of the game, standing or walking, for tools/audio/sound_curve.py (which runs this scene with the
## movie writer, so that minutes of sound take one): besides the sound itself it writes down who sounded, how loud at the ear and how often.
## Not shipped. Arguments after "--": out=FILE.csv part=NAME move=stand|walk|pieces seconds=300
## `move=pieces` (without the movie writer): every piece of music and every lull begins once, and the longest picture round it is printed.

const MAIN: PackedScene = preload("res://core/main.tscn")
const LOOK_EVERY: float = 0.25
## Fainter than this at the ear counts as nothing (dB over the file).
const FAINT: float = -50.0
const ROAM: float = 26.0

var part: String = "farm_yard"
var move: String = "stand"
var out: String = "user://sound_curve.csv"
var seconds: float = 300.0

var _main: Node
var _clock: float = 0.0
var _look_in: float = 0.0
var _looks: int = 0
var _is_on: bool = false
var _home: Vector3 = Vector3.ZERO
var _way: PackedVector3Array = []
var _stuck: float = 0.0
var _was: Vector3 = Vector3.INF
## "file|bus" -> [looks heard, starts, loudest, sum of levels, nearest metres].
var _heard: Dictionary[String, Array] = {}
var _sounding: Dictionary[int, bool] = {}
var _events: PackedStringArray = []
## What kept the lulls away -> how many looks; "" is a free one, "lull" one that was on.
var _words: Dictionary[String, int] = {}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.contains("="):
			var value: String = argument.get_slice("=", 1)
			match argument.get_slice("=", 0):
				"out": out = value
				"part": part = value
				"move": move = value
				"seconds": seconds = value.to_float()
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	Settings.quality = Settings.Quality.LOW
	Settings.brightness_seen = true
	Settings.apply()
	for bus: StringName in AudioMix.LAYOUT:
		AudioMix.set_volume(bus, 1.0)
	_main = MAIN.instantiate()
	_main.name = "Main"
	get_tree().root.add_child.call_deferred(_main)
	await _wait(1.0)
	await _go_there()
	_home = _player().global_position
	print("sound_curve: %s %s begins at %s" % [part, move, _home])
	# The film begins with the boot: the script cuts here.
	if move == "pieces":
		await _time_the_pieces()
		get_tree().quit()
		return
	_events.append("frame,%d" % Engine.get_process_frames())
	_is_on = true


func _time_the_pieces() -> void:
	var music: MusicDirector = MusicDirector.current
	var quiet: QuietDirector = _main.get_node(^"QuietDirector") as QuietDirector
	await _wait(6.0)
	for piece: StringName in MusicDirector.PIECES:
		var before: float = await _longest_picture(1.5)
		music._start(piece)
		print("piece %s: %.1f ms before, %.1f ms as it begins" % [piece, before, await _longest_picture(1.5)])
		music._players[piece].stop()
	for sound: StringName in QuietDirector.SOUNDS:
		quiet._apply_sound(sound, 1, _home, 1.0)
		print("sound %s: %.1f ms" % [sound, await _longest_picture(0.7)])


func _longest_picture(during: float) -> float:
	var longest: int = 0
	var last: int = Time.get_ticks_usec()
	var until: int = last + int(during * 1000000.0)
	while last < until:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		longest = maxi(longest, now - last)
		last = now
	return longest / 1000.0


func _go_there() -> void:
	if part == "menu":
		await _wait(2.0)
		return
	for menu: Node in _main.get_node(^"UI").get_children():
		if menu is MainMenu:
			(menu as MainMenu).dismiss()
	match part.get_slice("_", 0):
		"river", "night", "station":
			_main.call(&"_start_chapter", 1)
			await _wait_for(func() -> bool: return _story() is RiversideStory and _player() != null)
			await _wait(6.0)
			var ride: RiversideStory = _story() as RiversideStory
			ride.intro.end()
			if part != "river":
				_level().call(&"begin_at_night")
				await _wait(6.0)
			# A phase in which they go about freely; the rides need a way the story has laid.
			if part in ["night", "station"]:
				ride._enter(RiversideStory.Phase.SHOPPING)
			if part == "station":
				_put(RiversideKit.to_world(RiversideStory.IN_THE_YARD) + Vector3.UP * 0.3)
		"steppe", "tree", "road":
			_main.call(&"_go_to_level", SteppeStory.LEVEL_INDEX)
			await _wait_for(func() -> bool: return _story() is SteppeStory and _player() != null)
			await _wait(5.0)
			var steppe: SteppeStory = _story() as SteppeStory
			var map: Node3D = _level().get(&"steppe") as Node3D
			if part == "tree":
				# Not at the bikes: there she comes and the minutes are spent dying. The tape is over, and they stay where it was played.
				_put(SteppeKit.marker(map, "marker_tree_evidence") + Vector3.UP * 0.3)
				steppe._enter(SteppeStory.Phase.PHONE)
			elif part == "road":
				_put(SteppeKit.marker(map, "marker_bikes_parked") + Vector3.UP * 0.3)
				steppe._enter(SteppeStory.Phase.WALK)
		_:
			_main.call(&"_start_chapter", 2)
			await _wait_for(func() -> bool: return _story() is FarmsteadStory and _player() != null)
			await _wait(6.0)
			var farm: FarmsteadStory = _story() as FarmsteadStory
			_level().get(&"hunters").get(&"farmer").set(&"is_out_of_play", func(_peer: int) -> bool: return true)
			match part:
				"farm_empty":
					_put(Vector3(62.0, 0.4, -14.0))
					farm._enter(FarmsteadStory.Phase.LOOK)
				"farm_yard":
					_put(Vector3(84.0, 0.4, -52.0))
					farm._begin_search(FarmHunters.REST_AT)
				"farm_house":
					_put(Vector3(64.1, 0.7, -46.3))
					farm._begin_search(FarmHunters.REST_AT)
				"farm_below":
					var cellar: Vector3 = SteppeKit.marker(_level().get(&"farm") as Node3D, "cage_drop_02")
					_put(cellar + Vector3(0.0, 0.3, 3.0))
					farm._enter(FarmsteadStory.Phase.BASEMENT)
	await _wait(3.0)


func _process(delta: float) -> void:
	if not _is_on:
		return
	_clock += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		# Nobody stands in the dark for so long and lives.
		if StressDirector.current != null:
			StressDirector.current.calm_everybody()
		_listen()
	if move == "walk" and _player() != null:
		_walk(delta)
	if _clock >= seconds:
		_is_on = false
		_write()
		get_tree().quit()


func _listen() -> void:
	_looks += 1
	var quiet: QuietDirector = _main.get_node(^"QuietDirector") as QuietDirector
	if _level() != null:
		var word: String = "lull" if quiet.is_on() else quiet.who_has_the_word(_level())
		_words[word] = _words.get(word, 0) + 1
	var camera: Camera3D = (_main.get_node(^"Screen/SubViewport") as SubViewport).get_camera_3d()
	var ear: Vector3 = camera.global_position if camera != null else Vector3.ZERO
	var now: Dictionary[int, bool] = {}
	for node: Node in get_tree().root.find_children("*", "", true, false):
		var stream: AudioStream = null
		var level: float = 0.0
		var away: float = 0.0
		var bus: StringName = &""
		if node is AudioStreamPlayer:
			var flat: AudioStreamPlayer = node as AudioStreamPlayer
			if not flat.playing or flat.stream_paused:
				continue
			stream = flat.stream
			level = flat.volume_db
			bus = flat.bus
		elif node is AudioStreamPlayer3D:
			var there: AudioStreamPlayer3D = node as AudioStreamPlayer3D
			if not there.playing or there.stream_paused:
				continue
			stream = there.stream
			bus = there.bus
			away = there.global_position.distance_to(ear)
			level = CowVoice.speaker_gain(there.volume_db, there.unit_size, there.max_distance if there.max_distance > 0.0 else 4000.0, away, there.max_db)
		else:
			continue
		level += _bus_db(bus)
		if stream == null or level < FAINT:
			continue
		var called: String = "%s|%s" % [stream.resource_path.get_file() if stream.resource_path != "" else String(node.get_path()).get_file(), bus]
		if not _heard.has(called):
			_heard[called] = [0, 0, -99.0, 0.0, 9999.0]
		var row: Array = _heard[called]
		now[node.get_instance_id()] = true
		if not _sounding.has(node.get_instance_id()):
			row[1] = int(row[1]) + 1
			_events.append("start,%.2f,%s,%.1f,%.1f" % [_clock, called, level, away])
		row[0] = int(row[0]) + 1
		row[2] = maxf(float(row[2]), level)
		row[3] = float(row[3]) + level
		row[4] = minf(float(row[4]), away)
	_sounding = now


func _bus_db(bus: StringName) -> float:
	var sum: float = 0.0
	var index: int = AudioServer.get_bus_index(bus)
	while index > 0:
		if AudioServer.is_bus_mute(index):
			return -99.0
		sum += AudioServer.get_bus_volume_db(index)
		index = AudioServer.get_bus_index(AudioServer.get_bus_send(index))
	return sum


## To and fro near the place, or through the farm by the ways its farmer walks.
func _walk(delta: float) -> void:
	var me: Player = _player()
	if _way.is_empty():
		_way = _next_way(me.global_position)
	if _way.is_empty():
		return
	var flat: Vector3 = (_way[0] - me.global_position) * Vector3(1.0, 0.0, 1.0)
	_stuck = _stuck + delta if _was.is_finite() and me.global_position.distance_to(_was) < 0.4 * delta else 0.0
	_was = me.global_position
	if flat.length() < 0.8 or _stuck > 2.5:
		_way.remove_at(0)
		if _stuck > 2.5:
			_way.clear()
		_stuck = 0.0
		return
	Input.action_press(&"move_forward")
	me.rotation.y = lerp_angle(me.rotation.y, atan2(-flat.x, -flat.z), 0.2)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _next_way(from: Vector3) -> PackedVector3Array:
	var to: Vector3 = _home + Vector3(randf_range(-ROAM, ROAM), 0.0, randf_range(-ROAM, ROAM))
	if _story() is FarmsteadStory and part != "farm_below":
		return NavigationServer3D.map_get_path((_story() as FarmsteadStory).nav_map(), from, to, true)
	if part in ["river", "night", "steppe", "road", "tree"]:
		to = _home + (Vector3.RIGHT if _way.size() % 2 == 0 and randf() < 0.5 else Vector3.LEFT) * ROAM
	else:
		to = _home + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
	return PackedVector3Array([to])


func _write() -> void:
	print("sound_curve: lulls %s, who had the word %s, music %s" % [(_main.get_node(^"QuietDirector") as QuietDirector).played, _words, MusicDirector.current.played])
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_line("name,bus,share_heard,starts,loudest_db,mean_db,nearest_m")
	for called: String in _heard:
		var row: Array = _heard[called]
		file.store_line("%s,%s,%.3f,%d,%.1f,%.1f,%.1f" % [called.get_slice("|", 0), called.get_slice("|", 1), float(row[0]) / _looks, row[1], row[2], float(row[3]) / int(row[0]), row[4]])
	file.close()
	var log: FileAccess = FileAccess.open(out.get_basename() + "_events.csv", FileAccess.WRITE)
	log.store_string("\n".join(_events))


func _put(to: Vector3) -> void:
	var me: Player = _player()
	me.global_position = to
	me.velocity = Vector3.ZERO
	me.reset_physics_interpolation()


func _level() -> Node:
	return _main.get_node_or_null(^"Screen/SubViewport/Level")


func _story() -> Node:
	return _level().get(&"story") as Node if _level() != null else null


func _player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _wait_for(test: Callable) -> void:
	for turn: int in 1200:
		if test.call():
			return
		await get_tree().process_frame
	push_error("sound_curve: it never came")
