extends Node
## Development tool, not shipped: the end of chapter 2 (`FarmFinale`) as pictures, from a seat of the stalled truck.
##   Godot_console.exe --path . --fixed-fps 30 res://tools/farmer/capture_finale.tscn -- OUT_FOLDER [seat=0-7] [turn=DEGREES]
##   [view=own|side] [from=SECOND of the scene] [times=-3,0.2,...] [rush=SECOND]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _args: Dictionary[String, String] = {}
var _out: String = ""
var _level: Node3D
var _player: Player
var _truck: PickupTruck
var _watcher: Camera3D


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = word.split("=")
		if pair.size() > 1:
			_args[pair[0]] = pair[1]
		else:
			_out = word
	get_window().size = Vector2i(960, 540)
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate()
	add_child(_player)
	_truck = (_level.get(&"pickup") as FarmPickup).vehicle
	(_level.get(&"story") as Node).set_physics_process(false)
	_truck.global_position = SteppeKit.marker(_level.get(&"farm") as Node3D, "marker_exit_stall") + Vector3.UP * 0.4
	_truck.rotation.y = -PI / 2.0 + 0.45
	_truck.reset_physics_interpolation()
	var seat: int = int(_args.get("seat", "4"))
	_truck.occupants[seat] = 1
	_player.vehicle = _truck
	_player.seat = seat
	_watcher = Camera3D.new()
	_watcher.fov = 60.0
	add_child(_watcher)
	for tick: int in 30:
		await get_tree().physics_frame
	(_level.get(&"gate") as YardGate)._apply_hits(YardGate.HITS, false)
	var finale: FarmFinale = _level.get(&"finale")
	finale.storm.begin(0.5)
	for tick: int in 30:
		await get_tree().physics_frame
	finale._apply_stage(FarmFinale.Stage.STALL, FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + float(_args.get("from", "-4")))
	await _shoot(finale.show)
	get_tree().quit()


func _shoot(show: FarmFinaleShow) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var rush: float = float(_args.get("rush", "1000"))
	var number: int = 0
	for time: String in _args.get("times", "-3,-1.5,-0.5,0,0.4,0.8,1.3,1.8,2.3,2.8,3.3,3.65,3.8,4.0,4.32,4.45,4.8,5.5,7,9").split(","):
		while show.clock < float(time):
			_watch(show)
			if show.clock >= rush:
				show.rush()
			_look_back()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_out, number])
		number += 1
	print("FINALE seen %s, %d fps" % [show.seen, Engine.get_frames_per_second()])


## `view=own`: the rider's own eyes, turned to her.
func _look_back() -> void:
	if _args.get("view", "back") == "own":
		_player.set(&"_ride_look", deg_to_rad(float(_args.get("turn", "0"))))


func _watch(show: FarmFinaleShow) -> void:
	var middle: Vector3 = show.global_position + Vector3.UP * 2.5
	if _args.get("view", "back") == "side":
		_watcher.global_position = show.global_position + Vector3(6.0, 3.0, 13.0)
		_watcher.look_at(middle)
		_watcher.make_current()
	elif _args.get("view", "back") == "back":
		_watcher.global_position = _truck.to_global(Vector3(0.0, 2.0, 1.6))
		_watcher.look_at(middle)
		_watcher.make_current()
