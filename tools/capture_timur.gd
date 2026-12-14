extends Node3D
## Capture helper for the skater model of Timur (not shipped): every clip of the model at a fixed moment, in one row.
## `godot --path . res://tools/capture_timur.tscn -- OUT.png`

var _t: float = 0.0
var _out: String = ""
var _players: Array[AnimationPlayer] = []
var _names: Array[String] = []


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 150.0, 0.0)
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.13, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(env)
	var scene: PackedScene = load("res://assets/models/characters/timur_skater/timur_skater.glb") as PackedScene
	var clips: Array[String] = ["idle", "walk", "run", "crouch_walk", "jump", "carry", "throw", "sit"]
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "turn":
		clips = ["idle", "idle", "idle", "idle", "idle", "idle", "idle", "idle"]
	for index: int in clips.size():
		var model: Node3D = scene.instantiate() as Node3D
		model.position = Vector3((index - 3.5) * 1.5, 0.0, 0.0)
		if OS.get_cmdline_user_args().size() > 1:
			model.rotation.y = index * TAU / 8.0
		add_child(model)
		PsxMaterial.apply_to(model)
		var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		ap.play(clips[index])
		ap.seek(0.18 if clips[index] != "sit" else 1.0, true)
		ap.pause()
	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(0.0, 1.1, 8.5)
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()


func _process(delta: float) -> void:
	_t += delta
	if _t > 1.0:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
