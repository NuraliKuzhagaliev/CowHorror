extends Node
## Development tool, not shipped: the last time the farmer gets somebody, on the real farm, as pictures.
##   Godot_console.exe --path . --fixed-fps 30 res://tools/farmer/capture_choke.tscn -- OUT_FOLDER [who=0-3] [view=own|side|face|hand|friend]
##   [yaw=DEGREES the victim looks away from him] [at=x,z] [friend=x,z from him] [light=1] [times=0.4,1.2,...]
## Writes OUT_FOLDER/NN.png, one for each time of the scene's clock.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7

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
	if _args.has("friend"):
		var friend: Player = PLAYER.instantiate()
		friend.name = str(FRIEND)
		friend.character = 1
		friend.set_multiplayer_authority(FRIEND)
		add_child(friend)
		friend.global_position = at + _point("friend", Vector3(5.0, 0.1, 0.0))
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
	_level.get(&"cages").catches[1] = FarmCages.CATCHES
	_watcher = Camera3D.new()
	_watcher.fov = float(_args.get("fov", "50"))
	add_child(_watcher)
	_farmer._catch(player)
	await _shoot(carry.choke)
	get_tree().quit()


func _point(key: String, otherwise: Vector3) -> Vector3:
	if not _args.has(key):
		return otherwise
	var parts: PackedStringArray = _args[key].split(",")
	return Vector3(float(parts[0]), float(parts[2]) if parts.size() > 2 else 0.1, float(parts[1]))


func _shoot(choke: FarmChoke) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var times: PackedStringArray = _args.get("times", "0.3,0.7,1.1,1.5,2.1,2.7,3.3,4.5,5.8,7.2,8.6,8.95,9.1,9.8,11.0,12.5,14.6,15.2,15.6,16.8").split(",")
	var number: int = 0
	for time: String in times:
		while is_instance_valid(choke) and choke.clock < float(time):
			_watch(choke)
			await get_tree().process_frame
		_watch(choke)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_out, number])
		number += 1
	print("CHOKE heard %s said %s listener %d yaw %.2f" % [choke.heard, _farmer.throat.heard, choke.listener, _farmer.rig().stride.look_yaw])


func _watch(choke: FarmChoke) -> void:
	var view: String = _args.get("view", "own")
	if view == "own" or not is_instance_valid(choke):
		return
	var his: Transform3D = _farmer.global_transform
	var throat: Vector3 = choke.throat_place()
	match view:
		"side":
			_watcher.global_position = his * Vector3(-5.2, 2.2, -0.6)
			_watcher.look_at(his * Vector3(0.0, 2.1, -0.6))
		"front":
			_watcher.global_position = his * Vector3(1.2, 1.9, -6.0)
			_watcher.look_at(his * Vector3(0.0, 2.1, 0.0))
		"face":
			_watcher.global_position = throat + his.basis * Vector3(0.95, 0.15, 0.45)
			_watcher.look_at(throat + Vector3.UP * 0.08)
		"hand":
			var turn: float = deg_to_rad(float(_args.get("turn", "90")))
			_watcher.global_position = throat + his.basis * Vector3(sin(turn) * 0.62, 0.12, cos(turn) * 0.62)
			_watcher.look_at(throat)
		"friend":
			for node: Node in get_tree().get_nodes_in_group(&"players"):
				if node.get_multiplayer_authority() == FRIEND:
					_watcher.global_position = (node as Player).global_position + Vector3.UP * 1.6
			_watcher.look_at(his * Vector3(0.0, 2.6, 0.0))
	_watcher.make_current()
