extends Node3D
## Arman comes off his bike before the fence, from the eyes of who helps and from the side. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_spill.tscn -- OUT_DIR own|side

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const EVERY: int = 7
const SHOTS: int = 18


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child(player)
	level.call(&"begin_at_night")
	level.call(&"cover", false, 0.0)
	var story: RiversideStory = level.get(&"story") as RiversideStory
	story.friend.mount()
	story._go(RiversideStory.ROUTE_BACK, RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_BRIDGE)
	var end: float = PathWalker.length(story._route)
	story.friend.distance = end - 14.0
	var at: Vector3 = PathWalker.point_at(story._route, end - 1.4)
	player.global_position = at + Vector3.UP * 0.2
	var falls: Vector3 = PathWalker.point_at(story._route, end - RiversideStory.FALLS_BEFORE)
	var to: Vector3 = falls - at
	player.rotation.y = atan2(-to.x, -to.z)
	player.set_pitch(-0.35)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	var spill: ArmanSpill = story.spill
	while spill.step == ArmanSpill.Step.BEFORE:
		await get_tree().physics_frame
	player.global_position = spill._ground * Vector3(-0.2, 0.1, 2.0)
	var down: Vector3 = spill._ground * Vector3(0.0, 0.2, 0.6) - player.global_position
	player.rotation.y = atan2(-down.x, -down.z)
	player.set_pitch(-0.65)
	if args[1] == "side":
		camera.fov = 55.0
		camera.look_at_from_position(spill._ground * Vector3(-2.4, 1.2, 0.6), spill._ground * Vector3(0.0, 0.4, 0.4))
		camera.make_current()
	for shot: int in SHOTS:
		for frame: int in EVERY:
			await get_tree().process_frame
		if shot == 6:
			spill._on_helped(player)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [args[0], args[1], shot])
	get_tree().quit()
