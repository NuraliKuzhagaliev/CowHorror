extends GutTest
## The starter (docs/SCARES.md, S15): at the first try his light goes by outside, at the second his palm is on the glass, the third starts; he takes nobody
## meanwhile, and a team he cannot come to unseen hears only the engine.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _farmer: FarmsteadFarmer
var _truck: Vehicle
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	ScareDirector.forget_the_evening()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_scares = _level.scares
	_farmer = _level.hunters.farmer
	_truck = _level.pickup.vehicle
	_player = PLAYER.instantiate()
	add_child_autofree(_player)
	_player.global_position = Vector3(94.0, 0.2, -72.4)
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.under.set_physics_process(false)
	_level.pickup._apply_all(false, FarmsteadRules.Step.values())
	_level.story.phase = FarmsteadStory.Phase.START
	_farmer.activate(Vector3(60.0, 0.1, -20.0))
	_scares._since_hit = 500.0


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()


func _sit() -> void:
	_truck.seat(_player)
	await wait_seconds(0.3)
	_player.rotation.y = -PI / 2.0
	await wait_process_frames(3)
	assert_eq(_truck.driver(), 1)


func _try() -> void:
	_truck._begin_crank()
	await wait_seconds(VehicleRules.CRANK_SECONDS + 0.15)


func test_light_then_palm_then_it_runs() -> void:
	await _sit()
	await _try()
	assert_eq(_scares.glass.step, FarmerAtGlass.Step.PASSES)
	assert_almost_eq(_farmer.global_position.x, FarmerAtGlass.PASSES_FROM.x, 1.0, "it is he himself, outside")
	assert_false(_scares.director.is_playing(), "a light is no scare yet")
	await wait_until(func() -> bool: return _scares.glass.step == FarmerAtGlass.Step.WAITS, 5.0)
	await _try()
	assert_eq(_scares.director.playing(), StarterPalm.ID)
	watch_signals(_player)
	await wait_until(func() -> bool: return _scares.glass.step == FarmerAtGlass.Step.PALM, 2.0)
	assert_lt(_farmer.global_position.distance_to(_truck.to_global(FarmerAtGlass.AT_WINDOW)), 1.0)
	await wait_until(func() -> bool: return _scares.glass.step == FarmerAtGlass.Step.ROUND, 5.0)
	assert_false(_scares.director.is_playing())
	assert_null(_player.carrier, "he takes nobody while he looks in")
	assert_false(_farmer.is_hunting())
	assert_eq(_truck.coughs_left, 0)
	assert_signal_not_emitted(_player, "message_requested", "no words over his face")
	await wait_seconds(FarmerAtGlass.WORDS_AFTER + 0.2)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["VEH_MSG_COUGH"])
	await _try()
	assert_eq(_truck.engine, Vehicle.EngineState.RUNNING, "the third try starts")
	await wait_physics_frames(3)
	assert_false(_scares.glass.is_on(), "and he is the farmer again")


func test_at_once_again_and_he_is_there_too() -> void:
	await _sit()
	await _try()
	await _try()
	assert_eq(_scares.director.playing(), StarterPalm.ID)


func test_whoever_does_not_try_again_is_not_waited_for() -> void:
	await _sit()
	await _try()
	await wait_until(func() -> bool: return _scares.glass.step == FarmerAtGlass.Step.WAITS, 5.0)
	_scares.glass._clock = FarmerAtGlass.WAITS_FOR
	await wait_physics_frames(3)
	assert_false(_scares.glass.is_on())
	await _try()
	assert_false(_scares.director.is_playing(), "the starter works without him")
	await _try()
	assert_eq(_truck.engine, Vehicle.EngineState.RUNNING)


func test_he_does_not_come_when_he_is_seen_or_after_somebody() -> void:
	await _sit()
	assert_true(_scares.may_starter())
	_farmer._enter(Zorka.State.CHASE, 0.0)
	assert_false(_scares.may_starter(), "he is after somebody")
	_farmer._enter(Zorka.State.PATROL, 0.0)
	_farmer.global_position = _player.global_position + Vector3(2.5, 0.0, 1.5)
	assert_false(_scares.may_starter(), "he is right there already")
	_farmer.global_position = Vector3(60.0, 0.1, -20.0)
	_scares._since_hit = 5.0
	assert_false(_scares.may_starter(), "they have just been frightened")
	_scares._since_hit = 500.0
	ScareDirector.evening.append(StarterPalm.ID)
	assert_false(_scares.may_starter(), "once an evening")


func test_a_loaded_game_lets_go_of_him() -> void:
	await _sit()
	await _try()
	assert_true(_farmer.is_lurking())
	_scares.set_state(_scares.get_state())
	assert_false(_farmer.is_lurking())
	assert_eq(_scares._tries, 0)


func test_the_drivers_eyes_come_to_his_face_and_the_soft_mode_leaves_them() -> void:
	var before: Settings.Scares = Settings.scares
	for mode: Settings.Scares in [Settings.Scares.FULL, Settings.Scares.SOFT] as Array[Settings.Scares]:
		Settings.scares = mode
		if _truck.driver() == 0:
			await _sit()
		_truck.coughs_left = 1
		_player.turn_view(0.0, -0.9 - _player.get_pitch())
		_scares.glass.show_step(FarmerAtGlass.Step.WAITS)
		_scares.director.start(StarterPalm.ID, 1)
		await wait_seconds(StarterPalm.FACE_AT + 1.2)
		var eye: Transform3D = _player.view_transform()
		var face: Vector3 = _farmer.to_global(_farmer.rig().face())
		if mode == Settings.Scares.FULL:
			assert_gt((-eye.basis.z).dot(eye.origin.direction_to(face)), 0.9, "they look at him")
			assert_lt(eye.origin.distance_to(face), 0.6, "and he fills the glass")
		else:
			assert_lt(_player.get_pitch(), -0.8, "nobody takes the eyes")
			assert_gt(eye.origin.distance_to(face), 0.68, "and he keeps away")
		await wait_until(func() -> bool: return not _scares.director.is_playing(), 4.0)
		assert_almost_eq(_farmer.rig()._model.position.x, 0.0, 0.001, "he stands where he stood")
		_scares.glass.stop()
		ScareDirector.forget_the_evening()
	Settings.scares = before
