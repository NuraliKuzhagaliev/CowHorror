extends GutTest
## The match in his den (docs/SCARES.md, S14): he is there only when he has walked there himself, he lets them come, he gets up once an evening
## and then hunts whoever has the key; refused or waited out he is only the farmer again.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _farmer: FarmsteadFarmer
var _belt: BeltKey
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
	_belt = _level.under.belt
	_player = PLAYER.instantiate()
	add_child_autofree(_player)
	_player.set_physics_process(false)
	_player.global_position = Vector3(90.0, 0.1, -20.0)
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.under.set_physics_process(false)
	_level.under._apply_stage(UndergroundRules.Stage.OPEN, true)
	_level.story.phase = FarmsteadStory.Phase.KEY
	_farmer.set_gaunt(true)
	_farmer.activate(DenLurk.SEAT + Vector3(-0.4, 0.05, -0.2))
	_belt.at = UndergroundRules.KeyAt.DEN
	_scares._since_hit = 500.0
	ScareDirector.rhythm.advance(1200.0)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()


func _sits() -> void:
	_scares._on_left_in_den()
	await wait_until(func() -> bool: return _scares.lurk.step == DenLurk.Step.SITS, 4.0)
	assert_eq(_scares.lurk.step, DenLurk.Step.SITS)


func test_he_goes_there_on_his_own_feet() -> void:
	_farmer.global_position = DenLurk.SEAT + Vector3(-2.6, 0.05, -1.0)
	_farmer.reset_physics_interpolation()
	_scares._on_left_in_den()
	await wait_seconds(0.3)
	assert_eq(_scares.lurk.step, DenLurk.Step.OFF, "not yet there")
	assert_gt(_farmer.global_position.distance_to(DenLurk.SEAT), 1.0, "nobody puts him there")
	await wait_until(func() -> bool: return _scares.lurk.step == DenLurk.Step.SITS, 12.0)
	assert_eq(_scares.lurk.step, DenLurk.Step.SITS)
	assert_false(_scares.lurk._lamp.visible, "he has put the lamp out")


func test_he_lets_them_come_and_hears_nothing() -> void:
	await _sits()
	_player.global_position = DenLurk.SEAT + Vector3(-3.6, 0.1, 0.0)
	_farmer._on_noise(_player.global_position, 30.0, 0, 1)
	await wait_seconds(0.6)
	assert_eq(_farmer.state, Zorka.State.PATROL)
	assert_true(_scares.lurk.is_on())


func test_the_key_off_its_place_and_he_gets_up_once_an_evening() -> void:
	await _sits()
	_player.global_position = _belt._den + Vector3(-0.6, -0.9, -0.4)
	_belt.taken.emit(_player)
	assert_eq(_scares.director.playing(), DenMatch.ID)
	await wait_seconds(0.6)
	assert_eq(_scares.lurk.step, DenLurk.Step.MATCH)
	assert_eq(_farmer.state, Zorka.State.PATROL, "he takes his time")
	await wait_until(func() -> bool: return _scares.lurk.step == DenLurk.Step.UP, 3.0)
	assert_gt(_farmer.global_position.distance_to(_player.global_position), DenLurk.KEEPS_OFF - 0.35, "he does not touch them")
	# They run.
	_player.global_position = Vector3(25.05, -2.95, -52.0)
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 4.0)
	assert_false(_scares.lurk.is_on())
	assert_true(_scares.lurk._lamp.visible)
	assert_true(_farmer.is_hunting(), "and from here on it is the chase")
	assert_null(_player.carrier)
	_belt.at = UndergroundRules.KeyAt.DEN
	_farmer._enter(Zorka.State.PATROL, 0.0)
	_scares._on_left_in_den()
	assert_false(_scares.lurk.is_wanted(), "once an evening")


func test_a_torch_on_him_does_it_too() -> void:
	await _sits()
	_player.global_position = DenLurk.SEAT + Vector3(-3.0, 0.05, -1.6)
	var to: Vector3 = DenLurk.SEAT + Vector3.UP * 1.3 - _player.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	await wait_seconds(0.9)
	assert_false(_scares.director.is_playing(), "in the dark nobody sees him")
	(_player.get_node(^"%Flashlight") as Flashlight).is_on = true
	await wait_until(func() -> bool: return _scares.director.is_playing(), 2.0)
	assert_eq(_scares.director.playing(), DenMatch.ID)


func test_refused_he_only_gets_up() -> void:
	await _sits()
	_scares._since_hit = 5.0
	_belt.taken.emit(_player)
	assert_false(_scares.director.is_playing())
	assert_false(_scares.lurk.is_on())


func test_he_does_not_wait_for_ever_and_a_loaded_game_finds_him_elsewhere() -> void:
	await _sits()
	_scares.lurk._waited = FarmScareRules.NUMBERS[&"match_waits"]
	await wait_seconds(0.3)
	assert_false(_scares.lurk.is_on())
	await _sits()
	_scares.set_state(_scares.get_state())
	assert_false(_scares.lurk.is_on())
	assert_false(_scares.lurk.is_wanted())


func test_whoever_leaves_the_game_in_the_middle_leaves_nothing_behind() -> void:
	await _sits()
	_player.global_position = _belt._den + Vector3(-0.6, -0.9, -0.4)
	_belt.taken.emit(_player)
	await wait_seconds(0.5)
	_player.free()
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 2.0)
	assert_false(_scares.director.is_playing())
	assert_false(_scares.lurk.is_on())
	assert_false(_scares.lurk._flame_light.visible)
