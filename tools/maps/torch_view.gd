extends Node
## Arman walking off to the lone tree with the camcorder lamp in his hand (TreeTakingStage), seen close from the side,
## from in front and from behind, to check that the torch is in his hand and the light comes out of it.
## godot --path . --resolution 960x540 res://tools/maps/torch_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const VIEWS: Dictionary[String, Vector3] = {"side": Vector3(2.4, 1.5, 0.0), "front": Vector3(0.6, 1.6, -3.2), "back": Vector3(-0.8, 1.9, 3.6)}


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var story: SteppeStory = level.story
	story.set_physics_process(false)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 60.0
	add_child(camera)
	camera.make_current()
	await get_tree().create_timer(1.5).timeout
	var taking: TreeTaking = story.taking
	var friend: RoadFriend = story.friend
	friend.dismount(Transform3D(Basis.IDENTITY, SteppeKit.marker(level.steppe, "marker_bikes_parked")))
	var start: Vector3 = taking.spot + Vector3(-14.0, 0.0, 0.0)
	var way: PackedVector3Array = story.ground_route([start, start + Vector3(10.0, 0.0, 0.0)])
	friend.place(way[0], PathWalker.yaw_of(way[1] - way[0]))
	taking.set_lamp(true)
	friend.start(way, SteppeStory.WALK_SPEED)
	for second: float in [1.2, 2.0, 2.8]:
		await get_tree().create_timer(second - (0.0 if second == 1.2 else 0.8)).timeout
		for view: String in VIEWS:
			var basis: Basis = friend.global_basis
			var eye: Vector3 = friend.global_position + basis.x * VIEWS[view].x + Vector3.UP * VIEWS[view].y + basis.z * VIEWS[view].z
			camera.look_at_from_position(eye, friend.global_position + Vector3.UP * 1.1)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s%s_%.1f.png" % [prefix, view, second])
	var lamp: Node3D = taking.stage.lamp
	var hand: Skeleton3D = friend.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bone: int = hand.find_bone("hand.r")
	var at: Vector3 = hand.global_transform * hand.get_bone_global_pose(bone).origin if bone >= 0 else Vector3.INF
	print("LAMP ", lamp.global_position, " visible ", lamp.visible, " HAND ", at, " GAP ", lamp.global_position.distance_to(at))
	print("LAMP_AHEAD ", (-lamp.global_basis.z).dot(-friend.global_basis.z))
	get_tree().quit()
