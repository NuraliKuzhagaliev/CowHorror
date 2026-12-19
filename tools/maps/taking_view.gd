extends Node
## Frames of the scene at the lone tree (TreeTaking), from where a player stands and from close up, at its main moments.
## godot --path . --resolution 960x540 res://tools/maps/taking_view.tscn -- OUT_PREFIX [player|close|road]

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const MOMENTS: Array[float] = [0.0, 2.5, 4.4, 5.6, 6.2, 6.46, 6.75, 7.6, 8.5, 9.0, 9.6, 10.6, 11.6, 12.8, 14.0, 15.0]
const STEP: float = 1.0 / 30.0

var _level: Node3D
var _camera: Camera3D
var _player: Player


func _ready() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var prefix: String = arguments[0]
	var from: String = arguments[1] if arguments.size() > 1 else "player"
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	var story: SteppeStory = _level.story
	story.set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	await get_tree().create_timer(1.5).timeout
	var taking: TreeTaking = story.taking
	story.friend.dismount(Transform3D(Basis.IDENTITY, SteppeKit.marker(_level.steppe, "marker_bikes_parked")))
	story.friend.place(taking.spot, PathWalker.yaw_of(Vector3.FORWARD))
	taking.set_lamp(true)
	story.friend.stand_with(ArmanNpc.CLIP_AT_TREE)
	await get_tree().create_timer(0.7).timeout
	_player.global_position = _level.spawn_point
	print("SPOT ", taking.spot, " MOUTH ", taking.mouth, " LENGTH ", taking.spot.distance_to(taking.mouth),
		" SWALLOWED ", taking.swallowed_at, " TOTAL ", taking.total)
	_aim(taking, from)
	taking.begin()
	taking.set_process(false)
	var worst: int = 0
	var longest: float = 0.0
	var compiled: int = int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
	for moment: float in MOMENTS:
		while taking.clock < moment and taking.is_running:
			var before: int = Time.get_ticks_usec()
			taking.advance(STEP)
			worst = maxi(worst, Time.get_ticks_usec() - before)
			await get_tree().process_frame
			var frame: float = (Time.get_ticks_usec() - before) / 1000.0
			if frame > 30.0:
				print("LONG_FRAME %.1f ms at %.2f" % [frame, taking.clock])
			longest = maxf(longest, frame)
		_aim(taking, from)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s_%05.2f.png" % [prefix, from, moment])
	while taking.is_running:
		taking.advance(STEP)
	_level.story.clues.show_clues()
	_aim(taking, "remains")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s_end.png" % [prefix, from])
	print("WORST_STEP_MS ", worst / 1000.0, " LONGEST_FRAME_MS ", longest, " SHADERS_WHILE_DRAWING ",
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)) - compiled)
	get_tree().quit()


func _aim(taking: TreeTaking, from: String) -> void:
	var middle: Vector3 = taking.spot.lerp(taking.mouth, 0.35) + Vector3.UP
	var at: Vector3 = taking.friend.global_position
	var eye: Vector3 = taking.stage.ground_under(taking.spot + Vector3(-7.0, 0.0, -15.0)) + Vector3.UP * 1.6
	match from:
		"player":
			middle = at.lerp(middle, 0.5) + Vector3.UP * 0.5
		"close":
			eye = at + Vector3(0.5, 1.7, -5.0)
			middle = at + Vector3(0.8, 0.9, 0.0)
		"road":
			eye = SteppeKit.marker(_level.steppe, "marker_group_wait") + Vector3.UP * 1.6
		"remains":
			eye = taking.spot + Vector3(1.5, 1.8, -4.5)
			middle = taking.spot + Vector3(1.0, 0.2, 0.5)
	_camera.look_at_from_position(eye, middle)
