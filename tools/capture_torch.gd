extends Node
## The torch in the hand, per character: the owner's own view (level and down) and a close look from the side.
## godot --path . --resolution 960x540 res://tools/capture_torch.tscn -- OUT_PREFIX

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.25, 0.3, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	add_child(sky)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child(floor_body)
	var side: Camera3D = Camera3D.new()
	side.fov = 35.0
	add_child(side)
	for character: int in PlayerRegistry.CHARACTERS.size():
		var player: Player = PLAYER.instantiate() as Player
		player.name = "1"
		player.character = character
		add_child(player)
		await _wait(0.5)
		(player.get_node(^"%Flashlight") as Flashlight).set_on(true)
		for pitch: float in [0.0, -0.6]:
			player.set("_pitch", pitch)
			await _wait(1.5)
			await _shot("%d_own%d" % [character, int(absf(pitch) * 10.0)])
		var own: Camera3D = get_viewport().get_camera_3d()
		player.set("_pitch", 0.0)
		await _wait(1.0)
		var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
		var pose: InteractionPose = animator.pose_modifier()
		var palm: Vector3 = pose.get_skeleton().global_transform * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
		var torch: Node3D = animator.find_child("HandTorch", true, false) as Node3D
		print("CHAR ", character, " hands ", pose.rig.has_hands(), " torch ", torch.global_position, " palm ", palm,
			" apart ", torch.global_position.distance_to(palm))
		side.global_position = torch.global_position + Vector3(0.75, 0.25, -0.15)
		side.look_at(torch.global_position)
		side.make_current()
		side.reset_physics_interpolation()
		await _wait(0.3)
		await _shot("%d_side" % character)
		own.make_current()
		player.free()
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%sc%s.png" % [_prefix, name_of])
