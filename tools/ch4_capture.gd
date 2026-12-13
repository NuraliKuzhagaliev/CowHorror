extends Node3D
## Capture helper for chapter 4 (not shipped): loads the farm, flies a camera through fixed viewpoints and
## lets the power come on for the last shots. Run with --write-movie; frames FRAMES_PER_VIEW apart show one view each.

const FRAMES_PER_VIEW: int = 8
## [position, look-at, power on]
const VIEWS: Array = [
	[Vector3(34.0, 2.0, -16.0), Vector3(34.0, 1.5, -40.0), false],
	[Vector3(-20.0, 6.0, 30.0), Vector3(-5.0, 1.0, 0.0), false],
	[Vector3(12.0, 6.0, -2.0), Vector3(2.0, 2.0, -22.0), false],
	[Vector3(5.0, 1.6, 8.0), Vector3(2.0, 1.4, -10.0), false],
	[Vector3(10.0, 1.7, -2.0), Vector3(13.0, 1.4, -26.0), false],
	[Vector3(34.0, 2.0, -58.0), Vector3(34.0, 1.8, -52.0), false],
	[Vector3(30.0, 8.0, -34.0), Vector3(34.0, 0.0, -46.0), false],
	[Vector3(28.0, -1.0, -38.0), Vector3(30.0, -3.5, -48.0), false],
	[Vector3(34.0, -2.5, -46.0), Vector3(34.0, -3.5, -52.0), false],
	[Vector3(-30.0, 3.0, 10.0), Vector3(-47.0, 1.0, -4.0), false],
	[Vector3(20.0, 4.0, 14.0), Vector3(0.0, 3.0, -20.0), true],
	[Vector3(40.0, 5.0, -10.0), Vector3(34.0, 2.0, -40.0), true],
]

var _level: Node3D
var _camera: Camera3D
var _frame: int = 0


func _ready() -> void:
	SeedService.seed_value = 4242
	for node: Node in [NoiseSystem.new(), DeathDirector.new(), Notebook.new()]:
		add_child(node)
	_level = (load("res://levels/farm/farm.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	_level.monsters.zorka.process_mode = Node.PROCESS_MODE_DISABLED
	_camera = Camera3D.new()
	_camera.far = 400.0
	add_child(_camera)
	# A lamp on the camera stands in for the flashlight, so the geometry can be judged in the dark.
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.omni_range = 40.0
	lamp.light_energy = 2.5
	_camera.add_child(lamp)
	_camera.make_current()
	_place(0)


func _process(_delta: float) -> void:
	_frame += 1
	var index: int = _frame / FRAMES_PER_VIEW
	if _frame % FRAMES_PER_VIEW != 0:
		return
	if index >= VIEWS.size():
		get_tree().quit()
		return
	_place(index)


func _place(index: int) -> void:
	var view: Array = VIEWS[index]
	_camera.global_position = view[0] as Vector3
	_camera.look_at(view[1] as Vector3, Vector3.UP)
	if view[2] as bool and not _level.progress.has(&"power"):
		_level.progress.set_flag(&"power")
