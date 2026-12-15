extends Node3D
## Visual test stage for the interaction layer (not shipped). Reads a JSON list of shots, builds a rider
## on a bike or in a car (or a standing body doing something), runs the real CharacterAnimator for some
## frames and saves a PNG per shot. Run in a real window:
##   godot --path . res://tools/anim/stage.tscn -- --shots=res://tools/anim/shots_bike.json --out=C:/.../dir
## Shot keys: name, who (0..3), mode ("bike"|"car"|"stand"), seat, cam, speed, yaw_rate, phase, pitch, xray, own,
## frames, action ("carry"|"hold"|"light"|"throw"|"pickup"|"interact"|"climb"|"crouch"), point.

const DT: float = 1.0 / 60.0
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")

var _out: String = "user://stage"
var _camera: Camera3D
var _vehicle: Vehicle
var _player: Player
var _shot: Dictionary = {}
var _focus: Node3D
var _yaw: float = 0.0
var _extra: Array[Node] = []


func _ready() -> void:
	var shots_path: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_path = arg.trim_prefix("--shots=")
		elif arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	_build_world()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(shots_path))
	if not parsed is Array:
		push_error("stage: bad shots file %s" % shots_path)
		get_tree().quit(1)
		return
	for shot: Variant in parsed as Array:
		await _run_shot(shot as Dictionary)
	get_tree().quit()


func _build_world() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.55, 0.62, 0.7)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	var holder: WorldEnvironment = WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	floor_mesh.mesh = plane
	var floor_material: StandardMaterial3D = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.32, 0.34, 0.3)
	floor_mesh.material_override = floor_material
	add_child(floor_mesh)
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = 40.0
	add_child(_camera)


func _run_shot(shot: Dictionary) -> void:
	_shot = shot
	_clear()
	_yaw = 0.0
	var mode: String = str(shot.get("mode", "bike"))
	var who: int = int(shot.get("who", 0))
	var owner_view: bool = bool(shot.get("own", false))
	if mode == "bike" or mode == "car":
		_vehicle = Vehicle.create(Vehicle.Kind.BIKE if mode == "bike" else Vehicle.Kind.CAR)
		_vehicle.name = "StageVehicle"
		add_child(_vehicle)
		_vehicle.set_physics_process(false)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.character = who
	_player.name = "Own" if owner_view else "2"
	add_child(_player)
	_player.global_position = Vector3(0.0, 0.0, 0.0)
	(_player.get_node(^"%NameTag") as Label3D).visible = false
	_player.set_physics_process(false)
	var sync: PlayerSync = _player.get_node(^"Sync") as PlayerSync
	sync.set_physics_process(false)
	if _vehicle != null:
		var seat: int = int(shot.get("seat", 0))
		_vehicle.occupants.fill(0)
		_vehicle.occupants[seat] = 1 if owner_view else 2
		if owner_view:
			_player.board(_vehicle, seat)
	_focus = _vehicle if _vehicle != null else _player
	if str(shot.get("action", "")) == "climb":
		var ledge: MeshInstance3D = MeshInstance3D.new()
		var ledge_box: BoxMesh = BoxMesh.new()
		ledge_box.size = Vector3(3.0, LEDGE_HEIGHT, 1.6)
		ledge.mesh = ledge_box
		ledge.position = Vector3(0.0, LEDGE_HEIGHT * 0.5, -1.55)
		add_child(ledge)
		_extra.append(ledge)
	if str(shot.get("action", "")) in ["pickup", "interact"]:
		var marker: MeshInstance3D = MeshInstance3D.new()
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.06
		ball.height = 0.12
		marker.mesh = ball
		if shot.has("point"):
			var local: Array = shot["point"] as Array
			marker.position = Vector3(float(local[0]), float(local[1]), float(local[2]))
		add_child(marker)
		_extra.append(marker)
	if _vehicle != null and shot.has("xray"):
		_xray(_vehicle, float(shot["xray"]))
	var frames: int = int(shot.get("frames", 40)) * 2
	var speed: float = float(shot.get("speed", 0.0))
	var yaw_rate: float = float(shot.get("yaw_rate", 0.0))
	if shot.has("hold_frames"):
		pass
	for frame: int in frames:
		_step(speed, yaw_rate, frame)
		await get_tree().physics_frame
	_aim_camera(str(shot.get("cam", "side")))
	await get_tree().physics_frame
	_step(speed, yaw_rate, frames)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [_out, str(shot["name"])])
	print("stage saved ", shot["name"])
	sync = null


func _step(speed: float, yaw_rate: float, frame: int) -> void:
	var animator: CharacterAnimator = _player.get_node(^"%Animator") as CharacterAnimator
	var velocity: Vector3 = Vector3.ZERO
	var boarded: bool = true
	if _vehicle != null and _shot.has("mount_at"):
		boarded = frame >= int(_shot["mount_at"])
	if _vehicle != null:
		animator.ride = _vehicle if boarded else null
		animator.ride_seat = int(_shot.get("seat", 0))
		animator.seated = boarded
		_yaw += yaw_rate * DT
		_vehicle.rotation.y = _yaw
		var forward: Vector3 = -_vehicle.global_basis.z
		_vehicle.global_position += forward * speed * DT
		_vehicle.speed = speed
		velocity = forward * speed
		if _shot.has("phase"):
			animator.set_crank_phase(float(_shot["phase"]))
		_player.global_transform = _vehicle.seat_transform(int(_shot.get("seat", 0)))
		if not boarded:
			_player.global_position = _vehicle.global_position + _vehicle.global_basis.x * 1.1
		_player.rotation.y = _yaw
		if bool(_shot.get("own", false)):
			_player.set_pitch(float(_shot.get("pitch", 0.0)))
	else:
		_player.rotation.y = 0.0
		_apply_action(animator, frame)
	if not bool(_shot.get("own", false)):
		animator.update(velocity, str(_shot.get("action", "")) == "crouch", _player.rotation.y, float(_shot.get("pitch", 0.0)), DT)
	else:
		animator.update(velocity, false, _player.rotation.y, _player.get_pitch(), DT)


const GESTURE_FRAME: int = 12
const LEDGE_HEIGHT: float = 1.0


func _apply_action(animator: CharacterAnimator, frame: int) -> void:
	var action: String = str(_shot.get("action", ""))
	match action:
		"carry":
			animator.carrying = true
		"hold":
			pass  # Held items are real WorldItems in the palm now (HeldHands): no pose without an item.
		"light":
			animator.light_on = true
		"hide":
			animator.hiding = true
		"throw", "interact", "pickup":
			if frame == GESTURE_FRAME:
				var point: Vector3 = Vector3.INF
				if _shot.has("point"):
					var local: Array = _shot["point"] as Array
					point = _player.global_transform * Vector3(float(local[0]), float(local[1]), float(local[2]))
				animator.gesture(&"throw" if action == "throw" else &"interact", point)
		"climb":
			_climb(animator, frame)


func _climb(animator: CharacterAnimator, frame: int) -> void:
	var landing: Vector3 = Vector3(0.0, LEDGE_HEIGHT + 0.05, -0.75)
	if frame == GESTURE_FRAME:
		animator.gesture(&"climb", landing)
	var t: float = float(frame - GESTURE_FRAME) * DT
	if t > 0.0:
		var up: float = clampf(t / 0.45, 0.0, 1.0)
		var over: float = clampf((t - 0.45) / 0.25, 0.0, 1.0)
		_player.global_position = Vector3(0.0, (LEDGE_HEIGHT + 0.05) * up, landing.z * over)


func _aim_camera(cam: String) -> void:
	var center: Vector3 = _focus.global_position + Vector3(0.0, 0.9, 0.0)
	var basis: Basis = Basis(Vector3.UP, _yaw)
	var offset: Vector3
	var own: bool = bool(_shot.get("own", false))
	if own:
		_player.get_node(^"%Camera").set("current", true)
		return
	match cam:
		"side":
			offset = Vector3(3.2, 0.2, 0.0)
		"front34":
			offset = Vector3(2.2, 0.4, -2.4)
		"back":
			offset = Vector3(0.3, 0.5, 3.2)
		"back34":
			offset = Vector3(-2.0, 0.5, 2.6)
		"top":
			offset = Vector3(0.0, 3.5, 0.6)
		"front":
			offset = Vector3(0.0, 0.3, -3.2)
		"car_side":
			offset = Vector3(5.5, 1.0, 0.2)
		"car_top":
			offset = Vector3(0.0, 6.0, 0.5)
		"close_side":
			offset = Vector3(2.0, 0.3, 0.0)
		"close_front34":
			offset = Vector3(1.5, 0.3, -1.7)
		_:
			offset = Vector3(3.0, 0.5, 3.0)
	if _vehicle == null:
		offset *= 1.1
	var scale_by: float = float(_shot.get("zoom", 1.0))
	_camera.current = true
	if _shot.has("ortho"):
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = float(_shot["ortho"])
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.global_position = center + basis * offset * scale_by
	_camera.look_at(center + basis * Vector3(0.0, float(_shot.get("look_y", 0.0)), 0.0))


func _xray(root: Node, alpha: float) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.get_parent() is Skeleton3D:
			continue
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(0.7, 0.75, 0.9, alpha)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = material


func _clear() -> void:
	for node: Node in _extra:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_extra.clear()
	for node: Node in [_vehicle, _player]:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_vehicle = null
	_player = null
