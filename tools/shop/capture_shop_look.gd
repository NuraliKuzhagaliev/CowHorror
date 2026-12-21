extends Node
## Capture: views of the petrol-station shop on the riverside map (model coordinates), for placing the shop's goods.
## Run: godot --path . res://tools/shop/capture_shop_look.tscn --write-movie captures/shop_look/f.png --fixed-fps 10

const HOLD: int = 6

var _level: Node3D
var _camera: Camera3D
var _shots: Array = []
var _frame: int = 0


func _ready() -> void:
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	var director: ChapterDirector = ChapterDirector.new()
	director.chapter = 1
	add_child(director)
	_level = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	var raw: String = OS.get_environment("SHOP_SHOTS")
	if raw == "":
		raw = "1576.5,10.8,-96.9,1574,10,-106;1579.6,10.8,-98.6,1581.5,10,-100.5;1578,10.8,-101,1573,10.5,-106.8;1576,15,-101.5,1576,9,-101.6;1570.5,10.8,-98,1574,10,-104"
	for part: String in raw.split(";"):
		var n: PackedFloat64Array = part.split_floats(",")
		_shots.append([Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])])


func _process(_delta: float) -> void:
	var index: int = _frame / HOLD
	if _frame == 1 and _level.has_method(&"set_night"):
		_level.call(&"set_night", true)
	if _frame % HOLD == 0 and index < _shots.size():
		var far: Node3D = _level.get_node(^"RiversideFar") as Node3D
		var from: Vector3 = far.to_global(_shots[index][0])
		var at: Vector3 = far.to_global(_shots[index][1])
		_camera.global_position = from
		_camera.look_at(at, Vector3.UP if absf((at - from).normalized().y) < 0.99 else Vector3.FORWARD)
	_frame += 1
	if index >= _shots.size():
		get_tree().quit()
