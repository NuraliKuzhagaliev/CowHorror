extends Node3D
## A hand working doors: for each kind of handle, opening and closing in a few frames, seen by the owner and from the
## side (a teammate's body). Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_doors.tscn -- OUT_PREFIX CHARACTER KIND(0 lever, 1 pull, 2 bar) [torch]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const CELL: Vector2i = Vector2i(400, 225)
## Seconds after the key at which a picture is taken.
const TIMES: Array[float] = [0.08, 0.2, 0.35, 0.5, 0.7, 1.0]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = int(args[1])
	add_child(player)
	player.global_position = Vector3(0.12, 0.05, 0.0)
	var door: Door = DOOR.instantiate() as Door
	door.handles = int(args[2]) as DoorHandle.Kind
	add_child(door)
	door.global_position = Vector3(-0.49, 0.0, -0.85)
	if door.handles == DoorHandle.Kind.BAR:
		_bars(door)
	(player.get_node(^"%Flashlight") as Flashlight).set_on(args.size() > 3)
	await get_tree().create_timer(0.8).timeout
	var eyes: Camera3D = get_viewport().get_camera_3d()
	player.set_pitch(-0.45)
	player.rotation.y = 0.0
	var side: Camera3D = Camera3D.new()
	side.fov = 40.0
	add_child(side)
	side.global_position = Vector3(2.0, 1.7, 0.1)
	side.look_at(Vector3(0.1, 1.15, -0.55))
	await get_tree().create_timer(0.8).timeout
	var handle: DoorHandle = door.find_child("HandleFront", true, false) as DoorHandle
	print("handle at ", handle.global_position, " eyes ", eyes.global_position)
	var sheet: Image = Image.create_empty(CELL.x * TIMES.size(), CELL.y * 4, false, Image.FORMAT_RGB8)
	for pass_index: int in 2:
		for view: int in 2:
			var camera: Camera3D = eyes if view == 0 else side
			camera.make_current()
			await get_tree().create_timer(0.3).timeout
			# As Interactor does it: the gesture goes to everybody, the door is asked to move.
			(player.get_node(^"Sync") as PlayerSync).gesture(&"door", handle.global_position)
			door.call("_on_interacted", player)
			var clock: float = 0.0
			for i: int in TIMES.size():
				while clock < TIMES[i]:
					await get_tree().process_frame
					clock += get_process_delta_time()
				await RenderingServer.frame_post_draw
				var shot: Image = get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, (pass_index * 2 + view) * CELL.y))
			await get_tree().create_timer(0.6).timeout
			if view == 0:
				# The same again for the other camera: back to where it was.
				door.call("_on_interacted", player)
				await get_tree().create_timer(1.6).timeout
	sheet.save_png(args[0] + ".png")
	get_tree().quit()


## A cage leaf instead of the plank: upright bars where the hand takes one.
func _bars(door: Door) -> void:
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	for node: Node in panel.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).hide()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 8:
		DoorHandle.add_bar(tool, Vector3(-0.49 + 0.14 * i, -1.0, 0.0), Vector3(-0.49 + 0.14 * i, 1.0, 0.0), DoorHandle.BAR_RADIUS)
	tool.generate_normals()
	var bars: MeshInstance3D = MeshInstance3D.new()
	bars.mesh = tool.commit()
	panel.add_child(bars)


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.25, 0.3, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	sun.light_energy = 0.7
	add_child(sun)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
