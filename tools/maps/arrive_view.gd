extends Node
## Frames of the arrival at the second location (the player's own eyes) and of Arman at the toilet door.
## godot --path . --resolution 960x540 res://tools/maps/arrive_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	await _wait(2.0)
	level.cut_to_far()
	await _wait(7.0)
	await _grab(prefix + "a_arrive")
	var story: RiversideStory = level.story
	var station: Node3D = level.get_node(^"RiversideFar") as Node3D
	story.set_physics_process(false)
	var friend: RoadFriend = story.friend
	friend.dismount(Transform3D(Basis.IDENTITY, RiversideKit.to_world(RiversideStory.PARKING)))
	var door_at: Vector3 = story.on_ground([RiversideStory.WAY_IN[3]])[0]
	var into: Vector3 = RiversideKit.to_world(RiversideStory.WC_DOOR) - door_at
	friend.place(door_at, PathWalker.yaw_of(into))
	friend.reach_for(RiversideKit.to_world(RiversideStory.WC_DOOR))
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.global_position = station.to_global(Vector3(1578.4, 10.8, -101.0))
	camera.look_at(station.to_global(Vector3(1580.1, 10.1, -102.8)))
	camera.make_current()
	camera.reset_physics_interpolation()
	await _wait(1.0)
	await _grab(prefix + "b_door")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _grab(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + ".png")
