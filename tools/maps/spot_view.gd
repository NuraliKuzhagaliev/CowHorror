extends Node
## Frames of the riverside level from given places (not shipped), by the light of the game or with a lamp at the camera.
## godot --path . --resolution 960x540 res://tools/maps/spot_view.tscn -- OUT_PREFIX [night=1] [lamp=2.0] [till=1] [bridge=3:60] [open=Fridge3] [take=GOOD:COUNT]
##   [ajar=0.4: the friend in the toilet] [claws=SECONDS]
##   NAME|x,y,z|x,y,z ...     the eye and what it looks at, model coordinates

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	# The story needs somebody in the world.
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 70.0
	add_child(camera)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.omni_range = 25.0
	lamp.light_energy = 0.0
	camera.add_child(lamp)
	await get_tree().create_timer(1.0).timeout
	level.story.set_physics_process(false)
	# What the evening begins with (his camera's list of files) lies over the picture.
	level.story.intro.end()
	level.cover(false, 0.0)
	for arg: String in args.slice(1):
		var parts: PackedStringArray = arg.split("|")
		if parts.size() == 3:
			camera.global_position = _spot(parts[1])
			camera.look_at(_spot(parts[2]))
			camera.reset_physics_interpolation()
			camera.make_current()
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s%s.png" % [args[0], parts[0]])
		elif arg == "night=1":
			level.set_night(true)
		elif arg == "till=1":
			level.story.scare.skip()
		elif arg.begins_with("claws="):
			# Held still at that second of the scene.
			level.story.claws.set_physics_process(false)
			level.story.claws._apply_state(ToiletScare.State.REACHING, float(arg.trim_prefix("claws=")), 0.0)
		elif arg.begins_with("ajar="):
			(level.get_node(RiversideStory.DOOR_PATH) as Door).swing(true, RiversideKit.to_world(Vector3(1572.3, 9.2, -106.0)), 0.0)
			(level.get_node(RiversideStory.DOOR_PATH) as Door).hold_at(float(arg.trim_prefix("ajar=")), 0.0)
			level.story.friend.dismount(Transform3D(Basis.IDENTITY, RiversideKit.to_world(Vector3(1565.0, 9.2, -97.3))))
			level.story.friend.place(RiversideKit.to_world(Vector3(1572.27, 9.2, -105.5)), PathWalker.yaw_of(RiversideKit.to_world(Vector3(1571.8, 0.0, -107.5)) - RiversideKit.to_world(Vector3(1572.27, 0.0, -105.5))))
		elif arg.begins_with("open="):
			(level.get_node(NodePath("RiversideFar/" + arg.trim_prefix("open="))) as Door).swing(true, Vector3.ZERO, 0.0)
		elif arg.begins_with("take="):
			var pick: PackedStringArray = arg.trim_prefix("take=").split(":")
			for number: int in int(pick[1]):
				level.shop.ledger.purse = 5000
				level.shop.take(player, int(pick[0]))
				if player.inventory.held_item() != null:
					player.inventory.held_item().use_up()
				await get_tree().create_timer(0.1).timeout
		elif arg.begins_with("lamp="):
			lamp.light_energy = float(arg.trim_prefix("lamp="))
		elif arg.begins_with("bridge="):
			var state: PackedStringArray = arg.trim_prefix("bridge=").split(":")
			level.collapse._apply_state(int(state[0]), float(state[1]))
			await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _spot(text: String) -> Vector3:
	var numbers: PackedFloat64Array = text.split_floats(",")
	return RiversideKit.to_world(Vector3(numbers[0], numbers[1], numbers[2]))
