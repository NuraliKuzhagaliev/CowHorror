extends Node3D
## Every gesture of the arms in a few frames, seen by the owner and from the side: reaching to a point, taking from a
## shelf and from the ground, working at something, holding a throw ready and throwing, climbing, hiding, and the same
## reach with a torch in the right hand. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_gestures.tscn -- OUT.png CHARACTER [mate]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(320, 180)
const TIMES: Array[float] = [0.12, 0.28, 0.5]
## Name, gesture, the point in front of the body (x right, y up, -z ahead), the look's pitch, torch on.
const ROWS: Array[Array] = [
	["press", &"interact", Vector3(0.1, 1.3, -0.7), -0.2, false], ["shelf", &"take", Vector3(0.0, 1.0, -0.8), -0.5, false],
	["ground", &"take", Vector3(0.1, 0.05, -0.7), -1.0, false], ["work", &"work", Vector3(0.0, 1.0, -0.75), -0.5, false],
	["work_torch", &"work", Vector3(0.0, 1.0, -0.75), -0.5, true], ["throw", &"throw", Vector3.INF, 0.0, false],
	["climb", &"climb", Vector3(0.0, 1.2, -0.5), 0.0, false], ["hide", &"", Vector3.INF, 0.0, false],
]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = int(args[1])
	add_child(player)
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	if args.size() > 2:
		# As a teammate's copy moves: the own one keeps its chest behind the eyes.
		(animator.get(&"_driver") as InteractionDriver).is_own = false
	await get_tree().create_timer(0.8).timeout
	var eyes: Camera3D = get_viewport().get_camera_3d()
	var side: Camera3D = Camera3D.new()
	side.fov = 38.0
	add_child(side)
	side.global_position = Vector3(1.9, 1.5, -1.5)
	side.look_at(Vector3(0.0, 1.05, -0.25))
	var mark: MeshInstance3D = MeshInstance3D.new()
	mark.mesh = SphereMesh.new()
	(mark.mesh as SphereMesh).radius = 0.015
	(mark.mesh as SphereMesh).height = 0.03
	add_child(mark)
	var sheet: Image = Image.create_empty(CELL.x * TIMES.size() * 2, CELL.y * ROWS.size(), false, Image.FORMAT_RGB8)
	for row: int in ROWS.size():
		var what: Array = ROWS[row]
		player.set_pitch(float(what[3]))
		(player.get_node(^"%Flashlight") as Flashlight).set_on(bool(what[4]))
		mark.visible = (what[2] as Vector3).is_finite()
		if mark.visible:
			mark.global_position = what[2] as Vector3
		for view: int in 2:
			(eyes if view == 0 else side).make_current()
			await get_tree().create_timer(0.9).timeout
			if what[1] == &"":
				player.set_physics_process(false)
				(player.get_node(^"Sync") as PlayerSync).process_mode = Node.PROCESS_MODE_DISABLED
				animator.hiding = true
			else:
				(player.get_node(^"Sync") as PlayerSync).gesture(what[1] as StringName, what[2] as Vector3)
			var clock: float = 0.0
			for i: int in TIMES.size():
				while clock < TIMES[i]:
					await get_tree().process_frame
					clock += get_process_delta_time()
					if what[1] == &"":
						animator.update(Vector3.ZERO, false, player.global_rotation.y, 0.0, get_process_delta_time())
				await RenderingServer.frame_post_draw
				var shot: Image = get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(view * TIMES.size() + i, row) * CELL)
	sheet.save_png(args[0])
	get_tree().quit()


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
