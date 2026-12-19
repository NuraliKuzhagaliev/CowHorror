extends Node
## The end of the first location from the saddle of a real bike, ridden up to the wall: what its rider sees past the cut.
## godot --path . --resolution 960x540 res://tools/maps/bike_seam.tscn -- OUT_PREFIX

const FROM_Z: float = 92.0
const SHOTS: int = 12


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	level.story.set_physics_process(false)
	level.set_physics_process(false)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	await get_tree().create_timer(1.0).timeout
	var bike: Vehicle = level.get_node(^"Bike0") as Vehicle
	var way: PackedVector3Array = level.story.on_ground(RiversideKit.ROUTE.slice(1), false)
	var start: Vector3 = way[0]
	for point: Vector3 in way:
		if absf(point.z - FROM_Z) < absf(start.z - FROM_Z):
			start = point
	bike.return_to(start + Vector3(-2.2, 0.3, 0.0))
	# Along the bicycle path, between its kerbs.
	bike.rotation.y = 0.0
	await get_tree().create_timer(0.5).timeout
	bike.seat(player)
	await get_tree().create_timer(0.3).timeout
	Input.action_press(&"move_forward")
	for shot: int in SHOTS:
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%sb%02d_z%02d.png" % [prefix, shot, int(player.global_position.z)])
	Input.action_release(&"move_forward")
	get_tree().quit()
