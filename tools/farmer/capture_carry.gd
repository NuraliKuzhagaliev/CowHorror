extends Node
## Development tool, not shipped: the farmer catches somebody and takes them by a leg or on his shoulder, as pictures.
##   Godot_console.exe --path . --fixed-fps 30 res://tools/farmer/capture_carry.tscn -- OUT_FOLDER [who=0-3] [view=own|side] [leg=0|1] [light=1] [times=0.4,1.2,...]
## Writes OUT_FOLDER/NN.png, one for each time since he caught them.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _args: Dictionary[String, String] = {}
var _out: String = ""
var _level: Node3D
var _farmer: FarmsteadFarmer
var _watcher: Camera3D


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = word.split("=")
		if pair.size() > 1:
			_args[pair[0]] = pair[1]
		else:
			_out = word
	get_window().size = Vector2i(960, 540)
	CutscenePlayer.enabled = false
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	var at: Vector3 = _point("at", Vector3(60.0, 0.1, -60.0))
	var player: Player = PLAYER.instantiate()
	player.character = int(_args.get("who", "0"))
	add_child(player)
	player.global_position = at + Vector3(0.0, 0.1, -1.9)
	_farmer = _level.get(&"hunters").farmer
	for tick: int in 4:
		await get_tree().physics_frame
	(_level.get(&"story") as Node).set_physics_process(false)
	# The chapter's first scene would go on behind it, whistle and all.
	(_level.get(&"walk") as SackWalk).stop()
	_level.get(&"hunters").wake_farmer(at)
	for tick: int in 4:
		await get_tree().physics_frame
	_farmer.rotation.y = 0.0
	player.rotation.y = PI + deg_to_rad(float(_args.get("yaw", "150")))
	if _args.has("light"):
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40.0, 150.0, 0.0)
		sun.light_energy = 1.2
		add_child(sun)
	var carry: FarmCarry = _level.get(&"carry")
	carry.by_leg_chance = float(_args.get("leg", "1"))
	_watcher = Camera3D.new()
	_watcher.fov = 50.0
	add_child(_watcher)
	_farmer._catch(player)
	await _shoot(player)
	get_tree().quit()


func _point(key: String, otherwise: Vector3) -> Vector3:
	if not _args.has(key):
		return otherwise
	var parts: PackedStringArray = _args[key].split(",")
	return Vector3(float(parts[0]), float(parts[2]) if parts.size() > 2 else 0.1, float(parts[1]))


func _shoot(player: Player) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var clock: float = 0.0
	var number: int = 0
	for time: String in _args.get("times", "0.15,0.5,0.9,1.3,1.8,2.3,2.8,3.3,4.0").split(","):
		while clock < float(time):
			await get_tree().process_frame
			clock += get_process_delta_time()
		if _args.get("view", "side") == "side":
			_watcher.make_current()
			_watcher.global_position = _farmer.global_transform * Vector3(3.6, 1.6, 0.8)
			_watcher.look_at(_farmer.global_transform * Vector3(0.0, 1.1, 0.8))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_out, number])
		number += 1
	print("CARRY pose %d phase %d" % [(_level.get(&"carry") as FarmCarry).seat.pose, (_level.get(&"carry") as FarmCarry).phase])
