extends GutTest
## The coat upstairs (docs/SCARES.md, S11): twice it is a coat; he hangs there only when he has come up himself and nobody sees it; whoever goes by him
## then has him behind them, with a second to run; and one evening has the coat or the hand from the hollow, never both.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _farmer: FarmsteadFarmer
var _hook: CoatHook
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
	_hook = _scares.hook
	_player = PLAYER.instantiate()
	add_child_autofree(_player)
	_player.set_physics_process(false)
	_far()
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.story.phase = FarmsteadStory.Phase.KEY
	_scares.set_physics_process(false)
	_scares.one_of_two = CoatComesOff.ID
	_scares._since_hit = 500.0
	# The story's own scare of this phase is noted first.
	await wait_physics_frames(2)
	ScareDirector.rhythm.advance(1200.0)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()


func _far() -> void:
	_player.global_position = Vector3(90.0, 0.1, -20.0)


## So far along the corridor from the hook, looking on that way.
func _by_it(x: float, looks: float = 1.0) -> void:
	_player.global_position = CoatHook.FLOOR + Vector3(x, 0.05, 1.5)
	_player.rotation.y = -PI / 2.0 * signf(looks)
	await wait_process_frames(3)
	_scares._watch_the_coat(FarmsteadScares.LOOK_EVERY)


func _twice_by_it() -> void:
	for time: int in 2:
		await _by_it(-4.0)
		await _by_it(0.0)
		await _by_it(4.0)
	_far()


func _he_hangs() -> void:
	_farmer.activate(CoatHook.FLOOR + Vector3(1.0, 0.05, 1.4))
	await wait_physics_frames(3)
	for time: int in 40:
		_scares._watch_the_coat(FarmsteadScares.LOOK_EVERY)
		if _hook.is_on():
			return
		await wait_physics_frames(3)


func test_twice_it_is_a_coat() -> void:
	await _by_it(0.0)
	assert_eq(_scares._by_coat, 1)
	await _by_it(0.3)
	assert_eq(_scares._by_coat, 1, "still the same time")
	_far()
	await _he_hangs()
	assert_false(_hook.is_on())
	assert_true(_hook._coat.visible)
	assert_true(_farmer.visible)


func test_the_third_time_it_is_him_and_then_he_runs() -> void:
	await _twice_by_it()
	assert_eq(_scares._by_coat, 2)
	await _he_hangs()
	assert_eq(_hook.step, CoatHook.Step.HANGS)
	assert_true(_hook._likeness.visible)
	assert_false(_hook._coat.visible)
	assert_false(_farmer.visible)
	assert_true(_farmer.is_lurking())
	await _by_it(-3.0)
	assert_false(_scares.director.is_playing(), "not before they are by him")
	await _by_it(-1.2)
	assert_false(_scares.director.is_playing(), "they see him: it is a coat")
	await _by_it(1.4)
	assert_eq(_scares.director.playing(), CoatComesOff.ID)
	_player.global_position += Vector3(6.0, 0.0, 0.0)
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 4.0)
	assert_false(_hook.is_on())
	assert_true(_farmer.visible)
	assert_eq(_farmer.state, Zorka.State.CHASE)
	assert_lt(_farmer.global_position.distance_to(CoatHook.FLOOR), 3.0, "from where he hung")
	assert_false(_scares.may_coat(), "once an evening")


func test_he_does_not_do_it_before_anybodys_eyes() -> void:
	await _twice_by_it()
	_farmer.activate(CoatHook.FLOOR + Vector3(1.0, 0.05, 1.4))
	await wait_physics_frames(2)
	_player.global_position = CoatHook.FLOOR + Vector3(4.4, 0.05, 1.5)
	await wait_process_frames(2)
	assert_false(_hook.may_hang([_player]))
	_far()
	await wait_process_frames(2)
	assert_true(_hook.may_hang([_player]))
	_farmer.global_position.y = 0.6
	assert_false(_hook.may_hang([_player]), "he is downstairs")


func test_nobody_comes_and_he_goes_on_with_his_round() -> void:
	await _twice_by_it()
	await _he_hangs()
	assert_true(_hook.is_on())
	_hook._waited = FarmScareRules.NUMBERS[&"coat_waits"] + 1.0
	_scares._watch_the_coat(FarmsteadScares.LOOK_EVERY)
	assert_false(_hook.is_on())
	assert_true(_farmer.visible)
	assert_false(_farmer.is_lurking())


func test_one_evening_has_one_of_the_two_and_the_next_the_other() -> void:
	assert_true(_scares.may_coat() == false and _scares.one_of_two == CoatComesOff.ID)
	var state: Dictionary = _scares.get_state()
	state["by_coat"] = 2
	_scares.one_of_two = AselNiche.ID
	_scares.set_state(state)
	assert_eq(_scares.one_of_two, CoatComesOff.ID, "a checkpoint does not choose anew")
	assert_eq(_scares._by_coat, 2)
	_scares.set_state({"one_of_two": "something", "by_coat": NAN})
	assert_eq(_scares.one_of_two, CoatComesOff.ID)
	assert_eq(_scares._by_coat, 0)
	assert_false(_scares.may_niche(_scares._niche.hollows["hide_ug_niche_hangar"]))
	_scares.director.memory._seen = PackedStringArray([CoatComesOff.ID])
	assert_eq(_scares.the_older_of_two(), AselNiche.ID)
	_scares.director.memory._seen = PackedStringArray([CoatComesOff.ID, AselNiche.ID])
	assert_eq(_scares.the_older_of_two(), CoatComesOff.ID)


func test_the_way_past_it_is_free() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.45
	body.height = 1.7
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	for x: float in [-1.0, 0.0, 1.0]:
		query.transform = Transform3D(Basis.IDENTITY, CoatHook.FLOOR + Vector3(x, 0.95, 1.4))
		assert_eq(space.intersect_shape(query).size(), 0, "at %.1f" % x)


## Something else has hit them since he went up there: he hangs on, and what was counted meanwhile does not come due later.
func test_right_after_another_hit_he_stays_a_coat() -> void:
	await _twice_by_it()
	await _he_hangs()
	_scares.director._note("asel_wardrobe", ScareRhythm.Kind.MEDIUM, 1)
	await _by_it(-1.2)
	await _by_it(1.4)
	assert_false(_scares.director.is_playing(), "not two running")
	assert_true(_hook.is_on())
	ScareDirector.rhythm.advance(1200.0)
	_scares._watch_the_coat(FarmsteadScares.LOOK_EVERY)
	assert_false(_scares.director.is_playing(), "nor out of nothing, a while later")
	_far()
	_scares._watch_the_coat(FarmsteadScares.LOOK_EVERY)
	await _by_it(-1.2)
	await _by_it(1.4)
	assert_eq(_scares.director.playing(), CoatComesOff.ID, "whoever goes by him again has him")


func test_he_is_in_one_place() -> void:
	var lost: LostThings = _level.lost
	_farmer.activate(CoatHook.FLOOR + Vector3(1.0, 0.05, 1.4))
	assert_true(lost._is_he_free())
	await _twice_by_it()
	await _he_hangs()
	assert_true(_hook.is_on())
	assert_false(lost._is_he_free(), "as a coat he tidies nothing up")
	_hook.stop()
	assert_true(lost._is_he_free())
	_scares.lurk.go_there()
	assert_false(lost._is_he_free(), "on his way to his den neither")
	_scares.lurk.stop()
	assert_true(lost._is_he_free())


func test_the_level_goes_while_he_hangs_or_comes_off() -> void:
	await _twice_by_it()
	await _he_hangs()
	await _by_it(-1.2)
	await _by_it(1.4)
	assert_eq(_scares.director.playing(), CoatComesOff.ID)
	_level.free()
	await wait_process_frames(2)
	assert_almost_eq(AudioMix.hush(), 0.0, 0.01)
	assert_engine_error_count(0)


func test_in_the_soft_mode_his_face_stays_further_off() -> void:
	var faces: Array[float] = []
	for mode: int in [Settings.Scares.FULL, Settings.Scares.SOFT]:
		Settings.scares = mode
		_hook.show_step(CoatHook.Step.REACHES)
		var eyes: Vector3 = CoatHook.FLOOR + Vector3(1.4, 1.65, 1.5)
		for tick: int in 60:
			_hook.reach_for(eyes, CoatHook.COMES_AFTER + CoatHook.COMES_FOR)
			await wait_process_frames(1)
		faces.append(_hook._head().distance_to(eyes))
		_hook.show_step(CoatHook.Step.COAT)
	Settings.scares = Settings.Scares.FULL
	gut.p("his head from the eyes: %.2f m, soft %.2f m" % faces)
	assert_gt(faces[1], faces[0] * 1.6)
