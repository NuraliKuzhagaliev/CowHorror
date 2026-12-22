extends Node3D
## Capture helper (not shipped): Arman riding, talking on the bike, walking away, at the tree and in the last pose.
## `-- OUT_PREFIX` writes OUT_PREFIX_<name>.png
var _prefix: String = ""
var _t: float = 0.0
var _mover: Node3D
var _bike: Node3D
var _arman: ArmanNpc
var _cam: Camera3D
var _shots: Array[Dictionary] = []
var _done: Array[String] = []


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 150.0, 0.0)
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.3, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	add_child(env)
	Graybox.box(self, Vector3(80.0, 0.2, 80.0), Vector3(0.0, -0.1, 0.0), Color(0.3, 0.36, 0.22))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	RoadDressing.tree(self, Vector3(0.0, 0.0, -30.0), rng)
	var bark: CylinderMesh = CylinderMesh.new()
	bark.top_radius = 0.24
	bark.bottom_radius = 0.24
	bark.height = 4.0
	bark.radial_segments = 8
	var trunk: MeshInstance3D = MeshInstance3D.new()
	trunk.mesh = bark
	trunk.position = Vector3(0.0, 2.0, -30.0)
	add_child(trunk)
	_mover = Node3D.new()
	add_child(_mover)
	_bike = HeroBike.spawn(HeroBike.Colour.ARMAN)
	_bike.name = "BikeModel"
	_mover.add_child(_bike)
	_arman = ArmanNpc.new()
	_mover.add_child(_arman)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.make_current()
	_mover.position = Vector3(0.0, 0.0, 0.0)
	_shots = [
		{"at": 1.0, "name": "ride"},
		{"at": 1.5, "name": "ride_talk", "do": "talk"},
		{"at": 3.0, "name": "ride_talk2"},
		{"at": 3.2, "name": "walk_away_0", "do": "walk_away"},
		{"at": 4.4, "name": "walk_away_1"},
		{"at": 6.0, "name": "walk_away_2"},
		{"at": 7.5, "name": "at_tree_back", "do": "at_tree"},
		{"at": 9.0, "name": "at_tree_front", "do": "tree_front"},
		{"at": 10.0, "name": "dead_front", "do": "dead"},
		{"at": 11.0, "name": "dead_side", "do": "dead_side"},
		{"at": 12.0, "name": "dead_back", "do": "dead_back"},
	]


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < 3.2:
		_mover.position.z -= 5.0 * delta
	elif _t < 7.4:
		_mover.position.z -= 1.02 * delta
	var focus: Vector3 = _mover.global_position + Vector3(0.0, 1.0, 0.0)
	if _t < 3.2:
		_cam.global_position = focus + Vector3(3.2, 0.1, 0.0)
	elif _t < 7.4:
		_cam.global_position = focus + Vector3(2.6, 0.2, 1.2)
	_cam.look_at(focus if _t < 7.4 else _target)
	if _shots.is_empty():
		return
	var shot: Dictionary = _shots[0]
	if _t >= float(shot["at"]):
		_shots.pop_front()
		_act(String(shot.get("do", "")))
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_prefix, shot["name"]])
		if _shots.is_empty():
			get_tree().quit()


var _target: Vector3 = Vector3(0.0, 1.0, -30.0)


func _act(what: String) -> void:
	_act_inner(what)
	if _t >= 7.4:
		_cam.look_at(_target)


func _act_inner(what: String) -> void:
	match what:
		"talk":
			_arman.talk_for(4.0)
		"walk_away":
			_bike.visible = false
			_arman.walk_away()
		"at_tree":
			_mover.position = Vector3(0.0, 0.0, -28.6)
			_mover.rotation.y = 0.0
			_arman.play(ArmanNpc.CLIP_AT_TREE)
			_target = Vector3(0.0, 1.0, -28.6)
			_cam.global_position = Vector3(2.6, 1.3, -26.0)
		"tree_front":
			_cam.global_position = Vector3(-1.8, 1.3, -31.0)
			_target = Vector3(0.0, 1.0, -28.6)
		"dead":
			_arman.pose_dead_at_trunk(Vector3(0.0, 0.0, -30.0), Vector3(0.0, 0.0, 1.0))
			_mover.position = Vector3.ZERO
			_target = _arman.global_position + Vector3(0.0, 0.5, 0.0)
			_cam.global_position = _arman.global_position + Vector3(0.0, 1.0, 4.0)
		"dead_side":
			_cam.global_position = _arman.global_position + Vector3(2.6, 1.9, 2.2)
		"dead_back":
			_cam.global_position = _arman.global_position + Vector3(0.0, 1.6, -4.0)
