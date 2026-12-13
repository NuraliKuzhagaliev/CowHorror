extends Node3D
## Capture scene: an ending's cutscene on the real chapter 5 farm, the car stopped on the bridge (not shipped).
## godot --path . res://tools/capture_end_real.tscn --write-movie captures/x/f.png --fixed-fps 10 --quit-after 280 -- A

const FARM: PackedScene = preload("res://game/ch5/ch5_test_farm.tscn")

var _ch5: Ch5Controller
var _ending: String = "A"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_ending = args[0]
	CutscenePlayer.enabled = true
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	add_child(CheckpointService.new())
	var director: ChapterDirector = ChapterDirector.new()
	director.chapter = 5
	add_child(director)
	if _ending == "B":
		director.flags["barn_burned"] = true
	elif _ending == "C":
		for id: StringName in Chapters.EVIDENCE:
			director.evidence.append(id)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.37, 0.5)
	env.ambient_light_energy = 1.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var farm: Node3D = FARM.instantiate()
	add_child(farm)
	_ch5 = farm.get_node("Ch5") as Ch5Controller
	call_deferred("_stage")


func _stage() -> void:
	_ch5.car._apply.rpc(true, 2, true)
	await get_tree().process_frame
	var vehicle: Vehicle = _ch5.car.vehicle
	var s: float = Ch5Track.s_at_final_z(600.0)
	var spot: Vector3 = Ch5Track.at(s)
	var along: Vector3 = Ch5Track.tangent(s)
	vehicle.global_position = spot + Vector3.UP * 0.2
	vehicle.look_at(spot + along, Vector3.UP)
	_ch5.finale.vehicle = vehicle
	_ch5.finale.impacted = true
	_ch5.finale._play_end_beat()
	var cutscenes: CutscenePlayer = CutscenePlayer.ensure(_ch5.finale)
	cutscenes.finished.connect(func(_id: StringName, _skipped: bool) -> void: get_tree().quit())


func _process(_delta: float) -> void:
	if _ch5 != null and _ch5.car.vehicle != null:
		_ch5.car.vehicle.speed = 0.0
