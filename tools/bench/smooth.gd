extends "res://tools/bench/bench.gd"
## The two ways the world is brought to the window (Settings.picture), side by side (not shipped).
##   godot --path . --resolution 1280x720 res://tools/bench/smooth.tscn -- out=FOLDER sets=farm look=default [only=...] [quality=...] do=pairs
##   do=pairs   each place with the level standing still, in turns: cost on the graphics card, how bright, how it trembles
##   snap=1  the vertices snap in the smooth picture too;  sharp=1.0  another Viewport.fsr_sharpness (0 the sharpest, 2 none)
##   vectors=1  lines where the engine believes the things in motion come from (in motion)
##   do=lost    with sets=live: what is deleted at the wrong moment, twenty seconds from each checkpoint
##   do=over    what is laid over the world or drawn with it: rain, the phone, words of a level, a lock, a torn picture
##   coarse=1   the smooth picture out of 320x180, which the game never does (WorldPicture.SMOOTH_SHRINK_MOST)
##   do=motion  pictures of things in motion, frame by frame; needs --fixed-fps 60

const TURNS: int = 4
const LOST_SECONDS: float = 20.0

var _do: String = "pairs"
var _snaps: bool = false
var _vectors: bool = false
var _is_coarse: bool = false
## What Viewport.fsr_sharpness is set to instead of the game's own (negative: left alone).
var _sharp: float = -1.0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("do="):
			_do = arg.get_slice("=", 1)
		if arg == "snap=1":
			_snaps = true
		if arg.begins_with("sharp="):
			_sharp = arg.get_slice("=", 1).to_float()
		_vectors = _vectors or arg == "vectors=1"
		_is_coarse = _is_coarse or arg == "coarse=1"
	super()


func _set_quality(quality: int) -> void:
	super(quality)
	if _sharp >= 0.0 and _world != null:
		_world.fsr_sharpness = _sharp
	if _is_coarse and _picture == "smooth" and _world != null:
		WorldPicture.show_on(_main.get_node(^"Screen") as SubViewportContainer, _world, 4, true)
	if _snaps:
		for parameter: StringName in PsxMaterial.UNSNAPPED:
			Settings.set_shader(parameter, PsxMaterial.globals_for(Settings.psx_effect)[parameter])


func _see_all(which: String) -> void:
	if _do == "motion":
		await _motion(which)
	elif _do == "over":
		await _over_it(which)
	else:
		await super(which)


## sets=live: the story runs from its checkpoints. With do=lost: which visible things are deleted between the physics step
## and the drawing (they cost everything in motion its way of a picture, see Vfx), by the first word of their path.
func _in_every_quality(view: String, stand: Callable = Callable()) -> void:
	if _do == "lost":
		await _count_the_lost(view)
	else:
		await _compare(view, stand)


func _count_the_lost(view: String) -> void:
	var hunters: Node = _level.get(&"hunters") as Node
	if hunters != null:
		hunters.call(&"wake_farmer", _player.global_position + Vector3(6.0, 0.0, 0.0))
	var frames: Dictionary[int, bool] = {}
	var what: Dictionary[String, int] = {}
	var gone: Callable = func(node: Node) -> void:
		if node is VisualInstance3D and not Engine.is_in_physics_frame():
			frames[Engine.get_process_frames()] = true
			var called: String = "%s/%s" % [node.get_parent().name, node.name]
			what[called] = what.get(called, 0) + 1
	get_tree().node_removed.connect(gone)
	var from: int = Engine.get_process_frames()
	await get_tree().create_timer(LOST_SECONDS).timeout
	get_tree().node_removed.disconnect(gone)
	print("LOST %-18s %d of %d pictures: %s" % [view, frames.size(), Engine.get_process_frames() - from, what])


func _see_swarm() -> void:
	pass


func _see_farmer() -> void:
	pass


func _compare(view: String, stand: Callable) -> void:
	for quality: int in _qualities:
		_level.process_mode = Node.PROCESS_MODE_DISABLED
		_player.process_mode = Node.PROCESS_MODE_DISABLED
		var sums: Dictionary[String, Array] = {}
		for turn: int in TURNS:
			for way: String in ["pixels", "smooth"]:
				_picture = way
				_set_quality(quality)
				if stand.is_valid():
					stand.call()
				await _frames(60)
				var gpu: float = (await _measure(0.5))["gpu"]
				var light: float = 0.0
				var last: Image = null
				var tremble: float = 0.0
				for shot: int in 6:
					var image: Image = await _grab()
					light += _light(image) / 6.0
					if last != null:
						tremble += _apart(last, image) / 5.0
					last = image
				if turn == 0:
					last.save_png("%s/%s_%s.png" % [_out, view, _level_name()])
					(await _grab()).save_png("%s/%s_%s_next.png" % [_out, view, _level_name()])
				if not sums.has(way):
					sums[way] = [[], [], []]
				for part: int in 3:
					(sums[way][part] as Array).append([gpu, light, tremble][part])
		_level.process_mode = Node.PROCESS_MODE_INHERIT
		_player.process_mode = Node.PROCESS_MODE_INHERIT
		var hard: Array = sums["pixels"].map(_mean)
		var soft: Array = sums["smooth"].map(_mean)
		print("PAIR %-18s %-9s world %s | gpu %5.2f -> %5.2f (%+.2f) | light %6.2f -> %6.2f (%+.2f %%) | trembles %.3f -> %.3f" % [
			view, str(Settings.Quality.keys()[quality]).to_lower(), _world.size, hard[0], soft[0], soft[0] - hard[0],
			hard[1], soft[1], (soft[1] / hard[1] - 1.0) * 100.0, hard[2], soft[2]])


## The world without the words over it.
func _grab() -> Image:
	(_main.get_node(^"UI") as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


static func _light(image: Image) -> float:
	var small: Image = image.duplicate() as Image
	small.convert(Image.FORMAT_L8)
	var sum: int = 0
	for one: int in small.get_data():
		sum += one
	return float(sum) / small.get_data().size()


## How far two pictures are from each other (0..255, the mean of all pixels).
static func _apart(one: Image, other: Image) -> float:
	var a: Image = one.duplicate() as Image
	var b: Image = other.duplicate() as Image
	a.convert(Image.FORMAT_L8)
	b.convert(Image.FORMAT_L8)
	var from: PackedByteArray = a.get_data()
	var to: PackedByteArray = b.get_data()
	var sum: int = 0
	for index: int in range(0, from.size(), 3):
		sum += absi(from[index] - to[index])
	return float(sum) * 3.0 / from.size()


# ---- motion ------------------------------------------------------------------------------------------------

func _motion(which: String) -> void:
	for way: String in _pictures:
		_picture = way
		_set_quality(_qualities[0])
		match which:
			"farm":
				await _walk_and_turn("walk", Vector3(76.0, 1.65, -20.0), Vector3(62.0, 1.2, -38.0), Vector3(3.0, 0.0, 0.0), 0.0)
				await _walk_and_turn("turn", Vector3(76.0, 1.65, -20.0), Vector3(62.0, 1.2, -38.0), Vector3.ZERO, 1.6)
				await _cut_to_the_kitchen()
				await _sparks()
				await _run_past("farmer")
				await _run_past("cow")
			"steppe":
				await _walk_and_turn("corn_walk", STEPPE["corn"][0], STEPPE["corn"][1], Vector3(0.0, 0.0, 3.0), 0.3)
				await _swarm_flies()
			"road":
				await _ride()


## `frames` frames one after the other; `step` is asked before each. Those named in `keep` are saved.
func _film(scene: String, frames: int, keep: Array[int], step: Callable) -> void:
	if not _wants(scene):
		return
	_world.debug_draw = Viewport.DEBUG_DRAW_MOTION_VECTORS if _vectors else Viewport.DEBUG_DRAW_DISABLED
	for frame: int in frames:
		await get_tree().physics_frame
		step.call(frame)
		if keep.has(frame):
			var image: Image = await _grab()
			image.save_png("%s/%s_%s_%03d.png" % [_out, scene, _level_name(), frame])


func _walk_and_turn(scene: String, eye: Vector3, look: Vector3, pace: Vector3, turn: float) -> void:
	_stand(eye, look, true)
	await _settle()
	await _film(scene, 34, [30, 31, 33], func(_frame: int) -> void:
		_player.global_position += pace / 60.0
		_player.rotation.y += turn / 60.0)


func _cut_to_the_kitchen() -> void:
	_stand(FARM["house_kitchen"][0], FARM["house_kitchen"][1], true)
	await _settle()
	_stand(FARM["farm_yard"][0], FARM["farm_yard"][1], true)
	await _settle()
	await _film("cut", 20, [9, 10, 11, 12, 14, 18], func(frame: int) -> void:
		if frame == 10:
			_stand(FARM["house_kitchen"][0], FARM["house_kitchen"][1], true))


func _sparks() -> void:
	var sparks: WireSparks = _level.find_child("WireSparks", true, false) as WireSparks
	if sparks == null or sparks.ends.is_empty():
		return
	var at: Vector3 = sparks.ends[0].global_position
	_stand(at + Vector3(2.5, 0.8, 2.5), at, false)
	await _settle()
	await _film("sparks", 30, [6, 10, 16, 24], func(frame: int) -> void:
		if frame == 2:
			sparks.crack(0))


## One of the hunters goes by three metres before the eyes, fast.
func _run_past(who: String) -> void:
	var hunters: Node = _level.get(&"hunters") as Node
	var from: Vector3 = Vector3(72.0, 0.05, -38.0)
	_stand(Vector3(76.0, 1.65, -33.0), Vector3(76.0, 1.4, -38.0), true)
	var body: Node3D
	if who == "farmer":
		hunters.call(&"wake_farmer", from)
		body = hunters.get(&"farmer") as Node3D
	else:
		hunters.call(&"_show_cow", true, from, PI / 2.0)
		body = hunters.get(&"cow") as Node3D
	body.set_physics_process(false)
	await _settle()
	await _film(who, 34, [26, 27, 28, 29, 30], func(frame: int) -> void:
		body.global_position = from + Vector3(frame * 7.0 / 60.0, 0.0, 0.0)
		body.rotation.y = -PI / 2.0)
	body.set_physics_process(true)
	if who == "farmer":
		hunters.call(&"rest_farmer")
	else:
		hunters.call(&"_show_cow", false, from, 0.0)


func _swarm_flies() -> void:
	var swarm: Node3D = _level.find_child("LocustSwarm", true, false) as Node3D
	if swarm == null or not _wants("swarm") or _picture != _pictures[0] and _pictures.size() > 1:
		return
	var eye: Vector3 = swarm.global_transform * Vector3(-9.0, 1.6, 0.5)
	_stand(eye, swarm.global_transform * Vector3(0.0, 1.4, -2.0), true)
	await _settle()
	await _film("swarm", 100, [40, 41, 42, 90], func(frame: int) -> void:
		if frame == 1:
			swarm.call(&"_apply_burst", 0.0))


## Down the path by the river past the bikes, as fast as one of them.
func _ride() -> void:
	await _walk_and_turn("ride", Vector3(-30.0, 2.2, 405.0), Vector3(-30.5, 2.0, 380.0), Vector3(0.0, 0.0, -8.0), 0.0)
	var bike: Vehicle = _level.find_child("Bike0", true, false) as Vehicle
	if bike == null:
		return
	var look: Node3D = bike
	var home: Vector3 = bike.global_position
	bike.process_mode = Node.PROCESS_MODE_DISABLED
	_stand(home + Vector3(2.4, 1.2, 0.0), home + Vector3(0.0, 0.6, 0.0), false)
	await _settle()
	await _film("wheels", 34, [30], func(frame: int) -> void:
		look.global_position = home + Vector3(0.0, 0.0, (frame - 30) * 7.0 / 60.0))
	look.global_position = home
	bike.process_mode = Node.PROCESS_MODE_INHERIT


# ---- over the world ----------------------------------------------------------------------------------------

func _over_it(which: String) -> void:
	for way: String in _pictures:
		_picture = way
		_set_quality(_qualities[0])
		match which:
			"road":
				(_level.get(&"_title") as Label).text = "Three hours later"
				(_level.get(&"_title") as Label).modulate.a = 1.0
				(_level.get(&"_clock") as Label).visible = true
				_stand(PARK["park_middle"][0], PARK["park_middle"][1], false)
				await _settle()
				await _film("title", 5, [4], func(_frame: int) -> void: pass)
			"farm":
				await _rain_and_all()


func _rain_and_all() -> void:
	_stand(FARM["farm_yard_torch"][0], FARM["farm_yard_torch"][1], true)
	var storm: Storm = Storm.create(_level)
	storm.begin(0.1)
	await _frames(90)
	await _film("storm", 34, [32, 33], func(_frame: int) -> void: _player.rotation.y += 0.4 / 60.0)
	storm.calm()
	storm.queue_free()
	var scream: FaceScream = FaceScream.begin(_level, 3.0)
	await _film("torn", 34, [30], func(_frame: int) -> void: pass)
	scream.queue_free()
	var lock: CodeLockUi = (load("res://game/puzzles/code_lock_ui.tscn") as PackedScene).instantiate() as CodeLockUi
	lock.setup(null, _player)
	lock.process_mode = Node.PROCESS_MODE_DISABLED
	_level.add_child(lock)
	await _film("lock", 10, [9], func(_frame: int) -> void: pass)
	lock.free()
	(_player.find_child("PocketLight", true, false) as PocketLight).read(true)
	await _frames(90)
	await _film("phone", 10, [9], func(_frame: int) -> void: pass)
	(_player.find_child("PocketLight", true, false) as PocketLight).read(false)
