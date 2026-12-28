extends Node
## The locusts over the steppe road, frame by frame, from the saddle and from the side. Not shipped.
## godot --path . --resolution 960x540 res://tools/maps/swarm_view.tscn -- OUT_PREFIX [seconds ...]

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _camera: Camera3D
var _prefix: String


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	var at: Array[float] = []
	for text: String in args.slice(1):
		at.append(float(text))
	if at.is_empty():
		at = [-6.0, -0.5, 0.25, 0.7, 1.5, 3.5, 6.0, 9.5, 13.0, 16.0]
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = _level.spawn_point
	add_child(player)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	await get_tree().create_timer(2.0).timeout
	var story: SteppeStory = _level.story
	story.set_physics_process(false)
	var swarm: LocustSwarm = story.swarm
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.seat(player)
	bike.global_transform = swarm.global_transform * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-14.0, 0.25, 0.6))
	bike.reset_physics_interpolation()
	await get_tree().create_timer(1.0).timeout
	swarm._apply_coming()
	swarm._apply_burst(-FenceBreak.GROANS)
	for index: int in at.size():
		while swarm.clock < at[index] and swarm.state == LocustSwarm.State.BURST:
			await get_tree().process_frame
		if at[index] < -FenceBreak.GROANS:
			swarm.fence.restore()
		get_viewport().get_camera_3d()
		(player.get_node(^"%Camera") as Camera3D).make_current()
		await _save("%02d_eyes_%04.1f" % [index, at[index]])
		_camera.global_transform = swarm.global_transform * Transform3D(Basis.IDENTITY, Vector3(-19.0, 5.5, -7.5)).looking_at(Vector3(0.0, 1.0, 1.5))
		_camera.global_position = swarm.global_transform * Vector3(-19.0, 5.5, -7.5)
		_camera.look_at(swarm.global_transform * Vector3(0.0, 1.0, 1.5))
		_camera.make_current()
		_camera.reset_physics_interpolation()
		await _save("%02d_side_%04.1f" % [index, at[index]])
	print("fps ", Engine.get_frames_per_second(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _save(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
