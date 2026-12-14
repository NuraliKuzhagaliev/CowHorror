extends Node
## Screenshot helper for chapter 1 (not shipped): `godot --path . res://tests/bot/n1_capture.tscn -- OUT_DIR [view ...]`.
## Builds the level without Main (no PS1 post filter), puts a free camera at fixed viewpoints and saves one PNG each.

const LEVEL: PackedScene = preload("res://levels/n1_station/n1_station.tscn")
## name -> [camera position, look at, field of view]
const VIEWS: Dictionary = {
	"forecourt": [Vector3(28.0, 2.0, -922.0), Vector3(52.0, 1.8, -952.0), 70.0],
	"shop": [Vector3(55.0, 1.7, -947.0), Vector3(60.5, 1.1, -951.5), 75.0],
	"outhouse": [Vector3(66.0, 1.7, -938.0), Vector3(74.0, 1.2, -944.0), 65.0],
	"tree": [Vector3(107.0, 1.7, -978.0), Vector3(101.0, 0.2, -988.5), 75.0],
	"corn": [Vector3(58.0, 1.45, -1294.0), Vector3(110.0, 1.2, -1318.0), 75.0],
	"culvert": [Vector3(30.0, 1.8, -1252.0), Vector3(32.0, 1.0, -1335.0), 70.0],
	"farm": [Vector3(392.0, 1.8, -1590.0), Vector3(470.0, 3.0, -1600.0), 75.0],
	"cow": [Vector3(34.0, 1.6, -950.0), Vector3(30.0, 1.4, -985.0), 60.0],
}

var _out: String = ""
var _names: Array[String] = []
var _index: int = 0
var _frames: int = 0
var _level: Node3D
var _camera: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	for index: int in range(1, args.size()):
		_names.append(args[index])
	if _names.is_empty():
		for key: Variant in VIEWS:
			_names.append(str(key))
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	add_child(TapeLog.new())
	add_child(ChapterDirector.new())
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_level.set("_clock", 400.0)
	_camera = Camera3D.new()
	_camera.far = 600.0
	add_child(_camera)
	_camera.make_current()
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.spot_range = 60.0
	lamp.spot_angle = 40.0
	lamp.light_energy = 7.0
	lamp.shadow_enabled = false
	_camera.add_child(lamp)
	var story: N1Story = _level.get("story") as N1Story
	story._apply_reveal(true)
	var cow: N1Zorka = _level.get_node("Cow") as N1Zorka
	cow.place(Vector3(30.0, 0.0, -985.0), 0.0)
	cow.global_position = Vector3(30.0, 0.0, -985.0)
	(_level.get_node("Outhouse") as N1Outhouse).script_door(true)


func _process(_delta: float) -> void:
	_frames += 1
	if _index >= _names.size():
		get_tree().quit()
		return
	var view: Array = VIEWS[_names[_index]]
	_camera.global_position = view[0]
	_camera.look_at(view[1])
	_camera.fov = view[2]
	if _frames % 12 == 0:
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, _names[_index]])
		_index += 1
