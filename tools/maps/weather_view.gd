extends Node
## The weather of the later chapters: the quiet rain in the village, the wet night at the post, the forest at night and at
## dawn. godot --path . --resolution 960x540 res://tools/maps/weather_view.tscn -- OUT_PREFIX n3|n4

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const LEVELS: Dictionary[String, String] = {
	"n3": "res://levels/n3_village/n3_village.tscn", "n4": "res://levels/n4_forest/n4_forest.tscn",
}

var _prefix: String
var _level: Node3D
var _camera: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	for system: Node in [NoiseSystem.new(), DeathDirector.new(), Notebook.new(), DialogueDirector.new(), MonsterDirector.new(),
			CheckpointService.new(), ChapterDirector.new(), TapeLog.new()] as Array[Node]:
		add_child(system)
	var player: Player = PLAYER.instantiate() as Player
	player.position = Vector3(0.0, 0.1, -20.0)
	add_child(player)
	player.set_physics_process(false)
	_level = (load(LEVELS[args[1]]) as PackedScene).instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	var torch: SpotLight3D = SpotLight3D.new()
	torch.spot_range = 26.0
	torch.spot_angle = 34.0
	torch.light_energy = 3.0
	_camera.add_child(torch)
	if args[1] == "n3":
		await _village()
	else:
		await _forest()
	get_tree().quit()


func _village() -> void:
	await _shot("village", Vector3(0.0, 1.65, -150.0), Vector3(0.0, 2.5, -200.0), 3.0)
	var storm: Storm = _level.get(&"storm") as Storm
	storm.flash(0.9)
	await _shot("village_flash", Vector3(0.0, 1.65, -150.0), Vector3(0.0, 8.0, -200.0), 0.04)
	await _shot("post", N3Rules.POST_CENTRE + Vector3(-14.0, 1.65, 26.0), N3Rules.POST_CENTRE + Vector3(0.0, 2.5, 0.0), 17.0)
	print("rain at the post: %.2f" % storm.power)


func _forest() -> void:
	await _shot("trail", N4Rules.SPAWN + Vector3(0.0, 1.65, 0.0), N4Rules.SPAWN + Vector3(0.0, 2.0, -30.0), 3.0)
	await _shot("tower", N4Rules.TOWER + Vector3(-8.0, 1.7, 22.0), N4Rules.TOWER + Vector3(0.0, 7.0, -6.0), 1.0)
	_level.set(&"is_morning", true)
	await _shot("dawn_half", N4Rules.TOWER + Vector3(-8.0, 1.7, 22.0), N4Rules.TOWER + Vector3(0.0, 7.0, -6.0), 4.5)
	await _shot("dawn", N4Rules.TOWER + Vector3(-4.0, 3.0, 30.0), N4Rules.TOWER + Vector3(0.0, 8.0, -6.0), 6.0)


func _shot(shot: String, from: Vector3, to: Vector3, after: float) -> void:
	_camera.look_at_from_position(from, to)
	_camera.reset_physics_interpolation()
	await get_tree().create_timer(after).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, shot])
