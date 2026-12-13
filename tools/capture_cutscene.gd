extends Node
## Capture scene for the cutscenes (run with --write-movie; the scene id after "--", for example
## "ch1_opening" or "ch1_arman_taken"). The scene plays on the movie clock, so frame N is time N / fps.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _cutscenes: CutscenePlayer
var _scene: StringName = CutsceneLibrary.CH1_OPENING


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_scene = StringName(args[0])
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	_level = (load("res://levels/ch1_steppe/ch1_steppe.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	var camp: bool = _scene == CutsceneLibrary.CH1_ARMAN_TAKEN
	player.position = Ch1Rules.CAMP + Vector3(4.0, 0.5, 3.0) if camp else (_level.get("spawn_point") as Vector3)
	add_child(player)
	if camp:
		# The watch happens at night.
		_level.set("_clock", 220.0)
	_cutscenes = CutscenePlayer.ensure(_level)
	_cutscenes.start_local(_scene, {"car": Vector3(0.0, 0.0, 0.0)})
	_cutscenes.finished.connect(func(_id: StringName, _skipped: bool) -> void: get_tree().quit())
