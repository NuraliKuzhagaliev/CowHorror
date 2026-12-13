extends Node
## Capture scene for chapter 3 (not shipped): builds the level with the directors it needs, then
## puts one player at fixed viewpoints and saves a PNG at each. Run in a real window:
## godot --path . res://tools/capture/ch3_capture.tscn --fixed-fps 30 --write-movie <dir>/f.png --quit-after 700

const LEVEL: PackedScene = preload("res://levels/ch3_hunt/ch3_hunt.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## Folder the PNGs go to (absolute), set in the CH3_CAPTURE_DIR environment variable.
var _out_dir: String = ""
var _level: Node3D
var _player: Player
var _shots: Array[Dictionary] = []
var _index: int = 0
var _wait: int = 0


func _ready() -> void:
	_out_dir = OS.get_environment("CH3_CAPTURE_DIR")
	TranslationServer.set_locale("en")
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	add_child(MonsterDirector.new())
	add_child(CheckpointService.new())
	var chapters: ChapterDirector = ChapterDirector.new()
	chapters.chapter = 3
	add_child(chapters)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(1.0, 0.05, 0.0)
	add_child(_player)
	_level = LEVEL.instantiate()
	add_child(_level)
	_level.chase._boarded = true
	var track: PackedVector3Array = Ch3Layout.track()
	var mid: Vector3 = Ch3Layout.point_at(track, 260.0)
	var ahead: Vector3 = Ch3Layout.point_at(track, 275.0)
	var behind: Vector3 = Ch3Layout.point_at(track, 248.0)
	# [name, position, yaw (degrees; 0 looks to -Z), zorka position or null]
	_shots = [
		{"name": "01_road", "at": Vector3(0.0, 0.05, -300.0), "yaw": 0.0},
		{"name": "02_phone_gate", "at": Vector3(0.0, 0.05, -430.0), "yaw": 0.0},
		{"name": "03_chase", "at": mid, "yaw": rad_to_deg(atan2((ahead - mid).x, (ahead - mid).z)), "zorka": behind},
		{"name": "04_bridge", "at": Vector3(-95.0, 0.05, -1141.0), "yaw": 0.0},
		{"name": "05_canal", "at": Vector3(-100.0, -2.45, -1150.0), "yaw": 90.0},
		{"name": "06_sunflowers", "at": Vector3(-70.0, 0.05, -1250.0), "yaw": 0.0},
		{"name": "07_yard_horn", "at": Vector3(-68.0, 0.05, -1392.0), "yaw": -55.0},
		{"name": "07_yard_combine", "at": Vector3(-82.0, 0.05, -1392.0), "yaw": 30.0},
		{"name": "08_barn_doors", "at": Vector3(-70.0, 0.05, -1493.0), "yaw": 0.0},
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
		if shot.has("zorka"):
			_level.zorka.place(shot["zorka"], _player.rotation.y + PI)
	_wait += 1
	if _wait == 50:
		var image: Image = get_viewport().get_texture().get_image()
		image.save_png(_out_dir.path_join(String(shot["name"]) + ".png"))
		_index += 1
		_wait = 0
