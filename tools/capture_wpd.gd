extends Node3D
## Capture helper for the monsters / radio / panels package (not shipped).
## `godot --path . res://tools/capture_wpd.tscn -- MODE OUT.png` with MODE one of panel, zone, zone_off, walkie, dial.
## It builds a small lab in code, puts a camera at a fixed viewpoint and saves the window after a few frames.

var _mode: String = ""
var _out: String = ""
var _frames: int = 0
var _camera: Camera3D
var _tower: TowerSite
var _panels: Array[FusePanel] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_mode = args[0]
	_out = args[1]
	for node: Node in [NoiseSystem.new(), DeathDirector.new()]:
		add_child(node)
	TimeOfDay.build_night(self, TimeOfDay.Preset.FARM_NIGHT)
	var ground: StaticBody3D = Graybox.box(self, Vector3(300.0, 1.0, 300.0), Vector3(0.0, -0.5, 0.0), Color(0.12, 0.16, 0.1))
	ground.name = "Ground"
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	_camera.make_current()
	match _mode:
		"panel":
			_build_panels()
		"zone", "zone_off":
			_build_zone()
		"walkie":
			_build_walkie()
		"dial":
			_build_panels()
			_build_dial()


func _build_panels() -> void:
	var letters: Array[String] = ["A", "B", "C"]
	for index: int in 3:
		var panel: FusePanel = FusePanel.build(self, "Panel%s" % letters[index], letters[index], Vector3(index * 2.2 - 2.2, 0.7, 0.0))
		_panels.append(panel)
	var line: LineSync = LineSync.new()
	add_child(line)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.2, 3.5)
	lamp.omni_range = 12.0
	lamp.light_energy = 2.2
	add_child(lamp)
	_camera.position = Vector3(0.0, 1.5, 4.2)
	_camera.look_at(Vector3(0.0, 0.9, 0.0))


func _build_dial() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.position = Vector3(2.2, 0.05, 2.0)
	add_child(player)
	var dial: FuseDialUi = FuseDialUi.new()
	dial.setup(_panels[2], player)
	add_child(dial)


func _build_zone() -> void:
	_tower = TowerSite.build(self, Vector3.ZERO, true)
	for index: int in 60:
		var angle: float = float(index) * 0.618 * TAU
		var radius: float = 8.0 + fmod(float(index) * 7.31, 70.0)
		Graybox.box(self, Vector3(0.5, 6.0, 0.5), Vector3(cos(angle) * radius, 3.0, sin(angle) * radius), Color(0.1, 0.07, 0.05))
	var cow: Zorka = Zorka.new()
	cow.position = Vector3(30.0, 0.05, 6.0)
	cow.rotation.y = deg_to_rad(90.0)
	add_child(cow)
	cow.process_mode = Node.PROCESS_MODE_DISABLED
	_camera.position = Vector3(-9.0, 5.5, 28.0)
	_camera.look_at(Vector3(18.0, 0.8, 4.0))
	_camera.fov = 70.0
	if _mode == "zone_off":
		_tower.power.cut()


func _build_walkie() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child(player)
	var walkie: WorldItem = Graybox.item(self, "Handset", load("res://game/items/data/walkie_talkie.tres") as ItemData, Vector3(0.0, 0.3, -1.0))
	player.inventory.pick_up(walkie)
	var unit: WalkieUnit = WalkieUnit.of(walkie)
	unit.set_channel(2)
	unit.battery = 0.62
	unit.transmitter = 1
	_camera.position = Vector3(0.0, 1.6, 2.0)


func _set_panel_states() -> void:
	_panels[0]._apply_open.rpc(true)
	_panels[0]._apply_relay.rpc(145.0, 87.0)
	_panels[1]._apply_open.rpc(true)
	_panels[1]._apply_on.rpc(true)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 3 and not _panels.is_empty():
		_set_panel_states()
	if _frames == 40:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
