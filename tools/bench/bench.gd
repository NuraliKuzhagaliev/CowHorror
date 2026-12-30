extends Node
## What the game costs (not shipped). The real Main scene, fixed places of the maps seen through the player's own eyes, no
## frame cap, no vsync. A line for each place: the frame, the CPU (scripts, drawing), the graphics card, draw calls, memory.
## It is written so that it also runs in an older version of the game: copy this folder there to compare two versions.
##   godot --path . --resolution 1920x1080 res://tools/bench/bench.tscn -- out=FOLDER sets=road,steppe,farm,menu,live [quality=very_low,low,medium,high]
##   only=TEXT,TEXT  places whose name has one of these in it;  shots=1  a picture of each;  seconds=2  how long each is measured
##   cost=1  each part of the picture and of the scripts switched off in turn;  show=1  no measuring, only pictures
##   sets=farm,power  the last places again with frame limits: what the processor and the card do meanwhile (sampled by power.sh)
##   strip=lods,shadow  the maps without what the import adds to their forms: every place as it is, then without
##   picture=pixels,smooth  each place in both ways the world is brought to the window;  look=default  dither and all, not "Clean"
##   nodes=1  how many nodes of each script are asked every frame;  casters=1  what the lamps with shadows have to draw.
## Nothing is saved: the settings are changed in memory only.

const MAIN: PackedScene = preload("res://core/main.tscn")
const LEVELS: Dictionary[String, int] = {"road": 12, "steppe": 13, "farm": 14}
const SETTLE_FRAMES: int = 45
const LOAD_SECONDS: float = 60.0

## Of the road by the river: eye, look, torch, night; from "station" on in the artist's own metres (RiversideKit.to_world).
const PARK: Dictionary[String, Array] = {
	"park_start": [Vector3(-23.0, 1.9, 423.0), Vector3(-30.0, 3.1, 380.0), false],
	"park_middle": [Vector3(-36.5, 2.5, 254.0), Vector3(-25.0, 2.6, 160.0), false],
}
const STATION: Dictionary[String, Array] = {
	"station_yard": [Vector3(1560.0, 10.9, -80.0), Vector3(1576.0, 10.4, -90.0), false],
	"station_torch": [Vector3(1571.0, 10.9, -86.0), Vector3(1578.0, 9.8, -98.0), true],
	"shop_inside": [Vector3(1576.7, 10.8, -98.5), Vector3(1575.0, 10.6, -106.0), false],
	"bridge": [Vector3(1506.0, 12.2, -41.0), Vector3(1506.0, 12.0, -10.0), true],
}
const STEPPE: Dictionary[String, Array] = {
	"steppe_road": [Vector3(-300.0, 7.9, 0.4), Vector3(-258.0, 7.9, 1.9), false],
	"steppe_torch": [Vector3(166.0, 8.5, -3.0), Vector3(179.0, 9.0, 14.0), true],
	"corn_edge": [Vector3(293.0, 3.0, 38.0), Vector3(298.0, 3.4, 80.0), true],
	"corn": [Vector3(302.0, 3.1, 115.0), Vector3(306.0, 3.6, 151.0), true],
}
const FARM: Dictionary[String, Array] = {
	"farm_yard": [Vector3(84.0, 1.65, -44.0), Vector3(66.0, 3.0, -46.0), false],
	"farm_yard_torch": [Vector3(76.0, 1.65, -20.0), Vector3(62.0, 1.2, -38.0), true],
	"farm_over_all": [Vector3(76.0, 1.7, 4.0), Vector3(76.0, 1.5, -60.0), false],
	"house_kitchen": [Vector3(60.0, 2.2, -42.6), Vector3(63.6, 1.5, -46.4), true],
	"house_upstairs": [Vector3(66.6, 5.1, -33.6), Vector3(63.2, 4.6, -42.0), true],
	"cowshed": [Vector3(38.0, 1.6, -9.0), Vector3(38.0, 1.4, -34.0), true],
	"basement": [Vector3(85.0, -1.4, -88.0), Vector3(82.0, -2.0, -96.0), true],
}

var _out: String = "user://bench"
var _only: PackedStringArray = []
var _qualities: PackedInt32Array = [Settings.Quality.LOW]
var _pictures: PackedStringArray = ["pixels"]
var _picture: String = "pixels"
var _is_clean: bool = true
var _strip: PackedStringArray = []
var _seconds: float = 2.0
var _has_shots: bool = false
var _is_show: bool = false
var _counts_cost: bool = false
var _counts_nodes: bool = false
var _counts_casters: bool = false
var _main: Node
var _world: SubViewport
var _level: Node3D
var _player: Player
var _eyes: Camera3D
var _quality: int = 0
## Scripts of one frame: from the first node that is asked to the last (microseconds).
var _began: int = 0
var _scripts: int = 0
var _tick_began: int = 0
var _ticks: int = 0


## The last node of the frame.
class Last:
	extends Node
	var bench: Node

	func _process(_delta: float) -> void:
		bench.call(&"end_frame")

	func _physics_process(_delta: float) -> void:
		bench.call(&"end_tick")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000000
	process_physics_priority = -1000000
	var sets: PackedStringArray = ["road", "steppe", "farm"]
	for arg: String in OS.get_cmdline_user_args():
		var value: String = arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"out":
				_out = value
			"sets":
				sets = value.split(",")
			"only":
				_only = value.split(",")
			"seconds":
				_seconds = value.to_float()
			"shots":
				_has_shots = value == "1"
			"show":
				_is_show = value == "1"
				_has_shots = _is_show or _has_shots
			"cost":
				_counts_cost = value == "1"
			"casters":
				_counts_casters = value == "1"
			"nodes":
				_counts_nodes = value == "1"
			"quality":
				_qualities.clear()
				for one: String in value.split(","):
					_qualities.append(int(Settings.Quality[one.to_upper()]))
			"strip":
				_strip = value.split(",")
			"picture":
				_pictures = value.split(",")
			"look":
				_is_clean = value != "default"
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	_let_it_run()
	_picture = _pictures[0]
	_set_quality(_qualities[0])
	var last: Last = Last.new()
	last.bench = self
	last.process_mode = Node.PROCESS_MODE_ALWAYS
	last.process_priority = 1000000
	last.process_physics_priority = 1000000
	add_child(last)
	await _measure_all(sets)
	get_tree().quit()


func _process(_delta: float) -> void:
	_began = Time.get_ticks_usec()


func _physics_process(_delta: float) -> void:
	_tick_began = Time.get_ticks_usec()


func end_frame() -> void:
	_scripts = Time.get_ticks_usec() - _began


func end_tick() -> void:
	_ticks += Time.get_ticks_usec() - _tick_began


## The settings of the game put the limits back: asked for again before every measurement.
func _let_it_run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


## As the owner plays: the "Clean" preset, no dither. In memory only.
func _set_quality(quality: int) -> void:
	_quality = quality
	Settings.quality = quality
	Settings.camera_shake = 0.0
	Settings.head_bob = false
	Settings.psx_vignette = not _is_clean
	Settings.psx_dither = not _is_clean
	Settings.psx_effect = PsxMaterial.Effect.OFF if _is_clean else PsxMaterial.Effect.DEFAULT
	# Not in older versions: a missing one would stop this function before `apply`.
	for pair: Array in [["brightness", 1.0], ["brightness_seen", true], ["picture", int(_picture == "smooth")]]:
		if pair[0] in Settings:
			Settings.set(pair[0], pair[1])
	Settings.apply()
	_let_it_run()


func _measure_all(sets: PackedStringArray) -> void:
	_main = MAIN.instantiate()
	_main.name = "Main"
	_main.set(&"play_scenes", false)
	get_tree().root.add_child.call_deferred(_main)
	await _frames(30)
	_let_it_run()
	_world = _main.get_node(^"Screen/SubViewport") as SubViewport
	RenderingServer.viewport_set_measure_render_time(_world.get_viewport_rid(), true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("BENCH %s %s window %s world %s" % [RenderingServer.get_video_adapter_name(), Engine.get_version_info()["string"], get_window().size, _world.size])
	for which: String in sets:
		match which:
			"menu":
				await _in_every_quality("menu")
			"live":
				await _live()
			"power":
				await _power()
			_:
				await _load(which)
				await _see_all(which)
				if not _strip.is_empty():
					await _strip_forms()
					await _frames(30)
					await _see_all(which)


func _load(which: String) -> void:
	for child: Node in _main.get_node(^"UI").get_children():
		if child is MainMenu:
			child.queue_free()
	var asked: int = Time.get_ticks_msec()
	_main.call(&"_go_to_level", LEVELS[which])
	await _wait_for_level(LEVELS[which])
	var cover: Control = _main.get_node(^"%Loading") as Control
	while cover.visible:
		await get_tree().process_frame
	print("LOAD %s %d ms" % [which, Time.get_ticks_msec() - asked])
	_level = _world.get_node(^"Level") as Node3D
	await get_tree().create_timer(1.5).timeout
	_find_player()
	_input_off()
	(_level.get(&"story") as Node).set_physics_process(false)
	# It would send the player back to where the chapter begins.
	(_main.get_node(^"Arrivals") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	# The window has no focus, which opens the pause menu.
	var pause: Control = _main.get_node(^"%PauseMenu") as Control
	pause.process_mode = Node.PROCESS_MODE_DISABLED
	pause.visible = false
	if _level.has_method(&"cover"):
		_level.call(&"cover", false, 0.0)
	_level.set_physics_process(false)
	# In a saddle the seat turns the eyes.
	if _player.vehicle != null:
		var ride: Vehicle = _player.vehicle
		ride.release_rider(_player.get_multiplayer_authority())
		_player.leave_vehicle(ride.global_position + Vector3.UP * 0.2)
		await _frames(5)
	_player.set_physics_process(false)
	# The eyes may stand in a table: nobody is to be helped out of it.
	for bounds: Node in _level.find_children("*", "MapBounds", true, false):
		bounds.process_mode = Node.PROCESS_MODE_DISABLED
	print("MEMORY %s nodes %d objects %d static %.0f MB video %.0f MB (textures %.0f, buffers %.0f)" % [which,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
	if _counts_nodes:
		_count_nodes()


func _wait_for_level(index: int) -> void:
	var path: String = (_main.get_script() as GDScript).get_script_constant_map()["LEVELS"][index]
	var until: int = Time.get_ticks_msec() + int(LOAD_SECONDS * 1000.0)
	while Time.get_ticks_msec() < until:
		var level: Node = _world.get_node_or_null(^"Level")
		if level != null and level.scene_file_path == path:
			return
		await get_tree().process_frame
	push_error("the level did not come: " + path)


## Every form of the level made anew without the named things; the same forms are shared as before.
func _strip_forms() -> void:
	var bare: Dictionary[Mesh, Mesh] = {}
	var before: float = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)
	for node: Node in _level.find_children("*", "MeshInstance3D", true, false):
		var form: ArrayMesh = (node as MeshInstance3D).mesh as ArrayMesh
		if form == null or form.get_blend_shape_count() > 0 or (node as MeshInstance3D).skin != null:
			continue
		if not bare.has(form):
			bare[form] = _bare(form)
		var looks: Array[Material] = []
		for surface: int in form.get_surface_count():
			looks.append((node as MeshInstance3D).get_surface_override_material(surface))
		(node as MeshInstance3D).mesh = bare[form]
		for surface: int in looks.size():
			(node as MeshInstance3D).set_surface_override_material(surface, looks[surface])
	bare.clear()
	await _frames(5)
	print("STRIPPED %s: buffers %.1f MB, before %.1f MB" % [",".join(_strip), Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, before / 1048576.0])


func _bare(form: ArrayMesh) -> ArrayMesh:
	var made: ArrayMesh = ArrayMesh.new()
	for surface: int in form.get_surface_count():
		var data: Dictionary = RenderingServer.mesh_get_surface(form.get_rid(), surface)
		var arrays: Array = form.surface_get_arrays(surface)
		var lods: Dictionary = {}
		if not _strip.has("lods"):
			var known: Array = data["lods"] if data.has("lods") else []
			for lod: Dictionary in known:
				var raw: PackedByteArray = lod["index_data"]
				var corners: PackedInt32Array = []
				if int(data["vertex_count"]) <= 65536:
					for at: int in range(0, raw.size(), 2):
						corners.append(raw.decode_u16(at))
				else:
					corners = raw.to_int32_array()
				lods[lod["edge_length"]] = corners
		made.add_surface_from_arrays(form.surface_get_primitive_type(surface), arrays, [], lods, form.surface_get_format(surface) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		made.surface_set_material(surface, form.surface_get_material(surface))
	if not _strip.has("shadow"):
		made.shadow_mesh = form.shadow_mesh
	return made


func _find_player() -> void:
	_player = get_tree().get_nodes_in_group(&"players")[0] as Player
	_eyes = _player.get_node(^"%Camera") as Camera3D


func _input_off() -> void:
	_player.set_process_input(false)
	_player.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _see_all(which: String) -> void:
	match which:
		"road":
			for view: String in PARK:
				await _see(view, PARK[view][0], PARK[view][1], PARK[view][2])
			_level.call(&"set_night", true)
			for view: String in STATION:
				await _see(view, RiversideKit.to_world(STATION[view][0]), RiversideKit.to_world(STATION[view][1]), STATION[view][2])
		"steppe":
			for view: String in STEPPE:
				await _see(view, STEPPE[view][0], STEPPE[view][1], STEPPE[view][2])
			await _see_lamp("bus_stop", "light_d_busstop_flicker", Vector3(1.5, -1.0, -7.0))
			await _see_swarm()
		"farm":
			for view: String in FARM:
				await _see(view, FARM[view][0], FARM[view][1], FARM[view][2])
			await _see_farmer()


func _wants(view: String) -> bool:
	return _only.is_empty() or Array(_only).any(func(part: String) -> bool: return view.contains(part))


func _see_lamp(view: String, lamp: String, from: Vector3) -> void:
	var at: Node3D = _level.find_child(lamp, true, false) as Node3D
	if at != null:
		await _see(view, at.global_position + from, at.global_position + Vector3.DOWN * 0.4, false)


## The locusts, as long as they last (there are none in versions before the end of December).
func _see_swarm() -> void:
	var swarm: Node3D = _level.find_child("LocustSwarm", true, false) as Node3D
	if swarm == null or not _wants("swarm"):
		return
	var eye: Vector3 = swarm.global_transform * Vector3(-13.0, 1.6, 0.5)
	for quality: int in _qualities:
		_set_quality(quality)
		_stand(eye, swarm.global_transform * Vector3(0.0, 1.4, -2.0), false)
		swarm.call(&"_apply_burst", 0.0)
		await get_tree().create_timer(1.5).timeout
		_stand(eye, swarm.global_transform * Vector3(0.0, 1.4, -2.0), false)
		await _report("swarm")
		swarm.call(&"_apply_gone")
		await _frames(5)


## The yard while the farmer goes his rounds: his thinking, his lantern.
func _see_farmer() -> void:
	var hunters: Node = _level.get(&"hunters") as Node
	if hunters == null or not _wants("farmer"):
		return
	hunters.call(&"wake_farmer", Vector3(76.0, 0.1, -38.0))
	await _see("farmer_awake", Vector3(84.0, 1.65, -44.0), Vector3(76.0, 1.5, -38.0), true)
	hunters.call(&"rest_farmer")


## The same place with every way to limit the frames. PACE lines carry the clock, so that the samples can be laid beside them.
func _power() -> void:
	for pace: Array in [["screen", 0, true], ["60", 60, true], ["120", 120, true], ["30", 30, true]]:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if pace[2] else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = pace[1]
		await get_tree().create_timer(3.0).timeout
		var from: int = int(Time.get_unix_time_from_system() * 1000.0)
		var frames: int = Engine.get_process_frames()
		await get_tree().create_timer(11.0).timeout
		var till: int = int(Time.get_unix_time_from_system() * 1000.0)
		print("PACE %s %d %d fps %.0f" % [pace[0], from, till, (Engine.get_process_frames() - frames) * 1000.0 / (till - from)])


## The story itself runs from a checkpoint; the player stands where it puts them.
func _live() -> void:
	for child: Node in _main.get_node(^"UI").get_children():
		if child is MainMenu:
			child.queue_free()
	for id: String in ["cp1_0", "cp1_1", "cp1_2", "cp1_3", "cp1_4_f", "cp2_10", "cp2_5"]:
		if not _wants(id):
			continue
		var save: Dictionary = DevJumps.find(id)
		if save.is_empty() and id == "cp1_4_f":
			save = DevJumps.find(str(SteppeStory.new().get_script().get_script_constant_map().get("FIELD_CHECKPOINT", "")))
		if save.is_empty():
			continue
		_main.call(&"_dev_checkpoint", save)
		await get_tree().create_timer(0.5).timeout
		await _wait_for_level(int(save["level_index"]))
		var cover: Control = _main.get_node(^"%Loading") as Control
		while cover.visible:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		_level = _world.get_node(^"Level") as Node3D
		_find_player()
		_input_off()
		await _in_every_quality("live_" + id)


func _see(view: String, eye: Vector3, look: Vector3, torch: bool) -> void:
	if not _wants(view):
		return
	_stand(eye, look, torch)
	await _frames(5)
	_stand(eye, look, torch)
	await _in_every_quality(view, func() -> void: _stand(eye, look, torch))


## The player stands so that the eyes are at `eye`, the torch lit or put away.
func _stand(eye: Vector3, look: Vector3, torch: bool) -> void:
	var light: Node3D = _player.get_node(^"%Flashlight") as Node3D
	if bool(light.get(&"is_on")) != torch:
		if torch or not light.has_method(&"stow"):
			light.call(&"set_on", torch)
		else:
			light.call(&"stow")
	var way: Vector3 = look - eye
	_player.rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)
	_player.set_pitch(atan2(way.y, Vector2(way.x, way.z).length()))
	_player.global_position += eye - _eyes.global_position
	_player.reset_physics_interpolation()


func _in_every_quality(view: String, stand: Callable = Callable()) -> void:
	for quality: int in _qualities:
		for picture: String in _pictures:
			_picture = picture
			_set_quality(quality)
			if stand.is_valid():
				await _frames(3)
				stand.call()
			await _report(view)
			if _counts_cost:
				await _cost(view)
			if _counts_casters:
				_list_casters(view)


func _report(view: String) -> void:
	await _settle()
	var name_: String = "%s_%s" % [view, _level_name()]
	if not _is_show:
		var numbers: Dictionary = await _measure(_seconds)
		print("VIEW %-22s %-15s frame %6.2f low %6.2f | gpu %5.2f root %5.2f | draw-cpu %5.2f scripts %5.2f tick %5.2f | calls %4d+%4d ktri %5d+%5d objects %4d | video %4.0f nodes %d" % [
			view, _level_name(), numbers["frame"], numbers["low"], numbers["gpu"], numbers["root"], numbers["draw"], numbers["scripts"], numbers["tick"],
			numbers["calls"], numbers["shadow_calls"], numbers["tris"], numbers["shadow_tris"], numbers["objects"],
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if _has_shots:
		# Without words and cards over it.
		for layer: Node in _main.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = false
		await _frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


## The word for the graphics level: the numbers mean other levels in versions before there was a Very low.
func _level_name() -> String:
	return str(Settings.Quality.keys()[_quality]).to_lower() + ("_smooth" if _picture == "smooth" else "")


## Until no new shader has been made for a while.
func _settle() -> void:
	var quiet: int = 0
	var made: float = -1.0
	for frame: int in 400:
		await get_tree().process_frame
		var now: float = Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
		quiet = quiet + 1 if now == made else 0
		made = now
		if quiet >= SETTLE_FRAMES:
			return


func _measure(seconds: float) -> Dictionary:
	var world: RID = _world.get_viewport_rid()
	var root: RID = get_viewport().get_viewport_rid()
	var frames: PackedFloat32Array = []
	var gpu: PackedFloat32Array = []
	var over: PackedFloat32Array = []
	var draw: PackedFloat32Array = []
	var scripts: PackedFloat32Array = []
	var last: int = Time.get_ticks_usec()
	var from: int = last
	var ticks_from: int = Engine.get_physics_frames()
	_ticks = 0
	while last - from < int(seconds * 1000000.0):
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(world))
		over.append(RenderingServer.viewport_get_measured_render_time_gpu(root))
		draw.append(RenderingServer.viewport_get_measured_render_time_cpu(world) + RenderingServer.viewport_get_measured_render_time_cpu(root) + RenderingServer.get_frame_setup_time_cpu())
		scripts.append(_scripts / 1000.0)
	var ticks: int = maxi(Engine.get_physics_frames() - ticks_from, 1)
	var average: float = float(last - from) / 1000.0 / frames.size()
	frames.sort()
	var worst: int = maxi(frames.size() / 100, 1)
	var low: float = 0.0
	for index: int in worst:
		low += frames[frames.size() - 1 - index]
	var info: Callable = func(type: RenderingServer.ViewportRenderInfoType, what: RenderingServer.ViewportRenderInfo) -> int:
		return RenderingServer.viewport_get_render_info(world, type, what)
	return {
		"frame": average, "low": low / worst, "gpu": _middle(gpu), "root": _middle(over), "draw": _middle(draw), "scripts": _middle(scripts),
		"tick": _ticks / 1000.0 / ticks,
		"calls": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"shadow_calls": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"tris": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		"shadow_tris": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		"objects": info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
	}


static func _middle(values: PackedFloat32Array) -> float:
	values.sort()
	return values[values.size() / 2] if not values.is_empty() else 0.0


## Everything, then without one part, turn by turn in the same second: the clock of the graphics card is the same for all.
func _cost(view: String) -> void:
	if _level == null:
		return
	var parts: Dictionary[String, Callable] = {"all": func(_off: bool) -> void: pass}
	var torch: Light3D = _player.get_node(^"%Flashlight") as Light3D
	var casts: bool = torch.shadow_enabled
	if torch.visible:
		parts["torch shadow"] = func(off: bool) -> void: torch.shadow_enabled = casts and not off
	var casting: Array = _level.find_children("*", "Light3D", true, false).filter(func(light: Node) -> bool: return (light as Light3D).shadow_enabled and (light as Light3D).is_visible_in_tree())
	var chooser: Node = _level.get_node_or_null(^"LampShadows")
	if not casting.is_empty():
		parts["%d lamp shadows" % casting.size()] = func(off: bool) -> void:
			if chooser != null:
				chooser.set_process(not off)
			for light: Light3D in casting:
				light.shadow_enabled = not off
	for part: String in ["RiversideFar", "Riverside", "AirDust", "GroundSpots", "MapDress", "AfterRain", "TorchBeam", "FogBanks"]:
		var node: Node3D = _world.find_child(part, true, false) as Node3D
		if node != null and node.is_visible_in_tree():
			parts[part] = func(off: bool) -> void:
				node.visible = not off
				node.process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT
	parts["interface"] = func(off: bool) -> void: (_main.get_node(^"UI") as CanvasLayer).visible = not off
	parts["scripts of the level"] = func(off: bool) -> void: _level.process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT
	parts["scripts of the player"] = func(off: bool) -> void: _player.process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT
	var sums: Dictionary[String, Array] = {}
	for turn: int in 4:
		for part: String in parts:
			parts[part].call(true)
			await _frames(12)
			var numbers: Dictionary = await _measure(0.25)
			parts[part].call(false)
			if not sums.has(part):
				sums[part] = [[], [], [], 0]
			(sums[part][0] as Array).append(numbers["gpu"])
			(sums[part][1] as Array).append(numbers["draw"])
			(sums[part][2] as Array).append(numbers["scripts"])
			sums[part][3] = int(numbers["calls"]) + int(numbers["shadow_calls"])
	var base: Array = sums["all"]
	for part: String in sums:
		print("COST %-18s %-8s %-24s gpu %5.2f (%+.2f) draw-cpu %5.2f (%+.2f) scripts %5.2f (%+.2f) calls %d" % [view, _level_name(), part,
			_mean(sums[part][0]), _mean(base[0]) - _mean(sums[part][0]), _mean(sums[part][1]), _mean(base[1]) - _mean(sums[part][1]),
			_mean(sums[part][2]), _mean(base[2]) - _mean(sums[part][2]), sums[part][3]])


static func _mean(values: Array) -> float:
	var sum: float = 0.0
	for value: float in values:
		sum += value
	return sum / maxf(values.size(), 1.0)


## What is drawn at all, and for each lamp with shadows what stands in its reach, small things apart.
func _list_casters(view: String) -> void:
	var meshes: Array = _world.find_children("*", "GeometryInstance3D", true, false).filter(func(node: Node) -> bool: return (node as GeometryInstance3D).is_visible_in_tree())
	var sizes: PackedInt32Array = [0, 0, 0, 0]
	var kinds: Dictionary[String, int] = {}
	for mesh: GeometryInstance3D in meshes:
		var longest: float = (mesh.global_transform * mesh.get_aabb()).get_longest_axis_size()
		sizes[0 if longest < 0.25 else 1 if longest < 0.6 else 2 if longest < 2.0 else 3] += 1
		var called: String = str(mesh.name).rstrip("0123456789_").left(26)
		kinds[called] = kinds.get(called, 0) + 1
	var names: Array = kinds.keys()
	names.sort_custom(func(one: String, other: String) -> bool: return kinds[one] > kinds[other])
	print("MESHES %s %d: under 0.25 m %d, under 0.6 m %d, under 2 m %d, bigger %d; %s" % [view, meshes.size(), sizes[0], sizes[1], sizes[2], sizes[3],
		", ".join(names.slice(0, 40).map(func(one: String) -> String: return "%s %d" % [one, kinds[one]]))])
	for node: Node in _world.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		if not light.shadow_enabled or not light.is_visible_in_tree():
			continue
		var reach: float = (light as OmniLight3D).omni_range if light is OmniLight3D else (light as SpotLight3D).spot_range if light is SpotLight3D else INF
		var counts: PackedInt32Array = [0, 0, 0, 0]
		var ktri: int = 0
		var each: Array[Array] = []
		for mesh: GeometryInstance3D in meshes:
			if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or mesh.layers & light.shadow_caster_mask == 0:
				continue
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			if (light.global_position.clamp(box.position, box.end)).distance_to(light.global_position) > reach:
				continue
			var longest: float = box.get_longest_axis_size()
			counts[0 if longest < 0.25 else 1 if longest < 0.6 else 2 if longest < 2.0 else 3] += 1
			var drawn: MeshInstance3D = mesh as MeshInstance3D
			if drawn != null and drawn.mesh != null:
				ktri += drawn.mesh.get_faces().size() / 3
				each.append([drawn.mesh.get_surface_count(), drawn.mesh.get_faces().size() / 3, String(drawn.name).left(34), drawn.mesh.shadow_mesh != null if drawn.mesh is ArrayMesh else false])
		print("CASTERS %s %s %s reach %.0f: under 0.25 m %d, under 0.6 m %d, under 2 m %d, bigger %d, triangles %d" % [
			view, light.get_parent().name, light.get_class(), reach, counts[0], counts[1], counts[2], counts[3], ktri])
		each.sort_custom(func(one: Array, other: Array) -> bool: return one[0] > other[0])
		print("   surfaces %d: %s" % [each.reduce(func(sum: int, one: Array) -> int: return sum + int(one[0]), 0), str(each.slice(0, 26))])
		each.sort_custom(func(one: Array, other: Array) -> bool: return one[1] > other[1])
		print("   triangles: %s" % str(each.slice(0, 16)))


## Which scripts are asked every frame, and how many times.
func _count_nodes() -> void:
	var every_frame: Dictionary[String, int] = {}
	var every_tick: Dictionary[String, int] = {}
	for node: Node in get_tree().root.find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		var called: String = script.resource_path.get_file() if script != null else node.get_class()
		if not node.can_process():
			continue
		if node.is_processing():
			every_frame[called] = every_frame.get(called, 0) + 1
		if node.is_physics_processing():
			every_tick[called] = every_tick.get(called, 0) + 1
	for group: Array in [["frame", every_frame], ["tick", every_tick]]:
		var names: Array = (group[1] as Dictionary).keys()
		names.sort_custom(func(one: String, other: String) -> bool: return group[1][one] > group[1][other])
		print("NODES asked every %s: %s" % [group[0], ", ".join(names.slice(0, 40).map(func(one: String) -> String: return "%s %d" % [one, group[1][one]]))])


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame
