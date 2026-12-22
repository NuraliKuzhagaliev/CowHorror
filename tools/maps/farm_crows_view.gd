extends Node
## The crows on the slaughterhouse roof as a player sees them: asleep, in the beam, flying off.
## godot --path . --fixed-fps 30 res://tools/maps/farm_crows_view.tscn -- OUT_FOLDER


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 720)
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	await get_tree().process_frame
	var crows: FarmCrows = level.find_child("RoofCrows", true, false) as FarmCrows
	var at: Vector3 = crows.middle()
	var eyes: Vector3 = _open_side(level, at)
	print("CROWS at %s, seen from %s" % [at, eyes])
	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	camera.look_at_from_position(eyes, at)
	await _shoot("%s/0_asleep.png" % out, 20)
	camera.fov = 25.0
	await _shoot("%s/1_asleep_near.png" % out, 4)
	var torch: SpotLight3D = SpotLight3D.new()
	torch.spot_range = 26.0
	torch.spot_angle = 22.0
	torch.light_energy = 6.0
	camera.add_child(torch)
	await _shoot("%s/2_in_the_beam.png" % out, 4)
	camera.fov = 50.0
	crows._apply_up(true, false)
	for step: int in 5:
		await _shoot("%s/%d_flying.png" % [out, 3 + step], 9)
	get_tree().quit()


## Eleven metres away on the side the roof does not hide.
func _open_side(level: Node3D, at: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	for turn: int in 12:
		var from: Vector3 = Vector3(at.x, 1.7, at.z) + Vector3.BACK.rotated(Vector3.UP, TAU * turn / 12.0) * 11.0
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * 0.25, 1)).is_empty():
			return from
	return Vector3(at.x, at.y + 3.0, at.z + 8.0)


func _shoot(path: String, frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
