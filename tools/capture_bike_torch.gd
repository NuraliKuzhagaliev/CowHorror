extends Node3D
## A rider at night with the torch in one hand and the bike's headlamp: the owner's view (ahead, down at the bars, to the
## side and, last, back), then from outside. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_bike_torch.tscn -- OUT.png [character]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(640, 360)
const COLUMNS: int = 3


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var sky: Environment = _build_stage()
	var ride: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child(ride)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = int(args[1]) if args.size() > 1 else 2
	add_child(player)
	ride.occupants[0] = 1
	player.board(ride, 0)
	var torch: Flashlight = player.get_node(^"%Flashlight") as Flashlight
	var sheet: Image = Image.create_empty(CELL.x * COLUMNS, CELL.y * 3, false, Image.FORMAT_RGB8)
	torch.set_on(false)
	await get_tree().create_timer(1.2).timeout
	_put(sheet, await _shot(), 0)
	torch.set_on(true)
	await get_tree().create_timer(1.2).timeout
	_put(sheet, await _shot(), 1)
	_report(player)
	player.set_pitch(-0.55)
	await get_tree().create_timer(0.4).timeout
	_put(sheet, await _shot(), 2)
	player.set_pitch(-0.1)
	player.set(&"_ride_look", 1.2)
	await get_tree().create_timer(0.6).timeout
	_put(sheet, await _shot(), 3)
	player.set(&"_ride_look", -2.2)
	await get_tree().create_timer(0.6).timeout
	_put(sheet, await _shot(), 8)
	player.set(&"_ride_look", 0.0)
	await get_tree().create_timer(0.6).timeout
	var camera: Camera3D = Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	camera.make_current()
	sky.ambient_light_energy = 0.5
	var spots: Array[Vector3] = [Vector3(1.9, 1.3, -1.5), Vector3(-1.9, 1.2, -1.2), Vector3(1.6, 1.5, 1.6), Vector3(0.5, 1.0, -1.35)]
	for i: int in spots.size():
		camera.position = spots[i]
		camera.look_at(Vector3(0.0, 1.0, -0.1) if i < 3 else Vector3(0.0, 0.8, -0.55))
		_put(sheet, await _shot(), 4 + i)
	sheet.save_png(args[0])
	get_tree().quit()


func _put(sheet: Image, shot: Image, index: int) -> void:
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(index % COLUMNS, index / COLUMNS) * CELL)


func _shot() -> Image:
	await get_tree().create_timer(0.15).timeout
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _build_stage() -> Environment:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.03, 0.035, 0.05)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.6, 0.65, 0.8)
	sky.environment.ambient_light_energy = 0.12
	sky.environment.volumetric_fog_enabled = true
	sky.environment.volumetric_fog_density = 0.035
	add_child(sky)
	Graybox.visual(self, Vector3(60.0, 0.1, 60.0), Vector3(0.0, -0.05, 0.0), Color(0.3, 0.27, 0.2))
	Graybox.visual(self, Vector3(1.0, 2.4, 1.0), Vector3(2.0, 1.2, -9.0), Color(0.4, 0.4, 0.35))
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
	return sky.environment


## Where the torch hand should be and is, from the eyes (metres), and how far the shoulder is from there.
func _report(player: Player) -> void:
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	var pose: InteractionPose = animator.pose_modifier()
	var eyes: Transform3D = player.view_transform()
	var shown: Transform3D = RigMeasure.shown(pose.get_skeleton())
	var palm: Vector3 = shown * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
	print("gd: tuck ", animator.tuck, " wanted ", eyes.affine_inverse() * pose.hands.target[RigMeasure.RIGHT], " is ", eyes.affine_inverse() * palm, " eyes ", eyes.origin)
