extends Node
## Development tool, not shipped: pictures of the two on the bench (BenchCouple) on the real map.
##   Godot_console.exe --path . res://tools/riverside/couple_view.tscn -- OUT_FOLDER [near=1|near=dusk]
## `near`: from close by, in daylight or in the light of the game; without it what a rider sees along the path.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(960, 540)
	CutscenePlayer.enabled = false
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var couple: BenchCouple = level.get(&"couple") as BenchCouple
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.make_current()
	for tick: int in 10:
		await get_tree().physics_frame
	var heights: Array[String] = []
	for side: float in [-0.9, 0.0, 0.9]:
		for ahead: float in [-0.3, 0.3, 0.6]:
			var over: Vector3 = couple.to_global(Vector3(side, 3.0, ahead))
			var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 8.0, 1, [couple.get_rid()]))
			heights.append("%.2f" % ((hit["position"] as Vector3).y - couple.global_position.y) if not hit.is_empty() else "none")
	print("COUPLE ground under the bench, from its feet: %s" % [heights])
	var shots: Array[Array] = []
	var words: PackedStringArray = OS.get_cmdline_user_args()
	if words.has("near=1") or words.has("near=dusk"):
		if words.has("near=1"):
			var sun: DirectionalLight3D = DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-35.0, 110.0, 0.0)
			sun.light_energy = 0.9
			add_child(sun)
		for from: Vector3 in [Vector3(0.0, 1.2, 2.6), Vector3(1.7, 1.5, 1.6), Vector3(-1.7, 1.5, 1.6), Vector3(0.0, 1.9, 1.2), Vector3(0.0, 0.9, 1.1), Vector3(0.0, 1.5, -2.2)]:
			shots.append([couple.to_global(from), couple.to_global(Vector3(0.0, 0.85, 0.1)), 50.0])
	else:
		for metres: float in [40.0, 25.0, 14.0, 8.0, 3.0, -2.0]:
			var at: Vector3 = couple.global_position + Vector3(-4.2 - 0.13 * metres, 1.9, metres)
			shots.append([at, couple.global_position + Vector3.UP * 0.9, 75.0])
	for index: int in shots.size():
		camera.fov = shots[index][2]
		camera.global_position = shots[index][0]
		camera.look_at(shots[index][1])
		for frame: int in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, index])
	get_tree().quit()
