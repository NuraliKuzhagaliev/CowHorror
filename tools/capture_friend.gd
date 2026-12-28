extends Node3D
## Arman on his bike and walking it, the hands close up. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_friend.tscn -- OUT.png


func _ready() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, 60.0, 0.0)
	add_child(sun)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.45, 0.5, 0.58)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	add_child(sky)
	var friend: RoadFriend = RoadFriend.new()
	add_child(friend)
	friend.set_physics_process(false)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 32.0
	add_child(camera)
	camera.make_current()
	if OS.get_cmdline_user_args().size() > 1:
		await _film_walk(friend, camera)
		get_tree().quit()
		return
	var sheet: Image = Image.create_empty(1440, 540, false, Image.FORMAT_RGB8)
	for row: int in 2:
		if row == 1:
			friend.walk_bike(true)
		else:
			friend.mount()
		var at: Array[Vector3] = [Vector3(1.8, 1.4, -0.9), Vector3(-0.9, 1.7, -1.6), Vector3(0.1, 2.3, 0.6)]
		await get_tree().create_timer(0.5).timeout
		await _measure(friend)
		for i: int in at.size():
			camera.global_position = friend.global_position + at[i]
			camera.look_at(friend.global_position + Vector3(0.0, 1.0, -0.4))
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(shot, Rect2i(0, 0, 480, 270), Vector2i(i * 480, row * 270))
	sheet.save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()


## With a second argument: how he starts, walks at the speed of his way to the tree, turns a corner and stops, twelve pictures
## from beside him, the camcorder in his hand.
func _film_walk(friend: RoadFriend, camera: Camera3D) -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
	for i: int in 80:
		var line: MeshInstance3D = MeshInstance3D.new()
		var plank: BoxMesh = BoxMesh.new()
		plank.size = Vector3(20.0, 0.02, 0.25)
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = Color(0.3, 0.29, 0.27) if i % 2 == 0 else Color(0.5, 0.48, 0.44)
		plank.material = paint
		line.mesh = plank
		line.position = Vector3(0.0, -0.01, -4.0 + 0.25 * i)
		add_child(line)
	friend.dismount(Transform3D.IDENTITY)
	var held: ArmanCamcorder = ArmanCamcorder.new()
	add_child(held)
	friend.carry_camera(held)
	await get_tree().create_timer(0.8).timeout
	friend.set_physics_process(true)
	friend.start(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 2.2), Vector3(1.6, 0.0, 4.2)]), 2.55)
	var sheet: Image = Image.create_empty(320 * 6, 360 * 2, false, Image.FORMAT_RGB8)
	for index: int in 12:
		camera.global_position = friend.global_position + Vector3(4.4, 1.1, 0.6)
		camera.look_at(friend.global_position + Vector3(0.0, 0.9, 0.0))
		await get_tree().create_timer(0.17).timeout
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		@warning_ignore("integer_division")
		sheet.blit_rect(shot, Rect2i(160, 0, 320, 360), Vector2i(320 * (index % 6), 360 * (index / 6)))
	sheet.save_png(OS.get_cmdline_user_args()[0])
	print("saved the walk")


## How far each palm is from its grip (millimetres) and how far that grip is from the shoulder, in arm's lengths.
func _measure(friend: RoadFriend) -> void:
	var pose: InteractionPose = friend.find_children("*", "InteractionPose", true, false)[0] as InteractionPose
	var skeleton: Skeleton3D = pose.get_skeleton()
	await skeleton.skeleton_updated
	var bike: Node3D = friend.get_node(NodePath(RoadFriend.BIKE_NODE if friend.is_riding else RoadFriend.WALKED_NODE)) as Node3D
	for side: int in 2:
		var grip: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_LEFT if side == RigMeasure.LEFT else RideMarkers.GRIP_RIGHT)
		var place: Vector3 = grip.global_transform * HandGrip.of(RideMarkers.BAR, side).contact
		var shown: Transform3D = RigMeasure.shown(skeleton)
		var palm: Vector3 = shown * skeleton.get_bone_global_pose(pose.rig.hand_item[side]).origin
		var shoulder: Vector3 = shown * skeleton.get_bone_global_pose(pose.rig.upper_arm[side]).origin
		print("%s side %d: off %.0f mm, reach %.2f, weight %.2f" % ["rides" if friend.is_riding else "walks", side, palm.distance_to(place) * 1000.0,
			shoulder.distance_to(place) / pose.rig.arm_length(side), pose.targets.arm_weight[side]])
