extends Node
## The farm of map set v23 at the places the chapter uses: the yard, the main gate before and after each hit, furniture
## shut and open, a hanging wire that sparks, the papers, the storm.
## godot --path . --resolution 960x540 res://tools/maps/farm_v23_view.tscn -- OUT_PREFIX [bright] [group ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## Group -> shot -> [from, to].
const VIEWS: Dictionary[String, Dictionary] = {
	"yard": {
		"yard_from_gap": [Vector3(76.0, 1.65, -3.0), Vector3(84.0, 2.0, -40.0)],
		"yard_house": [Vector3(84.0, 1.65, -44.0), Vector3(66.0, 3.0, -46.0)],
		"yard_washing": [Vector3(78.0, 1.65, -66.0), Vector3(50.0, 1.2, -64.0)],
		"yard_gate_far": [Vector3(112.0, 1.65, -66.0), Vector3(140.0, 2.0, -70.0)],
		"yard_living": [Vector3(58.0, 2.2, -41.5), Vector3(54.0, 2.1, -37.0)],
	},
	"gate": {"gate": [Vector3(131.0, 1.65, -68.5), Vector3(140.0, 2.0, -70.0)]},
}

var _prefix: String
var _level: Node3D
var _camera: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	add_child(NoiseSystem.new())
	_level = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	if args.has("bright"):
		var environment: Environment = (_level.get_node(^"Sky") as WorldEnvironment).environment
		environment.fog_enabled = false
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = 0.8
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	var torch: SpotLight3D = SpotLight3D.new()
	torch.spot_range = 26.0
	torch.spot_angle = 34.0
	torch.light_energy = 3.0
	_camera.add_child(torch)
	await _wait(1.0)
	for group: String in args.slice(1):
		if VIEWS.has(group):
			await _views(VIEWS[group])
		if has_method(&"_also_%s" % group):
			await call(&"_also_%s" % group)
	get_tree().quit()


func _views(views: Dictionary) -> void:
	for shot: String in views:
		await _shot(shot, views[shot][0], views[shot][1])


func _also_gate() -> void:
	var gate: YardGate = _level.get(&"gate") as YardGate
	for hit: int in YardGate.HITS:
		gate._apply_hits(hit + 1, true)
		await _wait(0.8)
		await _shot("gate_hit_%d" % (hit + 1), VIEWS["gate"]["gate"][0], VIEWS["gate"]["gate"][1])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(called: String, from: Vector3, to: Vector3) -> void:
	_camera.look_at_from_position(from, to)
	_camera.reset_physics_interpolation()
	await _wait(0.25)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, called])
