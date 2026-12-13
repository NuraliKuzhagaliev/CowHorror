extends Node3D
## Capture scene for chapter 5 screenshots (not shipped). Run with
##   godot --path . res://tools/ch5_capture.tscn --write-movie out/f.png --fixed-fps 30 --quit-after 20 -- scene=charger
## scenes: charger, barn, gate, chase, bridge.

const FARM: PackedScene = preload("res://game/ch5/ch5_test_farm.tscn")

var _ch5: Ch5Controller
var _camera: Camera3D
var _frames: int = 0
var _scene: String = "charger"


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("scene="):
			_scene = argument.trim_prefix("scene=")
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	add_child(CheckpointService.new())
	var director: ChapterDirector = ChapterDirector.new()
	director.chapter = 5
	add_child(director)
	_add_environment()
	var farm: Node3D = FARM.instantiate()
	add_child(farm)
	_ch5 = farm.get_node("Ch5") as Ch5Controller
	_camera = Camera3D.new()
	_camera.far = 900.0
	_camera.fov = 70.0
	add_child(_camera)
	_camera.make_current()
	call_deferred("_stage")


func _add_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.37, 0.5)
	env.ambient_light_energy = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.11, 0.16)
	env.fog_density = 0.004
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.65, 0.9)
	moon.light_energy = 0.6
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(moon)


func _stage() -> void:
	match _scene:
		"charger":
			_ch5.charger._apply.rpc(true, true, 45.0, 75.0, false)
			_ch5.charger.active = true
			_look(FarmLayout.MACHINERY_SHED + Ch5Rules.CHARGER_OFFSET + Vector3(1.5, 1.6, 3.5), FarmLayout.MACHINERY_SHED + Ch5Rules.CHARGER_OFFSET + Vector3(0.0, 1.0, 0.0))
			var glow: OmniLight3D = OmniLight3D.new()
			glow.position = FarmLayout.MACHINERY_SHED + Ch5Rules.CHARGER_OFFSET + Vector3(0.0, 2.5, 2.0)
			glow.omni_range = 9.0
			add_child(glow)
		"barn":
			_ch5.ashes._apply.rpc([true, true, true], 0, 1, false)
			_ch5.ashes.fire_seconds = 14.0
			_look(Vector3(0.0, 4.0, 22.0), Vector3(0.0, 2.0, -10.0))
		"gate":
			_ch5.gate.active = true
			_ch5.gate._apply.rpc(int(Ch5Rules.GateState.OPEN), 12.0, false)
			_look(Vector3(6.0, 2.2, 34.0), Vector3(2.0, 2.0, 50.0))
		"chase", "bridge":
			_ch5.car._apply.rpc(true, 2, true)
			await get_tree().process_frame
			_stage_chase()


func _stage_chase() -> void:
	var vehicle: Vehicle = _ch5.car.vehicle
	var s: float = 420.0 if _scene == "chase" else Ch5Track.s_at_final_z(600.0)
	var spot: Vector3 = Ch5Track.at(s)
	var along: Vector3 = Ch5Track.tangent(s)
	vehicle.global_position = spot + Vector3.UP * 0.2
	vehicle.look_at(spot + along, Vector3.UP)
	vehicle.speed = 0.0
	var cow: Ch5ChaseCow = Ch5ChaseCow.new()
	_ch5.add_child(cow)
	if _scene == "chase":
		var behind: Vector3 = Ch5Track.at(s - 14.0)
		cow.global_transform = Transform3D(Basis.looking_at(along), behind)
		_look(spot - along * 26.0 + Vector3(0.0, 4.5, 0.0), spot - along * 4.0)
	else:
		var ahead: Vector3 = Vector3(0.0, 0.0, 632.0)
		cow.global_transform = Transform3D(Basis.looking_at(Vector3.FORWARD), ahead)
		_look(spot - along * 10.0 + Vector3(3.0, 3.0, 0.0), Vector3(0.0, 1.0, 640.0))


func _look(from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to, Vector3.UP)


func _process(_delta: float) -> void:
	_frames += 1
	if _scene == "chase" and _ch5.car.vehicle != null:
		_ch5.car.vehicle.speed = 0.0
