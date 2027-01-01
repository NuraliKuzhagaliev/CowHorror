extends Node
## The bench for scares: starts one in its real place, in the real game (Main with its last screen effect, 1280x720), with one's
## own eyes or a friend's, and takes twelve frames round the hit. Not shipped.
##   godot --path . --resolution 1280x720 --fixed-fps 60 --write-movie OUT/film.avi res://tools/scare_lab/scare_lab.tscn -- s1 out=OUT
## Words after the id: `friend` (the victim is somebody else and one looks on), `soft` (the soft setting), `still` (the victim does
## not turn round), `wall` (looks into the shop all the time), `quality=0..3`, `pace` (no pictures: the longest frame in real
## time; run it without --fixed-fps and --write-movie), `sounds` (names whatever begins to sound). The film has the sound of the whole mix: tools/scare_lab/loudness.py
## draws its curve and cuts the frames.

const MAIN: PackedScene = preload("res://core/main.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## Seconds from the hit at which a frame is taken.
const FRAMES: Array[float] = [-3.0, -2.0, -1.2, -0.6, -0.15, 0.02, 0.1, 0.25, 0.5, 0.75, 1.2, 2.2]

var out: String = "user://scares"
var words: PackedStringArray = []
var main: Node
var level: Node3D
var own: Player
var other: Player
## Seconds since the lab began to film, and when the hit came.
var clock: float = 0.0
var hit_at: float = INF

var _longest: float = 0.0
var _longest_at: float = 0.0
var _last_usec: int = 0
var _spikes: PackedStringArray = []
var _sounding: Dictionary[int, bool] = {}


func _ready() -> void:
	process_priority = 900
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
		else:
			words.append(word)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	Settings.brightness_seen = true
	Settings.quality = int(_value("quality", str(Settings.Quality.MEDIUM)))
	Settings.show_fps = false
	Settings.scares = Settings.Scares.SOFT if has("soft") else Settings.Scares.FULL
	Settings.apply()
	main = MAIN.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await frames(20)
	for menu: Node in main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	var place: ScareLabPlace = ScareLabPlace.of(words[0] if not words.is_empty() else "", self)
	if place == null:
		print("LAB no scare called '%s'; there are %s" % [words, ScareLabPlace.names()])
	else:
		await place.run()
	print("LAB longest frame %.1f ms at %.2f s from the hit" % [_longest, _longest_at - (hit_at if is_finite(hit_at) else 0.0)])
	for spike: String in _spikes:
		print("LAB spike ", spike)
	get_tree().quit()


func has(word: String) -> bool:
	return words.has(word)


func _value(word: String, otherwise: String) -> String:
	for one: String in words:
		if one.begins_with(word + "="):
			return one.get_slice("=", 1)
	return otherwise


func _process(delta: float) -> void:
	clock += delta
	var now: int = Time.get_ticks_usec()
	if _last_usec > 0 and is_instance_valid(level):
		var took: float = (now - _last_usec) / 1000.0
		if took > _longest:
			_longest = took
			_longest_at = clock
		if took > 30.0 and has("pace"):
			_spikes.append("%.1f ms at %.2f" % [took, clock - (hit_at if is_finite(hit_at) else 0.0)])
	_last_usec = now
	if has("sounds") and is_instance_valid(level):
		_name_the_new_sounds()


## What begins to sound, and when: the curve shows that something is loud, this says what it is.
func _name_the_new_sounds() -> void:
	var now: Dictionary[int, bool] = {}
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for node: Node in get_tree().root.find_children("*", kind, true, false):
			if node.get(&"playing") == true:
				now[node.get_instance_id()] = true
				if not _sounding.has(node.get_instance_id()):
					var stream: AudioStream = node.get(&"stream") as AudioStream
					print("LAB sound %.2f %s %.1f dB %s %s" % [
						clock, stream.resource_path.get_file() if stream != null else "-", node.get(&"volume_db"), node.get(&"bus"), node.get_path(),
					])
	_sounding = now
	var levels: PackedStringArray = []
	for bus: int in AudioServer.bus_count:
		levels.append("%s %.0f" % [AudioServer.get_bus_name(bus), AudioServer.get_bus_peak_volume_left_db(bus, 0)])
	print("LAB buses %.2f %s" % [clock, ", ".join(levels)])


## From here on the frames count.
func forget_the_frames() -> void:
	_longest = 0.0
	_spikes.clear()


func frames(count: int) -> void:
	for one: int in count:
		await get_tree().process_frame


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## The level of this number, and the own player in it.
func open(index: int) -> void:
	main.call(&"_go_to_level", index)
	await frames(10)
	for tick: int in 1200:
		level = main.get_node_or_null(^"Screen/SubViewport/Level") as Node3D
		own = _own()
		if level != null and level.scene_file_path != "" and level.get_node_or_null(^"Story") != null and own != null:
			break
		await get_tree().process_frame
	(main.find_child("Fps", true, false) as CanvasItem).modulate.a = 0.0
	await wait(1.5)
	# From here on the bench says where everybody stands.
	Arrivals.current.forget()


func _own() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null


## Somebody else in the game: a body whose owner sits at another machine.
func friend(at: Vector3, character: int = 2, peer: int = 2) -> Player:
	other = PLAYER.instantiate() as Player
	other.name = str(peer)
	other.character = character
	main.get_node(^"Screen/SubViewport/Players").add_child(other)
	other.global_position = at
	return other


func stand(player: Player, at: Vector3, look_at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	look(player, look_at)


func look(player: Player, at: Vector3) -> void:
	var to: Vector3 = at - (player.global_position + Vector3.UP * 1.62)
	player.rotation.y = atan2(-to.x, -to.z)
	player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


## Turns the own eyes as a hand turns a mouse: so many radians a second.
func turn(player: Player, to: Vector3, rate: float, delta: float) -> void:
	var way: Vector3 = to - (player.global_position + Vector3.UP * 1.62)
	player.rotation.y = rotate_toward(player.rotation.y, atan2(-way.x, -way.z), rate * delta)
	player.set_pitch(move_toward(player.get_pitch(), atan2(way.y, Vector2(way.x, way.z).length()), rate * delta))


## A key of the game, down and up again.
func press(action: StringName) -> void:
	for is_down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_down
		Input.parse_input_event(event)
		await frames(3)


func shot(called: String) -> void:
	if has("pace"):
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, called])


## A look from anywhere in the world (the last screen effect is on it as well).
func look_from(called: String, from: Vector3, to: Vector3, fov: float = 70.0) -> void:
	var eye: Camera3D = Camera3D.new()
	eye.fov = fov
	level.add_child(eye)
	eye.global_position = from
	eye.look_at(to)
	eye.make_current()
	await frames(3)
	await shot(called)
	own.camera().make_current()
	eye.free()
