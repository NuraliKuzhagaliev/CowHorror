extends Node
## Screenshot helper (not shipped): `godot --path . res://levels/test/veh_lab_capture.tscn -- MODE OUT.png`.
## Modes: lights, dash, shotgun, shotgun_side, rear, repair, bike.

const SHELL: ItemData = preload("res://game/items/data/shell.tres")

var _mode: String = ""
var _out: String = ""
var _frames: int = 0
var _shoot_at: int = 40
var _lab: VehLab


func _ready() -> void:
	await get_tree().process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_mode = args[0]
	_out = args[1]
	var night: bool = not ["bike", "repair", "rear"].has(_mode)
	_lab = VehLab.build(self, night)
	call("_setup_" + _mode)


func _driver(litres: float) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child(player)
	_lab.car.fuel.litres = litres
	_lab.car._on_interacted(player)
	return player


func _setup_lights() -> void:
	_lab.car.set_engine(Vehicle.EngineState.RUNNING)
	_lab.car.set_headlights(true)
	_lab.look(Vector3(-5.5, 2.2, 4.5), Vector3(0.0, 1.0, -8.0))


func _setup_dash() -> void:
	var player: Player = _driver(6.0)
	_lab.car.set_engine(Vehicle.EngineState.RUNNING)
	_lab.car.set_headlights(true)
	player.set_pitch(-0.05)


func _setup_shotgun() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.position = Vector3(0.0, 0.1, 6.0)
	add_child(player)
	var gun: WorldItem = ShotgunState.place(_lab, "Gun", Vector3(0, 1, 5), 2)
	gun.take(player)
	_lab.cow.position = Vector3(0.0, 0.0, -9.0)
	_shoot_at = 30
	set_meta(&"player", player)
	set_meta(&"gun", gun)


func _setup_shotgun_side() -> void:
	_setup_shotgun()
	_lab.look(Vector3(2.4, 1.5, 4.0), Vector3(0.0, 1.3, 6.0))


func _setup_rear() -> void:
	# A canister taken out of the trunk stands behind the car; the glovebox is open.
	var player: Player = _dummy()
	var held: WorldItem = _lab.can
	held.take(player)
	_lab.car.storage.use(player, Vector3.ZERO)
	_lab.car.storage.use(player, _lab.car.global_position + Vector3(0.0, 0.5, 3.0))
	_lab.car._apply_parts.rpc(true, true, false)
	_lab.look(Vector3(3.5, 2.0, 8.0), Vector3(0.0, 0.8, 2.5))


func _setup_repair() -> void:
	_lab.car._on_hood_pad(null if false else _dummy())
	var jack: WorldItem = Graybox.item(_lab, "Jack", load("res://game/items/data/jack.tres") as ItemData, Vector3(-2.2, 0.15, 1.0))
	Graybox.item(_lab, "Wheel", load("res://game/items/data/uaz_wheel.tres") as ItemData, Vector3(-3.4, 0.2, 0.6))
	Graybox.item(_lab, "Wrench", load("res://game/items/data/lug_wrench.tres") as ItemData, Vector3(-2.2, 0.1, 2.0))
	Graybox.item(_lab, "Rotor", load("res://game/items/data/rotor.tres") as ItemData, Vector3(-2.2, 0.1, 3.0))
	Graybox.item(_lab, "Hose", load("res://game/items/data/hose.tres") as ItemData, Vector3(-3.0, 0.1, 3.0))
	var small: WorldItem = Graybox.item(_lab, "SmallCan", load("res://game/items/data/petrol_can_small.tres") as ItemData, Vector3(-3.0, 0.1, 2.0))
	FuelCan.attach(small, 0.55)
	jack.global_position = jack.global_position
	_lab.look(Vector3(-6.0, 3.0, 5.5), Vector3(-1.0, 0.6, 0.8))


func _dummy() -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.position = Vector3(30, 0, 30)
	add_child(player)
	return player


func _setup_bike() -> void:
	_lab.bike.position = Vector3(-20.0, 0.05, -40.0)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child(player)
	_lab.bike._on_interacted(player)
	_lab.look(Vector3(-16.0, 1.8, -34.0), Vector3(-20.0, 1.0, -40.0))


func _process(_delta: float) -> void:
	if _lab == null:
		return
	_frames += 1
	if _mode.begins_with("shotgun") and _frames == _shoot_at:
		var player: Player = get_meta(&"player") as Player
		var gun: WorldItem = get_meta(&"gun") as WorldItem
		ShotgunState.of(gun).ask_fire(-player.view_transform().basis.z, false)
		print("LOADED ", ShotgunState.of(gun).loaded, " holder ", gun.holder_id)
	if _frames == _shoot_at + 2 or (not _mode.begins_with("shotgun") and _frames == 40):
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
