extends Node
## Capture scene for chapter 2 (not shipped). Env N2_CAPTURE_DIR = output folder.

const LEVEL: PackedScene = preload("res://levels/n2_farm/n2_farm.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
var _out_dir: String = ""
var _level: Node3D
var _player: Player
var _shots: Array[Dictionary] = []
var _index: int = 0
var _wait: int = 0


func _ready() -> void:
	_out_dir = OS.get_environment("N2_CAPTURE_DIR")
	TranslationServer.set_locale("en")
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	add_child(MonsterDirector.new())
	add_child(CheckpointService.new())
	var chapters: ChapterDirector = ChapterDirector.new()
	chapters.chapter = 2
	add_child(chapters)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(40.0, 0.5, -84.0)
	add_child(_player)
	_level = LEVEL.instantiate()
	add_child(_level)
	_shots = [
		{"name": "01_arrival_field", "at": Vector3(40, 0.5, -84), "yaw": 180.0},
		{"name": "02_fence_gap", "at": Vector3(39, 0.5, -70), "yaw": 0.0},
		{"name": "03_yard", "at": Vector3(20, 0.5, -48), "yaw": 90.0},
		{"name": "04_house", "at": Vector3(34, 0.5, -56), "yaw": 0.0},
		{"name": "05_kitchen", "at": Vector3(30, 0.5, -41), "yaw": 0.0},
		{"name": "06_barn", "at": Vector3(-6, 0.5, -17), "yaw": 90.0},
		{"name": "07_shed_car", "at": Vector3(-38, 0.5, -24), "yaw": -90.0},
		{"name": "08_car_wheel", "at": Vector3(-43.5, 0.5, -33.8), "yaw": 150.0},
		{"name": "09_car_hood", "at": Vector3(-39.5, 0.5, -30), "yaw": 90.0, "hood": true},
		{"name": "10_kill", "at": Vector3(-30, 0.5, -48), "yaw": -127.0, "cow": true},
		{"name": "11_field_dark", "at": Vector3(100, 0.5, 300), "yaw": 180.0},
		{"name": "12_road", "at": Vector3(640, 0.5, 820), "yaw": -90.0},
		{"name": "13_sign", "at": Vector3(1682, 0.5, 822), "yaw": -90.0},
		{"name": "14_village", "at": Vector3(1800, 0.5, 822), "yaw": -90.0},
	]


func _physics_process(_delta: float) -> void:
	if _index >= _shots.size():
		get_tree().quit()
		return
	var shot: Dictionary = _shots[_index]
	if _wait == 0:
		_player.global_position = shot["at"]
		_player.velocity = Vector3.ZERO
		_player.rotation.y = deg_to_rad(float(shot["yaw"]))
		if shot.has("hood"):
			_level.repair._apply_hood(true)
		if shot.has("cow"):
			_level.monsters.cow.appear_at(Vector3(-22, 0, -42), Vector3(0, 0, 1))
	_wait += 1
	if _wait == 50:
		get_viewport().get_texture().get_image().save_png(_out_dir.path_join(String(shot["name"]) + ".png"))
		_index += 1
		_wait = 0
