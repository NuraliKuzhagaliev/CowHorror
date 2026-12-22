extends Node
## Pictures of the farmer of chapter 2 as he was, starved, and on all fours, with the key at his belt.
## godot --path . --resolution 960x540 res://tools/maps/gaunt_view.tscn -- OUT_PREFIX

const POSES: Array[String] = ["full", "gaunt", "gaunt_run", "crawl", "crawl_run"]
const SPEEDS: Array[float] = [1.8, 1.8, 6.0, 2.2, 2.7]
## Under his feet the ground goes by: he stays before the camera.
const VIEWS: Dictionary[String, Vector3] = {"side": Vector3(3.8, 1.5, 0.0), "front": Vector3(1.0, 0.7, -3.4), "back": Vector3(1.6, 1.9, 3.2)}


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var stage: Node3D = Node3D.new()
	add_child(stage)
	Graybox.box(stage, Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0), Color(0.35, 0.33, 0.3))
	# The roof of a crawl: 1.1 m, drawn as a rod on the far side.
	Graybox.box(stage, Vector3(0.03, 0.03, 4.0), Vector3(-0.55, 1.115, 0.0), Color(0.8, 0.2, 0.1))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.9, 0.0)
	stage.add_child(sun)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.6, 0.6, 0.7)
	stage.add_child(air)
	var rig: GiantRig = FarmsteadFarmer.dress(stage)
	var ring: Node3D = PsxMaterial.spawn(BeltKey.RING, BeltKey.RING_SCALE)
	stage.add_child(ring)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 50.0
	stage.add_child(camera)
	camera.make_current()
	for index: int in POSES.size():
		rig.set_gaunt(index > 0)
		rig.on_all_fours = index >= 3
		for tick: int in 75:
			rig.drive(1.0 / 60.0, SPEEDS[index], 1.1 if index >= 3 else INF)
			await get_tree().process_frame
		for view: String in VIEWS:
			var at: Vector3 = rig.hips()
			ring.position = at + BeltKey.back_for(rig.crawl())
			camera.look_at_from_position(VIEWS[view], Vector3(0.0, 0.5 if index >= 3 else 1.5, 0.0))
			await _shot("%s%s_%s" % [prefix, POSES[index], view])
		print(POSES[index], " top ", snappedf(rig.top_height(0.0), 0.01), " hips ", rig.hips())
	get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + ".png")
