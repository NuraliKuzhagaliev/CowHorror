extends Node
## Measures what the endless ground of a dream costs while somebody runs through it: every physics tick of a straight run,
## the same for the same seed. Prints the ticks and the frames.
## godot --path . --resolution 640x360 res://tools/qa/dream_walk.tscn -- [SEED] [SECONDS]

const SPEED: float = 4.9
## Ticks of the first moments, while the shaders and sounds are read, do not count.
const WARM_UP: int = 90

var _dream: Dream
var _since: int = 0
var _tick: int = 0
var _ticks: PackedFloat32Array = PackedFloat32Array()
var _frames: PackedFloat32Array = PackedFloat32Array()


## Runs before everything else in a tick.
class First:
	extends Node
	var began: int = 0

	func _physics_process(_delta: float) -> void:
		began = Time.get_ticks_usec()


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var seed_value: int = int(args[0]) if args.size() > 0 else 3
	var seconds: float = float(args[1]) if args.size() > 1 else 12.0
	var first: First = First.new()
	first.process_physics_priority = -1000
	add_child(first)
	process_physics_priority = 1000
	for theme: int in DreamRules.THEMES.size():
		_dream = Dream.create(theme, seed_value, [-1] as Array[int])
		add_child(_dream)
		_dream.walker.frozen = true
		await get_tree().physics_frame
		await get_tree().physics_frame
		_dream.friends.finish()
		_dream.scares.is_quiet = true
		_dream.way.is_over = true
		_ticks.clear()
		_frames.clear()
		var way: Vector3 = Vector3.LEFT if _dream.theme == &"house" else Vector3.FORWARD
		var at: Vector3 = Vector3(-14.0, 0.1, -16.0) if _dream.theme == &"house" else Vector3(0.0, 0.1, 8.5)
		_dream.walker.rotation.y = atan2(-way.x, -way.z)
		for tick: int in WARM_UP + int(seconds * 60.0):
			await get_tree().physics_frame
			if tick > WARM_UP:
				at += way * SPEED / 60.0
			_dream.walker.position = at
			_dream.walker.velocity = Vector3.ZERO
			_since = first.began
			_tick = tick
		_tell()
		_dream.queue_free()
		_dream = null
		_tick = 0
		await get_tree().physics_frame
	get_tree().quit()


func _physics_process(_delta: float) -> void:
	if _dream != null and _tick > WARM_UP:
		_ticks.append((Time.get_ticks_usec() - (get_child(0) as First).began) / 1000.0)


func _process(delta: float) -> void:
	if _dream != null and _tick > WARM_UP:
		_frames.append(delta * 1000.0)


func _tell() -> void:
	_ticks.sort()
	_frames.sort()
	print("WALK %s: ticks median %.1f, 99%% %.1f, worst %.1f ms, over 5 ms %d, over 8 ms %d of %d; frames median %.1f, 99%% %.1f, worst %.1f ms; %d pieces" % [
		_dream.theme, _ticks[_ticks.size() >> 1], _ticks[int(_ticks.size() * 0.99)], _ticks[-1], _over(5.0), _over(8.0), _ticks.size(),
		_frames[_frames.size() >> 1], _frames[int(_frames.size() * 0.99)], _frames[-1], _dream.world.piece_count()])


func _over(limit: float) -> int:
	return _ticks.size() - _ticks.bsearch(limit)
