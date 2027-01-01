extends Node
## QA playtest bot (not shipped). Boots the real Main scene in a real window and plays chapter 1 with real input
## (keys pressed through Input.parse_input_event), logging phases, stuck spots, frame spikes and screenshots.
##   godot --path . res://tools/qa/qa_bot.tscn -- out=<folder> run=<scenario> [speed=3] [host|join]
## Two copies: add host or join, and port=<number> so that tests running side by side do not join each other.
## size=1920x1080 sets the window. Scenarios: see `_run()`.
## It plays with the settings of the owner (quality LOW, no camera shake, no head bob); quality=0 to 3 looks at another (GraphicsLevels).
## fps=0 lets the frames run free (for `perf_` runs only: it heats a laptop).

const MAIN: PackedScene = preload("res://core/main.tscn")
const KEYS: Dictionary[StringName, Key] = {
	&"move_forward": KEY_W, &"move_back": KEY_S, &"move_left": KEY_A, &"move_right": KEY_D, &"sprint": KEY_SHIFT,
	&"jump": KEY_SPACE, &"interact": KEY_E, &"flashlight": KEY_F, &"notebook": KEY_TAB, &"headlights": KEY_L, &"pause": KEY_ESCAPE,
	&"crouch": KEY_CTRL, &"bike_bell": KEY_R,
}
const SPIKE_MS: float = 25.0
## What a player feels as a jerk.
const JERK_MS: float = 40.0
const FPS_CAP: int = 90
const EXTRA_NODES: int = 37
## The two copies may start minutes apart (a busy computer) and share the folder `out`: the second waits for the first.
const HOST_FIRST: Array[String] = ["net_cuts"]

var out: String = "user://qa"
var scenario: String = "story"
var speed: float = 1.0
var role: String = ""
var until: String = ""
## Two copies only: the port of this pair (0 = the game's own --host and --join arguments did the connecting).
var port: int = 0
var main: Node
var _t0: int = 0
var _last_usec: int = 0
## Since when the loading picture is up (0: it is not).
var _loading_since: int = 0
## How long the last picture took to be drawn (the renderer with its shaders, pipelines and uploads, not the game's own work).
var _drawing_ms: float = 0.0
var _draw_began: int = 0
var _mon: Dictionary = {}
var _phase_seen: String = ""
var _down: Dictionary[StringName, bool] = {}
var frames: Array[PackedFloat32Array] = []
var _frame_tags: PackedStringArray = []
var _tag: String = "boot"
var _buckets: Dictionary = {}
var _spikes: Array[String] = []
var _second: float = 0.0
var _csv: FileAccess
var _shot: int = 0
var _skip_frames: int = 0
var _saved: String = ""
var save_from: String = ""
## `torch`: the steppe after the tree and the farm are walked with the flashlight on, as a player would.
var torch: bool = false
var quality: int = Settings.Quality.LOW
var fps_cap: int = FPS_CAP


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("run="):
			scenario = arg.trim_prefix("run=")
		elif arg.begins_with("speed="):
			speed = float(arg.trim_prefix("speed="))
		elif arg.begins_with("lang="):
			Settings.language = arg.trim_prefix("lang=")
			Settings.apply_language()
		elif arg.begins_with("until="):
			until = arg.trim_prefix("until=")
		elif arg.begins_with("save="):
			save_from = arg.trim_prefix("save=")
		elif arg.begins_with("size="):
			var sides: PackedStringArray = arg.trim_prefix("size=").split("x")
			get_window().size = Vector2i(int(sides[0]), int(sides[1]))
		elif arg.begins_with("port="):
			port = arg.trim_prefix("port=").to_int()
		elif arg.begins_with("quality="):
			quality = arg.trim_prefix("quality=").to_int()
		elif arg.begins_with("fps="):
			fps_cap = arg.trim_prefix("fps=").to_int()
		elif arg == "torch":
			torch = true
		elif arg in ["host", "join"]:
			role = arg
	DirAccess.make_dir_recursive_absolute(out)
	_csv = FileAccess.open(out + "/timeline%s.csv" % role, FileAccess.WRITE)
	_csv.store_line("t,tag,fps,process_ms,physics_ms,draws,prims,objects_drawn,nodes,objects,orphans,resources,vram_mb,tex_mb,static_mb,pipes,x,y,z")
	_t0 = Time.get_ticks_msec()
	RenderingServer.frame_pre_draw.connect(func() -> void: _draw_began = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _drawing_ms = (Time.get_ticks_usec() - _draw_began) / 1000.0)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	get_window().position = Vector2i(40 if role != "join" else 700, 60)
	_play_like_the_owner()
	Engine.max_fps = fps_cap
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	process_priority = 1000
	_set_speed(speed)
	if role == "join":
		# Two real players never build the same number of nodes before they meet, so made-up names (@Node@12) differ.
		for index: int in EXTRA_NODES:
			var extra: Node = Node.new()
			add_child(extra)
			extra.queue_free()
	main = MAIN.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await frames_(30)
	# (A latecomer connects when the host is far enough.)
	if port > 0 and role != "" and not (role == "join" and scenario.begins_with("net_late")):
		if role == "join" and scenario in HOST_FIRST:
			await wait_for(func() -> bool: return FileAccess.file_exists(out + "/host_up"), 500.0, "the host")
		_connect()
		if role == "host":
			FileAccess.open(out + "/host_up", FileAccess.WRITE).store_string("1")
	log_("boot done; scenario %s, window %s, picture %s, screen %s" % [scenario, get_window().size, get_viewport().get_visible_rect().size, DisplayServer.screen_get_size()])
	await _run()
	_finish()


## Not saved: only this run.
func _play_like_the_owner() -> void:
	Settings.quality = quality
	Settings.camera_shake = 0.0
	Settings.head_bob = false
	Settings.psx_vignette = false
	Settings.psx_effect = PsxMaterial.Effect.OFF
	Settings.brightness_seen = true
	Settings.apply()


## What the menu's host and join do, on our own port.
func _connect() -> void:
	main.call(&"_return_to_solo", "DEV_SOLO")
	var error: Error = Net.host(port) if role == "host" else Net.join("127.0.0.1", port)
	if error != OK:
		log_("NO CONNECTION on port %d: %s" % [port, error_string(error)])
	main.call(&"_enter_lobby")


func _set_speed(value: float) -> void:
	Engine.time_scale = value
	Engine.physics_ticks_per_second = int(60.0 * value)
	Engine.max_physics_steps_per_frame = int(8.0 * value)


func _run() -> void:
	var script: GDScript = load("res://tools/qa/scenarios.gd") as GDScript
	var scenarios: RefCounted = script.new() as RefCounted
	scenarios.set(&"bot", self)
	if not scenarios.has_method(scenario):
		log_("no scenario " + scenario)
		return
	await scenarios.call(scenario)


func _finish() -> void:
	release_all()
	log_("---- frame buckets (ms) ----")
	for tag: String in _buckets:
		var list: Array = (_buckets[tag] as Array).duplicate()
		list.sort()
		var total: float = 0.0
		for v: float in list:
			total += v
		var n: int = list.size()
		if n < 5:
			continue
		var worst: int = maxi(n / 100, 1)
		var low: float = 0.0
		for i: int in worst:
			low += float(list[n - 1 - i])
		log_("%-26s n=%6d avg=%6.2f median=%6.2f p99=%6.2f low1%%avg=%6.2f max=%7.1f  over25=%d over40=%d" % [
			tag, n, total / n, list[n / 2], list[int(n * 0.99)], low / worst, list[n - 1],
			list.filter(func(v: float) -> bool: return v > SPIKE_MS).size(), list.filter(func(v: float) -> bool: return v > JERK_MS).size()])
	log_("---- spikes ----")
	for s: String in _spikes:
		log_(s)
	_csv.close()
	get_tree().quit()


func log_(text: String) -> void:
	print("[QA %s %7.2f] %s" % [role, (Time.get_ticks_msec() - _t0) / 1000.0, text])


# ---- measuring -----------------------------------------------------------------------------------------

func _monitors() -> Dictionary:
	return {
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"res": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"pipe": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
		"canvas": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
		"mesh": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		"surface": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
		"draw": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		"special": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION),
	}


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var ms: float = (now - _last_usec) / 1000.0
	_skip_frames -= 1
	if _skip_frames <= 0 and _last_usec != 0:
		if not _buckets.has(_tag):
			_buckets[_tag] = []
		(_buckets[_tag] as Array).append(ms)
	_last_usec = now
	var m: Dictionary = _monitors()
	if not _mon.is_empty() and ms > SPIKE_MS and _skip_frames <= 0:
		_spikes.append("t=%.2f [%s] %.1f ms  drawing=%.1f process=%.1f physics=%.1f nodes%+d resources%+d pipelines%+d (canvas %d, mesh %d, surface %d, draw %d, specialised %d)" % [
			(Time.get_ticks_msec() - _t0) / 1000.0, _tag, ms, _drawing_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, int(m["nodes"] - _mon["nodes"]),
			int(m["res"] - _mon["res"]), int(m["pipe"] - _mon["pipe"]), int(m["canvas"] - _mon["canvas"]), int(m["mesh"] - _mon["mesh"]),
			int(m["surface"] - _mon["surface"]), int(m["draw"] - _mon["draw"]), int(m["special"] - _mon["special"])])
	_mon = m
	_time_the_loading(now)
	_watch_phase()
	_keep_saves()
	_second += delta / maxf(Engine.time_scale, 0.01)
	if _second >= 0.5:
		_second = 0.0
		var me: Player = player()
		var at: Vector3 = me.global_position if me != null else Vector3.ZERO
		_csv.store_line("%.2f,%s,%.0f,%.2f,%.2f,%d,%d,%d,%d,%d,%d,%d,%.1f,%.1f,%.1f,%d,%.1f,%.1f,%.1f" % [
			(Time.get_ticks_msec() - _t0) / 1000.0, _tag, Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), m["nodes"], Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), m["res"], Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			m["pipe"], at.x, at.y, at.z])


## Keeps a copy of the save of every checkpoint (for the `continue_from` scenario).
func _keep_saves() -> void:
	var service: CheckpointService = CheckpointService.current
	if service == null or scenario.begins_with("continue"):
		return
	var id: String = str(service.last.get("checkpoint_id", ""))
	if id != _saved:
		_saved = id
		if id != "":
			DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveData.resolve(SaveData.PATH)), out + "/save_%s.json" % id)
			log_("checkpoint %s" % id)


## How long the loading picture is up, each time.
func _time_the_loading(now: int) -> void:
	var picture: CanvasItem = main.get_node_or_null(^"UI/Loading") as CanvasItem if main != null else null
	var is_up: bool = picture != null and picture.is_visible_in_tree()
	if is_up and _loading_since == 0:
		_loading_since = now
	elif not is_up and _loading_since != 0:
		log_("LOADING picture was up for %.0f ms" % ((now - _loading_since) / 1000.0))
		_loading_since = 0


func _watch_phase() -> void:
	var s: Node = story()
	var name_: String = "none"
	if s is RiversideStory:
		name_ = "R:" + str(RiversideStory.Phase.keys()[(s as RiversideStory).phase])
	elif s is SteppeStory:
		name_ = "S:" + str(SteppeStory.Phase.find_key((s as SteppeStory).phase))
	elif level() != null:
		name_ = "L:" + level().scene_file_path.get_file()
	if name_ != _phase_seen:
		_phase_seen = name_
		_tag = name_
		var bikes: int = get_tree().get_nodes_in_group(&"vehicles").filter(func(node: Node) -> bool: return (node as Vehicle).kind == Vehicle.Kind.BIKE).size()
		log_("PHASE %s  at %s, team bikes %d" % [name_, _where(), bikes])
		_auto_shot.call_deferred(name_)


func _where() -> String:
	var me: Player = player()
	return str(me.global_position.snapped(Vector3.ONE * 0.1)) if me != null else "-"


func _auto_shot(name_: String) -> void:
	await get_tree().create_timer(0.7).timeout
	shot("phase_" + name_.replace(":", "_"))


func tag(value: String) -> void:
	_tag = value


func shot(name_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_shot += 1
	var image: Image = get_viewport().get_texture().get_image()
	image.save_jpg("%s/%s%03d_%s.jpg" % [out, role, _shot, name_.validate_filename()], 0.9)
	# Reading a frame back stalls it: not the game's spike.
	_skip_frames = 3


# ---- the world -----------------------------------------------------------------------------------------

func level() -> Node:
	return main.get_node_or_null(^"Screen/SubViewport/Level") if main != null and main.is_inside_tree() else null


func story() -> Node:
	var l: Node = level()
	return l.get_node_or_null(^"Story") if l != null else null


func player() -> Player:
	if not is_inside_tree():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null


func frames_(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits (game seconds) until `test` is true; logs a soft lock if it never is.
func wait_for(test: Callable, seconds: float, what: String) -> bool:
	var left: float = seconds
	while left > 0.0:
		if test.call():
			return true
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	log_("TIMEOUT after %.0f s waiting for: %s (phase %s at %s)" % [seconds, what, _phase_seen, _where()])
	shot("timeout_" + what)
	return false


# ---- input ---------------------------------------------------------------------------------------------

func key(action: StringName, down: bool) -> void:
	# The engine lets go of every key when the window loses the focus: then it is pressed again.
	if _down.get(action, false) == down and (not down or Input.is_action_pressed(action)):
		return
	_down[action] = down
	raw_key(KEYS[action], down)


func raw_key(code: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func tap(action: StringName) -> void:
	key(action, true)
	for i: int in 4:
		await get_tree().physics_frame
	key(action, false)
	for i: int in 3:
		await get_tree().physics_frame


func tap_key(code: Key) -> void:
	raw_key(code, true)
	for i: int in 4:
		await get_tree().physics_frame
	raw_key(code, false)
	for i: int in 3:
		await get_tree().physics_frame


func release_all() -> void:
	for action: StringName in KEYS:
		key(action, false)


func click(text_key: String) -> bool:
	for node: Node in main.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.is_visible_in_tree() and not button.disabled and (button.text == text_key or button.text == tr(text_key)):
			button.pressed.emit()
			log_("pressed button '%s'" % button.text)
			return true
	log_("NO BUTTON " + text_key)
	return false


## Turns the view onto a point (as the mouse would, at once).
func look_at_point(point: Vector3) -> void:
	var me: Player = player()
	if me == null:
		return
	var camera: Camera3D = me.get_node(^"%Camera") as Camera3D
	var to: Vector3 = point - camera.global_position
	if me.vehicle != null:
		me.set(&"_ride_look", clampf(wrapf(atan2(-to.x, -to.z) - me.vehicle.rotation.y, -PI, PI), -2.0, 2.0))
	else:
		me.rotation.y = atan2(-to.x, -to.z)
	me.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


## Walks or rides along world points with the keys. Returns false when it got stuck.
func go(points: Array, reach: float = 1.2, sprint: bool = false, stop: Callable = Callable(), give_up: float = 12.0) -> bool:
	for index: int in points.size():
		var goal: Vector3 = points[index] as Vector3
		var best: float = INF
		var since: float = 0.0
		while true:
			await get_tree().physics_frame
			if stop.is_valid() and stop.call():
				release_all()
				return true
			var me: Player = player()
			if me == null or me.is_dead:
				release_all()
				return false
			var flat: Vector3 = (goal - me.global_position) * Vector3(1.0, 0.0, 1.0)
			var distance: float = flat.length()
			if distance < reach:
				break
			if distance < best - 0.15:
				best = distance
				since = 0.0
			else:
				since += 1.0 / 60.0
			if since > 2.0 and since < 2.02 and me.vehicle == null:
				log_("no nearer to %s for 2 s at %s, against %s" % [goal.snapped(Vector3.ONE * 0.1), _where(), _touching(me)])
			if since > 3.0 and since < 3.02:
				await tap(&"jump")
			if since > give_up:
				log_("STUCK at %s heading to %s (%.1f m left), phase %s, against %s, feet held %s, at %s" % [
					_where(), goal.snapped(Vector3.ONE * 0.1), distance, _phase_seen, _touching(me), me.feet_locked, me.velocity.snapped(Vector3.ONE * 0.01)])
				shot("stuck")
				release_all()
				return false
			_steer(me, flat, sprint, since)
	release_all()
	return true


func _steer(me: Player, flat: Vector3, sprint: bool, since: float) -> void:
	if me.vehicle != null:
		# Held back until the others come (`Vehicle.hold_back`), nothing is in the way: it pedals on, as people do.
		var is_held: bool = float(me.vehicle.get(&"_held_left")) > 0.0 and _touching(me.vehicle).is_empty()
		if since > 1.0 and not is_held:
			_dodge(since - 1.0)
			return
		var yaw: float = me.vehicle.rotation.y
		var off: float = wrapf(atan2(-flat.x, -flat.z) - yaw, -PI, PI)
		key(&"move_left", off > 0.06)
		key(&"move_right", off < -0.06)
		# A bike turns only while it rolls: keep pedalling through all but a turn back.
		key(&"move_forward", absf(off) < 1.8 or absf(me.vehicle.speed) < 2.0)
		me.set(&"_ride_look", 0.0)
		me.set_pitch(-0.05)
		return
	key(&"move_left", false)
	key(&"move_right", since > 5.0 and since < 6.5)
	key(&"move_forward", true)
	key(&"sprint", sprint)
	me.rotation.y = atan2(-flat.x, -flat.z)
	me.set_pitch(-0.05)


## Something is in the way of the bike: back off, swing to one side, go on; the other side the next time.
func _dodge(clock: float) -> void:
	if clock < 0.03:
		log_("bike blocked at %s by %s, %.1f m/s, going round" % [_where(), _touching(player().vehicle), player().vehicle.speed])
	var side: StringName = &"move_left" if int(clock / 3.0) % 2 == 0 else &"move_right"
	var other: StringName = &"move_right" if side == &"move_left" else &"move_left"
	var at: float = fmod(clock, 3.0)
	key(&"move_forward", at >= 1.0)
	key(&"move_back", at < 1.0)
	key(side, at >= 1.0 and at < 1.7)
	key(other, at >= 2.1 and at < 2.6)


## What the bike (or the player on foot) runs against, by name.
func _touching(bike: CharacterBody3D) -> Array[String]:
	var names: Array[String] = []
	for index: int in bike.get_slide_collision_count():
		var body: Node = bike.get_slide_collision(index).get_collider() as Node
		if body != null and bike.get_slide_collision(index).get_normal().y < 0.7:
			names.append("%s/%s" % [body.get_parent().name, body.name])
	return names


func teleport(to: Vector3) -> void:
	var me: Player = player()
	me.global_position = to
	me.velocity = Vector3.ZERO
	me.reset_physics_interpolation()


func marker(name_: String) -> Vector3:
	return SteppeKit.marker(level().get(&"steppe") as Node3D, name_)


func nearest_bike() -> Vehicle:
	var me: Player = player()
	var best: Vehicle = null
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike.is_wrecked or not bike.occupants.count(0) == bike.occupants.size():
			continue
		if best == null or bike.global_position.distance_to(me.global_position) < best.global_position.distance_to(me.global_position):
			best = bike
	return best


## Walks to the nearest bike and takes it with E.
func mount() -> bool:
	var bike: Vehicle = nearest_bike()
	if bike == null:
		log_("no free bike")
		return false
	await go([bike.global_position], 1.5)
	for attempt: int in 6:
		if player().vehicle != null:
			return true
		if not bike.occupants.all(func(peer: int) -> bool: return peer == 0):
			# A friend was quicker: another one.
			return await mount()
		for height: float in [0.6, 0.8, 0.4, 0.95, 0.5]:
			look_at_point(bike.global_position + Vector3.UP * height)
			for i: int in 4:
				await get_tree().physics_frame
			await tap(&"interact")
			if player().vehicle != null:
				log_("mounted %s at %s" % [bike.name, _where()])
				return true
		await go([bike.global_position], 0.9, false, Callable(), 1.0)
	log_("COULD NOT MOUNT %s at %s, prompt '%s'" % [bike.name, _where(), _prompt()])
	shot("no_mount")
	return false


func _prompt() -> String:
	var focus: Interactable = (player().get_node(^"%Interactor") as Interactor).focus
	return focus.prompt_key if focus != null else "-"
