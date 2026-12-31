extends Node
## Cuts the friends out for the picture under the bridge (tools/make_team_photo.py puts them into its light): each of them alone before
## nothing, as the lens saw them, and the one more. Not shipped.
##   godot --path . --resolution 640x480 res://tools/capture_team_photo.tscn -- OUT_FOLDER

const SIZE: Vector2i = Vector2i(200, 260)
## Everybody 230 pixels for 1.9 metres.
const HIGH: float = 2.15


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var view: SubViewport = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.0, 0.0, 0.0, 0.0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.9, 0.75, 0.7)
	air.ambient_light_energy = 0.5
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	view.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.35, 0.5, 0.0)
	sun.light_energy = 1.1
	view.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = HIGH
	camera.position = Vector3(0.0, HIGH * 0.5 - 0.05, 4.0)
	view.add_child(camera)
	camera.make_current()
	for index: int in 6:
		var body: Node3D
		if index == 5:
			body = Stranger.create(false)
			body.scale = Vector3.ONE * 0.9
			body.rotation.y = 0.0
		else:
			body = (Player.BODY_MODELS[index] if index < 4 else ArmanNpc.MODEL).instantiate() as Node3D
			var is_human: bool = HumanRig.is_human(body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
			if is_human:
				HumanRig.prepare(body)
			body.rotation.y = (0.0 if is_human else PI) + [0.2, -0.15, 0.1, -0.3, 0.25][index]
		view.add_child(body)
		if index < 5:
			PsxMaterial.apply_to(body)
			HeroLook.dress(body)
			var players: Array[Node] = body.find_children("*", "AnimationPlayer", true, false)
			if not players.is_empty() and (players[0] as AnimationPlayer).has_animation(&"idle"):
				(players[0] as AnimationPlayer).play(&"talk" if index in [1, 4] and (players[0] as AnimationPlayer).has_animation(&"talk") else &"idle")
				(players[0] as AnimationPlayer).seek(0.7 * index, true)
				(players[0] as AnimationPlayer).pause()
		for frame: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/cut_%d.png" % [out, index])
		body.free()
	get_tree().quit()
