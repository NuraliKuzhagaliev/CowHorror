extends Node3D
## Capture helper (not shipped): the local player rides a bike on flat ground while the camera is logged every
## rendered frame, to measure how much the first-person view shakes. Run in a window with a fixed frame rate
## above the 60 Hz physics rate, so that physics interpolation is exercised:
##   godot --path . res://tools/capture_bike_cam.tscn --fixed-fps 144 -- OUT_DIR
## Extra words after OUT_DIR: `bumpy` (a gently rolling trimesh road instead of a flat box), `nobob`.
## Writes OUT_DIR/cam.csv (one row per rendered frame) and OUT_DIR/strip_*.png (consecutive frames while cruising).

const SEAT_AT: float = 0.5
const THROTTLE_FROM: float = 1.0
const STEER_FROM: float = 7.0
const STEER_TO: float = 8.0
const END_AT: float = 9.0
## Consecutive frames saved while cruising straight.
const STRIP_FROM: float = 6.0
const STRIP_FRAMES: int = 8

var _out: String = ""
var _time: float = 0.0
var _frame: int = 0
var _rows: PackedStringArray = PackedStringArray()
var _player: Player
var _bike: Vehicle
var _camera: Camera3D
var _strip_left: int = STRIP_FRAMES


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://bike_cam"
	DirAccess.make_dir_recursive_absolute(_out)
	# Measure with a new player's defaults, whatever this machine saved (not written back).
	Settings.head_bob = not args.has("nobob")
	Settings.camera_shake = 1.0
	_build_world(args.has("bumpy"))
	_bike = Vehicle.create(Vehicle.Kind.BIKE)
	_bike.name = "Bike"
	add_child(_bike)
	_bike.global_position = Vector3(0.0, 0.3, 0.0)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	add_child(_player)
	_player.global_position = Vector3(1.4, 0.3, 0.0)
	_camera = _player.get_node(^"%Camera") as Camera3D
	_rows.append("frame,time,cam_x,cam_y,cam_z,cam_yaw,bike_x,bike_y,bike_z,speed,riding")
	RenderingServer.frame_pre_draw.connect(_log_frame)


func _process(delta: float) -> void:
	_time += delta
	if _time >= SEAT_AT and _player.vehicle == null and _bike.occupants[0] == 0:
		_bike._on_interacted(_player)
	if _time >= THROTTLE_FROM:
		Input.action_press(&"move_forward")
	if _time >= STEER_FROM and _time < STEER_TO:
		Input.action_press(&"move_right", 0.5)
	else:
		Input.action_release(&"move_right")
	if _time >= END_AT:
		Input.action_release(&"move_forward")
		var file: FileAccess = FileAccess.open(_out.path_join("cam.csv"), FileAccess.WRITE)
		file.store_string("\n".join(_rows))
		file.close()
		get_tree().quit()


## Called right before the frame is drawn: the camera transform here is exactly what this frame shows.
func _log_frame() -> void:
	_frame += 1
	var cam: Vector3 = _camera.global_position
	var bike: Vector3 = _bike.get_global_transform_interpolated().origin
	_rows.append("%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.4f,%d" % [
		_frame, _time, cam.x, cam.y, cam.z, _camera.global_rotation.y, bike.x, bike.y, bike.z, _bike.speed,
		1 if _player.vehicle != null else 0])
	if _time >= STRIP_FROM and _strip_left > 0:
		if _strip_left == STRIP_FRAMES:
			var animator: CharacterAnimator = _player.get_node(^"%Animator") as CharacterAnimator
			print("capture: head_bob=%s camera_shake=%.2f eye_weight=%.2f" % [Settings.head_bob, Settings.camera_shake, animator.eye_weight()])
		_strip_left -= 1
		_save_strip_frame.call_deferred(STRIP_FRAMES - _strip_left)


func _save_strip_frame(index: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("strip_%02d.png" % index))


## Flat ground with a checker so that motion is visible, a row of posts along the road and plain light.
func _build_world(bumpy: bool) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.55, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	add_child(env)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 400.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, -180.0)
	ground.add_child(shape)
	add_child(ground)
	if bumpy:
		var rolling: ArrayMesh = _rolling_road()
		shape.shape = rolling.create_trimesh_shape()
		shape.position = Vector3.ZERO
		var road: MeshInstance3D = MeshInstance3D.new()
		road.mesh = rolling
		add_child(road)
	var checker: Image = Image.create(8, 8, false, Image.FORMAT_RGB8)
	for y: int in 8:
		for x: int in 8:
			checker.set_pixel(x, y, Color(0.35, 0.33, 0.3) if (x + y) % 2 == 0 else Color(0.55, 0.52, 0.45))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(checker)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_scale = Vector3(40.0, 200.0, 1.0)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(80.0, 400.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = material
	floor_mesh.position = Vector3(0.0, 0.0, -180.0)
	add_child(floor_mesh)
	for index: int in 40:
		var post: MeshInstance3D = MeshInstance3D.new()
		var post_box: BoxMesh = BoxMesh.new()
		post_box.size = Vector3(0.15, 1.5, 0.15)
		post.mesh = post_box
		post.position = Vector3(-3.0 if index % 2 == 0 else 3.0, 0.75, -10.0 * float(index))
		add_child(post)


## A 30 m wide, 380 m long road of 0.5 m triangles whose height rolls by a few centimetres, like packed dirt.
func _rolling_road() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = 0.5
	for zi: int in 760:
		for xi: int in 60:
			var x0: float = -15.0 + float(xi) * step
			var z0: float = 10.0 - float(zi) * step
			var corners: Array[Vector3] = [
				_road_point(x0, z0), _road_point(x0 + step, z0), _road_point(x0 + step, z0 - step), _road_point(x0, z0 - step)]
			for index: int in [0, 2, 1, 0, 3, 2]:
				tool.add_vertex(corners[index])
	tool.generate_normals()
	return tool.commit()


func _road_point(x: float, z: float) -> Vector3:
	var height: float = 0.04 * sin(z * TAU / 3.1) + 0.025 * sin(z * TAU / 1.3 + x * 0.9) + 0.015 * sin(x * 2.3 + z * 0.4)
	return Vector3(x, 0.05 + height, z)
