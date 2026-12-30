extends GutTest
## A level that is taken away takes everything with it without a word from the renderer. A mesh asks for its materials once
## more on the way out, and one that was the last to hold a material of its own has already let go of it
## (`OwnPaint.give`).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")


class Ear:
	extends Logger
	var heard: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, _why: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		if code.contains("\"material\" is null"):
			heard += 1


var _ear: Ear


func before_each() -> void:
	_ear = Ear.new()
	OS.add_logger(_ear)


func after_each() -> void:
	OS.remove_logger(_ear)


func test_the_farm_after_its_last_scene_goes_in_silence() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 2.2)
	await wait_physics_frames(3)
	var finale: FarmFinale = level.get(&"finale") as FarmFinale
	var truck: PickupTruck = (level.get(&"pickup") as FarmPickup).vehicle as PickupTruck
	(level.get(&"story") as Node).set_physics_process(false)
	truck.occupants[0] = 1
	player.vehicle = truck
	player.seat = 0
	truck.set_engine(Vehicle.EngineState.RUNNING)
	for mark: String in ["trigger_farm_exit", "marker_exit_stall"]:
		truck.global_position = SteppeKit.marker(level.get(&"farm") as Node3D, mark) + Vector3(1.0, 0.4, 0.0)
		finale.tick(0.1, true)
	finale.show.clock = FarmFinaleShow.TORN - 0.3
	await wait_seconds(0.5)
	finale.show.clock = FarmFinaleShow.STRIKE - 0.05
	finale.tick(60.0, true)
	await wait_seconds(0.3)
	finale.show.clock = FarmFinaleShow.UPRIGHT_AGAIN - 0.1
	await wait_seconds(0.3)
	finale.show._show_dark(true)
	# In the game her models stay in the memory from chapter 1 on.
	var models: Array[PackedScene] = []
	for file: String in ZorkaClips.MODEL_FILES.values():
		models.append(load(ZorkaClips.MODEL_DIR + file) as PackedScene)
	await wait_seconds(0.2)
	_ear.heard = 0
	player.free()
	assert_eq(_ear.heard, 0, "the player's body")
	level.free()
	assert_eq(_ear.heard, 0, "the farm")
	assert_gt(models.size(), 1)
