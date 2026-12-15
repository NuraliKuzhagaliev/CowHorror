extends Node3D
## Capture helper (not shipped): the road of chapter 1 at rider height, at a few distances along it. `-- OUT_PREFIX`
const ALONGS: Array[float] = [120.0, 300.0, 520.0, 650.0]
var _frame: int = 0
var _prefix: String = ""
var _cam: Camera3D


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = Node3D.new()
	add_child(level)
	N1World.build_ground(level)
	N1World.build_road(level)
	N1Roadside.build(level)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 200.0, 0.0)
	sun.light_energy = 0.8
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.3, 0.28)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.55, 0.5)
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color(0.4, 0.34, 0.3)
	env.environment.fog_density = 0.004
	add_child(env)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	_cam.make_current()


func _process(_delta: float) -> void:
	_frame += 1
	var index: int = _frame / 6
	if _frame % 6 == 0 and index >= 1 and index <= ALONGS.size():
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_prefix, index])
	if index >= ALONGS.size() + 1:
		get_tree().quit()
		return
	var along: float = ALONGS[mini(index, ALONGS.size() - 1)] if index >= 0 else 0.0
	var points: PackedVector3Array = N1Rules.ROAD
	var at: Vector3 = PathWalker.point_at(points, along)
	var heading: Vector3 = PathWalker.heading_at(points, along)
	_cam.global_position = at + Vector3(1.5, 1.6, 0.0)
	_cam.look_at(at + heading * 40.0 + Vector3(0.0, 1.4, 0.0))
