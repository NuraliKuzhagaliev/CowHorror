extends Node3D
## Capture helper for the character audit (not shipped). Spawns the real Player scene twice, the viewer's own body
## (peer 1) and a teammate as everyone else sees it (peer 2), drives both through the same states and saves, for each
## state, the own first-person picture and a third-person picture of the teammate taken in the same frame.
## `godot --path . res://tools/capture_character_audit.tscn -- OUT_DIR CHARACTER [STATE]`

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")
const SETTLE_FRAMES: int = 50
## Seconds after a gesture starts at which it is photographed (the throw just past its release, the hand at the button).
const GESTURE_SHOT: Dictionary[StringName, float] = {&"throw": 0.2, &"interact": 0.35}

## name, forward speed (m/s), crouch, flashlight, item, pitch (degrees), gesture, third-person camera side, a bike
## (turning at "turn" rad/s), a burst of more pictures every few frames (the rhythm of a run).
const STATES: Array[Dictionary] = [
	{"name": "01_stand"},
	{"name": "02_walk", "speed": 3.74},
	{"name": "03_run", "speed": 5.2},
	{"name": "04_crouch", "crouch": true, "speed": 1.4},
	{"name": "05_look_down", "pitch": -60.0},
	{"name": "06_flashlight", "light": true},
	{"name": "07_flashlight_up", "light": true, "pitch": 30.0},
	{"name": "08_bottle", "item": "bottle"},
	{"name": "09_bottle_walk", "item": "bottle", "speed": 3.74},
	{"name": "10_shotgun", "item": "shotgun"},
	{"name": "11_camcorder", "item": "camcorder"},
	{"name": "12_canister", "item": "canister"},
	{"name": "13_walkie_light", "item": "walkie_talkie", "light": true},
	{"name": "14_throw_windup", "item": "bottle", "gesture": &"throw", "pitch": 20.0},
	{"name": "15_interact", "gesture": &"interact"},
	{"name": "16_side_flashlight", "light": true, "side": true},
	{"name": "17_step", "step": true},
	{"name": "18_throw_ready", "item": "bottle", "ready": true},
	{"name": "19_matches", "item": "matches"},
	{"name": "20_phone", "item": "phone"},
	{"name": "21_walkie", "item": "walkie_talkie"},
	{"name": "22_flashlight_item", "item": "flashlight"},
	{"name": "23_note", "item": "note"},
	{"name": "24_car_keys", "item": "car_keys"},
	{"name": "25_battery", "item": "battery"},
	{"name": "26_wrench", "item": "wrench"},
	{"name": "27_run_burst", "speed": 5.2, "burst": 6},
	{"name": "28_run_down_burst", "speed": 5.2, "pitch": -45.0, "burst": 6},
	{"name": "29_bike", "bike": true, "pitch": -20.0},
	{"name": "30_bike_left", "bike": true, "turn": 1.2, "pitch": -20.0},
	{"name": "31_bike_right", "bike": true, "turn": -1.2, "pitch": -20.0},
	{"name": "32_bike_side", "bike": true, "side": true},
	{"name": "33_run_bottle_burst", "item": "bottle", "speed": 5.2, "burst": 6},
	{"name": "34_run_bottle_down_burst", "item": "bottle", "speed": 5.2, "pitch": -45.0, "burst": 6},
	{"name": "35_crouch_bottle_burst", "item": "bottle", "crouch": true, "speed": 1.4, "pitch": -25.0, "burst": 3},
	{"name": "36_walk_light_burst", "light": true, "speed": 3.74, "burst": 3},
	{"name": "37_bike_look_down", "bike": true, "pitch": -50.0},
	{"name": "38_bike_down_left", "bike": true, "turn": 1.2, "pitch": -50.0},
	# Bodies touching: a still cow 0.5 m and 1 m in front (her flank, centre distance), walking into her head-on,
	# walking into a standing teammate, and a teammate put half inside the own body.
	{"name": "40_cow_flank_05", "cow": Vector3(0.0, 0.0, -0.5), "cow_yaw": 90.0, "view_own": true},
	{"name": "41_cow_flank_10", "cow": Vector3(0.0, 0.0, -1.0), "cow_yaw": 90.0, "view_own": true},
	{"name": "42_walk_into_cow", "cow": Vector3(0.0, 0.0, -3.5), "speed": 3.74, "view_own": true, "settle": 150},
	{"name": "43_walk_into_player", "other_at": Vector3(0.0, 0.0, -2.5), "still_other": true, "speed": 3.74, "view_own": true, "settle": 150},
	{"name": "44_side_by_side", "other_at": Vector3(0.35, 0.0, -0.1), "still_other": true, "view_own": true},
]
## Frames between the pictures of a burst.
const BURST_FRAMES: int = 4

var _out: String = ""
var _character: int = 0
var _own: Player
var _other: Player
var _side_view: SubViewport
var _side_camera: Camera3D
var _items: Array[WorldItem] = []
var _state: int = 0
var _frame: int = 0
var _only: String = ""
var _remote_position: Vector3 = Vector3.ZERO
var _gesture_started: int = -1
var _step: StaticBody3D
var _marks: Array[Node3D] = []
var _bikes: Array[Vehicle] = []
var _burst_left: int = 0
var _burst_index: int = 0
var _cow: Zorka


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "res://captures/audit"
	_character = int(args[1]) if args.size() > 1 else 0
	_only = args[2] if args.size() > 2 else ""
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.crouch_toggle = false
	_build_stage()
	_own = _spawn(1, Vector3.ZERO)
	_other = _spawn(2, Vector3(3.0, 0.0, 0.0))
	_side_view = SubViewport.new()
	_side_view.size = Vector2i(640, 720)
	_side_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_side_view)
	_side_camera = Camera3D.new()
	_side_camera.fov = 45.0
	_side_view.add_child(_side_camera)
	if _only != "":
		while _state < STATES.size() and String(STATES[_state]["name"]) != _only:
			_state += 1
	_begin_state()


func _build_stage() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.26)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	mesh.mesh = plane
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.33, 0.3)
	mesh.material_override = material
	floor_body.add_child(mesh)
	add_child(floor_body)
	# A grid of posts so movement and scale read in the pictures.
	for i: int in 40:
		var post: MeshInstance3D = MeshInstance3D.new()
		var post_mesh: BoxMesh = BoxMesh.new()
		post_mesh.size = Vector3(0.1, 1.0, 0.1)
		post.mesh = post_mesh
		post.position = Vector3(-2.0 + (i % 2) * 7.0, 0.5, -float(i / 2) * 2.0)
		add_child(post)


func _spawn(peer: int, at: Vector3) -> Player:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = str(peer)
	player.character = _character
	add_child(player)
	player.global_position = at
	return player


func _begin_state() -> void:
	_frame = 0
	_gesture_started = -1
	if _step != null:
		_step.free()
		_step = null
	if _cow != null:
		_cow.free()
		_cow = null
	for mark: Node3D in _marks:
		mark.free()
	_marks.clear()
	if _own.vehicle != null:
		_own.leave_vehicle(Vector3.ZERO)
	for bike: Vehicle in _bikes:
		bike.free()
	_bikes.clear()
	for item: WorldItem in _items:
		# Out of the hands at once, so the next item lands in the selected slot.
		remove_child(item)
		item.free()
	_items.clear()
	for action: StringName in [&"move_forward", &"sprint", &"crouch"]:
		Input.action_release(action)
	if _state >= STATES.size():
		get_tree().quit()
		return
	var s: Dictionary = STATES[_state]
	_own.global_position = Vector3.ZERO
	_own.rotation = Vector3.ZERO
	_own.velocity = Vector3.ZERO
	_own.reset_physics_interpolation()
	_remote_position = s.get("other_at", Vector3(3.0, 0.0, 0.0)) as Vector3
	(_other.get_node(^"Sync") as PlayerSync).set(&"_interpolator", NetInterpolator.new())
	_other.global_position = _remote_position
	(_own.get_node(^"%Animator") as CharacterAnimator).face(0.0)
	(_other.get_node(^"%Animator") as CharacterAnimator).face(0.0)
	var pitch: float = deg_to_rad(float(s.get("pitch", 0.0)))
	_own.set_pitch(pitch)
	var sync: PlayerSync = _other.get_node(^"Sync") as PlayerSync
	sync.net_pitch = pitch
	sync.net_crouched = bool(s.get("crouch", false))
	sync.net_flashlight = bool(s.get("light", false))
	(_own.get_node(^"%Flashlight") as Flashlight).set_on(bool(s.get("light", false)))
	if float(s.get("speed", 0.0)) > 0.0:
		Input.action_press(&"move_forward")
	if float(s.get("speed", 0.0)) > 4.0:
		Input.action_press(&"sprint")
	if bool(s.get("crouch", false)):
		Input.action_press(&"crouch")
	if bool(s.get("step", false)):
		_step = _box(Vector3(3.25, 0.09, -0.05), Vector3(0.4, 0.18, 0.7))
	if bool(s.get("bike", false)):
		_seat_on_bikes()
	if s.has("cow"):
		# A still cow: placed, then not thinking (no chase, no catch), so only the bodies' own rules act.
		_cow = Zorka.new()
		_cow.position = s["cow"] as Vector3
		_cow.rotation.y = deg_to_rad(float(s.get("cow_yaw", 0.0)))
		add_child(_cow)
		_cow.process_mode = Node.PROCESS_MODE_DISABLED
	(_own.get_node(^"Sync") as PlayerSync).net_throw_ready = bool(s.get("ready", false))
	(_other.get_node(^"Sync") as PlayerSync).net_throw_ready = bool(s.get("ready", false))
	var item_name: String = String(s.get("item", ""))
	if item_name != "":
		for peer: int in [1, 2]:
			var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
			item.data = load("res://game/items/data/%s.tres" % item_name) as ItemData
			item.name = "Item%d" % peer
			add_child(item)
			item.global_position = Vector3(0.0, -5.0, 10.0 + peer)
			item._apply_held(peer)
			_items.append(item)


## A bike under each body: the own player boards it, the teammate is seated on the other (as the host would).
func _seat_on_bikes() -> void:
	for peer: int in [1, 2]:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % peer
		add_child(bike)
		bike.global_position = Vector3.ZERO if peer == 1 else _remote_position
		bike.occupants[0] = peer
		_bikes.append(bike)
	_own.board(_bikes[0], 0)


func _physics_process(delta: float) -> void:
	if _state >= STATES.size():
		return
	var s: Dictionary = STATES[_state]
	if not _bikes.is_empty():
		for bike: Vehicle in _bikes:
			bike.rotation.y += float(s.get("turn", 0.0)) * delta
		var seat: Transform3D = _bikes[1].seat_transform(0)
		var held: NetInterpolator = (_other.get_node(^"Sync") as PlayerSync).get(&"_interpolator") as NetInterpolator
		held.push(Time.get_ticks_usec() / 1000000.0, seat.origin, _bikes[1].rotation.y)
		return
	if bool(s.get("ready", false)):
		# The throw button held down on the own body (Inventory reads the mouse only while it is captured).
		_own.inventory.set(&"_charge", 0.5)
	var speed: float = float(s.get("speed", 0.0))
	if not bool(s.get("still_other", false)):
		_remote_position += Vector3(0.0, 0.0, -speed * delta)
	var sync: PlayerSync = _other.get_node(^"Sync") as PlayerSync
	var interpolator: NetInterpolator = sync.get(&"_interpolator") as NetInterpolator
	interpolator.push(Time.get_ticks_usec() / 1000000.0, _remote_position, 0.0)


func _process(_delta: float) -> void:
	if _state >= STATES.size():
		return
	var s: Dictionary = STATES[_state]
	_frame += 1
	var settle: int = int(s.get("settle", SETTLE_FRAMES))
	var gesture: StringName = s.get("gesture", &"") as StringName
	var shoot_now: bool = _frame == settle and gesture == &""
	if _burst_left > 0 and _frame == settle + _burst_index * BURST_FRAMES:
		shoot_now = true
	if gesture != &"":
		if _gesture_started >= 0 and _frame > settle:
			shoot_now = Time.get_ticks_msec() - _gesture_started >= int(GESTURE_SHOT[gesture] * 1000.0) and _gesture_started != -2
			if shoot_now:
				_gesture_started = -2
		if _frame == settle:
			_gesture_started = Time.get_ticks_msec()
			var point: Vector3 = Vector3.INF
			if gesture == &"interact":
				point = _own.global_position + Vector3(0.25, 1.1, -0.65)
				_mark(point)
				_mark(point + _other.global_position - _own.global_position)
			(_own.get_node(^"Sync") as PlayerSync)._apply_gesture(gesture, point)
			var other_point: Vector3 = Vector3.INF if not point.is_finite() else point + _other.global_position - _own.global_position
			(_other.get_node(^"Sync") as PlayerSync)._apply_gesture(gesture, other_point)
	_place_side_camera(bool(s.get("side", false)), s.has("item") and not s.has("speed") and not s.has("gesture"))
	if shoot_now:
		_shoot.call_deferred(String(s["name"]))


## A solid block of the world (layer 1), like a stair.
func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var cube: BoxMesh = BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	body.add_child(mesh)
	add_child(body)
	body.global_position = at
	return body


## A small box where a hand reaches, like a button on a wall.
func _mark(at: Vector3) -> void:
	var box: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, 0.08)
	box.mesh = mesh
	add_child(box)
	box.global_position = at
	_marks.append(box)


func _place_side_camera(side: bool, close: bool = false) -> void:
	var target: Vector3 = _other.global_position + Vector3(0.0, 1.0, 0.0)
	var offset: Vector3 = Vector3(2.6, 0.5, 0.0) if side else Vector3(1.4, 0.45, -2.4)
	if bool(STATES[_state].get("view_own", false)):
		# From the side and above, onto the own body and whatever it touches.
		target = _own.global_position + Vector3(0.0, 0.9, -0.4)
		offset = Vector3(3.2, 1.6, 0.6)
	if close:
		# Close to the hands, from the front and a little to the side: the grip itself.
		target = _other.global_position + Vector3(0.15, 1.25, -0.3)
		offset = Vector3(0.35, 0.05, -0.85)
	_side_camera.global_position = target + offset
	_side_camera.look_at(target, Vector3.UP)


func _shoot(state_name: String) -> void:
	await RenderingServer.frame_post_draw
	var burst: int = int(STATES[_state].get("burst", 0))
	var suffix: String = "" if burst == 0 else "_%d" % _burst_index
	var first: Image = get_viewport().get_texture().get_image()
	first.save_png("%s/%s%s_fp.png" % [_out, state_name, suffix])
	var third: Image = _side_view.get_texture().get_image()
	third.save_png("%s/%s%s_tp.png" % [_out, state_name, suffix])
	if burst > 0 and _burst_index + 1 < burst:
		_burst_index += 1
		_burst_left = burst - _burst_index
		return
	_burst_left = 0
	_burst_index = 0
	if _only != "":
		get_tree().quit()
		return
	_state += 1
	_begin_state()
