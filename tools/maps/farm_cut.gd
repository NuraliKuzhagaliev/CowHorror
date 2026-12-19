extends Node
## Measures the cut from the corn of the steppe to the farm in the real game: every frame longer than 25 ms, how long
## the picture is covered, how long until the player can move again. Run it with APPDATA pointed at an empty folder:
## the real save must not be touched.
## godot --path . --resolution 960x540 res://tools/maps/farm_cut.tscn -- OUT_PREFIX

const MAIN: PackedScene = preload("res://core/main.tscn")
const SECONDS_AFTER: float = 8.0

var _main: Node
var _prefix: String
var _last: int = 0
var _start: int = 0
var _long: PackedStringArray = []
var _covered: float = 0.0
var _longest: float = 0.0
var _arrived: float = -1.0
var _measuring: bool = false


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	process_priority = 1000
	_main = MAIN.instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await _wait(1.0)
	for child: Node in _main.get_node(^"UI").get_children():
		if child is MainMenu:
			child.queue_free()
	_main.call(&"_go_to_level", SteppeStory.LEVEL_INDEX)
	while not _story() is SteppeStory:
		await get_tree().process_frame
	await _wait(2.5)
	var story: SteppeStory = _story() as SteppeStory
	var player: Player = get_tree().get_first_node_in_group(&"players") as Player
	var ride: Vehicle = Vehicle.of_peer(1, get_tree())
	if ride != null:
		ride.release_rider(1)
	story.set(&"phase", SteppeStory.Phase.WALK)
	var steppe: Node3D = story.get(&"_steppe") as Node3D
	player.respawn.rpc_id(1, SteppeKit.marker(steppe, "trigger_field_enter") + Vector3.UP * 0.3)
	# The walk through the corn takes longer than this.
	await _wait(8.0)
	var out: Vector3 = SteppeKit.marker(steppe, SteppeStory.FARM_MARK)
	var from: Vector3 = SteppeKit.marker(steppe, "path_field_guide_04")
	player.respawn.rpc_id(1, from + Vector3.UP * 0.3)
	player.rotation.y = PathWalker.yaw_of(out - from)
	await _wait(0.5)
	_start = Time.get_ticks_usec()
	_last = _start
	_measuring = true
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var shot: int = 0
	var after: float = 0.0
	while after < SECONDS_AFTER:
		await _wait(0.2)
		if _arrived >= 0.0:
			after += 0.2
		if _since() > 25.0:
			break
		_grab("f%03d_%05.2f" % [shot, _since()])
		shot += 1
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	print("CUT phase ", story.phase if is_instance_valid(story) else -1, " at ", player.global_position)
	print("CUT yaw %.1f, pitch %.2f, checkpoint %s" % [rad_to_deg(player.rotation.y), player.get_pitch(), (_main.get(&"_checkpoints") as CheckpointService).last.get("checkpoint_id", "")])
	print("CUT longest frame %.0f ms, covered %.2f s, farm after %.2f s" % [_longest, _covered, _arrived])
	for line: String in _long:
		print("  ", line)
	get_tree().quit()


func _process(_delta: float) -> void:
	if not _measuring:
		return
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _last) / 1000.0
	_last = now
	# The loading screen, or the last picture of the old level that stands for it.
	var loading: bool = (_main.get_node(^"%Loading") as Control).visible or (_main.get(&"_cut") as SeamlessCut).is_covering
	if loading:
		_covered += took / 1000.0
	if _arrived < 0.0 and _story() is FarmsteadStory and not loading:
		_arrived = _since()
	if took > 25.0:
		_long.append("%.2f s: %.0f ms%s" % [_since(), took, " (covered)" if loading else ""])
		_longest = maxf(_longest, took)


func _since() -> float:
	return (Time.get_ticks_usec() - _start) / 1000000.0


func _story() -> Node:
	return _main.get_node_or_null(^"Screen/SubViewport/Level/Story")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _grab(name_of: String) -> void:
	get_viewport().get_texture().get_image().save_jpg("%s%s.jpg" % [_prefix, name_of], 0.85)
	_last = Time.get_ticks_usec()
