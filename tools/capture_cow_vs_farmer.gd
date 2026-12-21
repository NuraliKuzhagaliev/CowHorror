extends Node
## Capture scene for the end of chapter 2 (`FarmsteadScenes.COW_VS_FARMER`): the farm level, one player in the truck's
## place outside the gate, the scene started on this machine. Run with --write-movie; frame N is second N / fps.
## Optional user arg after "--": a second to start at (the scene's clock is run forward to it at once).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TRUCK: Vector3 = Vector3(166.0, 0.0, -70.0)

var _level: Node3D


func _ready() -> void:
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	_level = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = TRUCK + Vector3(0.0, 0.5, 0.0)
	add_child(player)
	var gate: Vector3 = (_level.get("gate") as Node3D).global_position * Vector3(1.0, 0.0, 1.0)
	var cutscenes: CutscenePlayer = CutscenePlayer.ensure(_level)
	cutscenes.start_local(FarmsteadScenes.COW_VS_FARMER, {"gate": gate, "truck": TRUCK})
	cutscenes.finished.connect(func(_id: StringName, _skipped: bool) -> void: get_tree().quit())
