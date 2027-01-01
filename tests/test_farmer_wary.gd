extends GutTest
## The steps between not knowing and hunting (`FarmerWary`): his tune breaks off, he stops and lifts the lantern, he comes
## a step nearer. Whoever does not stir in the dark he lets be.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const YARD: Vector3 = Vector3(60.0, 0.1, -70.0)
const TICK: float = 1.0 / 60.0

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _scenes_before: bool = false
## What he went through: [step, whom].
var _went: Array[int] = []


func after_each() -> void:
	if _level != null:
		CutscenePlayer.enabled = _scenes_before
	_level = null


# ---- the rules -------------------------------------------------------------------------------------------------------

func test_the_steps_come_one_after_the_other() -> void:
	assert_eq(FarmerWary.level_of(0.1), FarmerWary.CALM)
	assert_eq(FarmerWary.level_of(0.3), FarmerWary.WARY)
	assert_eq(FarmerWary.level_of(0.6), FarmerWary.NOTICED)
	assert_eq(FarmerWary.level_of(0.85), FarmerWary.NEARLY)


func test_near_he_knows_at_once_across_the_yard_he_needs_time() -> void:
	for solo: bool in [true, false]:
		var fill: float = DifficultyTable.for_players(1 if solo else 4).farmer_sight_seconds
		assert_lt(fill / FarmerWary.rate(4.0, 18.0), 0.5)
		assert_between(fill / FarmerWary.rate(14.0, 18.0), 1.4, 3.0)


func test_still_and_dark_and_not_right_before_him_nobody_stands_out() -> void:
	assert_false(FarmerWary.stands_out(12.0, false, 0.0))
	assert_true(FarmerWary.stands_out(12.0, true, 0.0), "with a torch on")
	assert_true(FarmerWary.stands_out(12.0, false, 1.5), "on the move")
	assert_true(FarmerWary.stands_out(4.0, false, 0.0), "right before him")


func test_who_does_not_stir_is_let_be_and_who_moves_is_not() -> void:
	for stirs: bool in [false, true]:
		var wary: FarmerWary = FarmerWary.new()
		var missed: Array[int] = []
		var meters: Dictionary[int, float] = {5: 0.6}
		wary.missed.connect(func(peer: int) -> void:
			missed.append(peer)
			meters.erase(peer))
		for tick: int in int((FarmerWary.STARES + 0.2) * 60.0):
			wary.tick(TICK, meters, func(_peer: int) -> bool: return stirs)
		assert_eq(missed, [] as Array[int] if stirs else ([5] as Array[int]))
		assert_eq(wary.level, FarmerWary.NOTICED if stirs else FarmerWary.CALM)


func test_once_he_has_stopped_he_looks_for_a_while() -> void:
	var wary: FarmerWary = FarmerWary.new()
	var shows: Callable = func(_peer: int) -> bool: return true
	wary.tick(TICK, {5: 0.6} as Dictionary[int, float], shows)
	wary.tick(TICK, {} as Dictionary[int, float], shows)
	assert_eq(wary.level, FarmerWary.NOTICED, "gone from his sight, he still looks")
	for tick: int in int(FarmerWary.LOOKS_AT_LEAST * 60.0) + 2:
		wary.tick(TICK, {} as Dictionary[int, float], shows)
	assert_eq(wary.level, FarmerWary.CALM)


# ---- in the yard -----------------------------------------------------------------------------------------------------

## The farmer in the yard, looking north, and the player so far before him.
func _meet(ahead: float) -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_farmer = _level.hunters.farmer
	_player.global_position = YARD + Vector3(0.0, 0.1, 60.0)
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_level.hunters.wake_farmer(YARD)
	await wait_physics_frames(3)
	_farmer._patrol_until = INF
	_farmer.rotation.y = 0.0
	_went.clear()
	_farmer.wary.changed.connect(func(level: int, _peer: int) -> void: _went.append(level))
	_player.global_position = YARD + Vector3(0.0, 0.1, -ahead)
	_farmer._places_of.clear()


## Walks the player to and fro across his view until he hunts; returns the seconds.
func _walk_about(seconds: float) -> float:
	var began: float = _farmer._clock
	var last: float = began
	while _farmer._clock - began < seconds:
		if _farmer.is_hunting():
			return _farmer._clock - began
		var is_out: bool = fmod(_farmer._clock - began, 1.4) < 0.7
		_player.global_position.x += (2.4 if is_out else -2.4) * (_farmer._clock - last)
		last = _farmer._clock
		await wait_physics_frames(1)
	return INF


func test_on_the_move_across_the_yard_one_passes_all_steps_before_he_hunts() -> void:
	await _meet(14.0)
	var after: float = await _walk_about(5.0)
	assert_between(after, 1.8, 3.4, "alone one has two or three seconds")
	assert_eq(_went.slice(0, 3), [FarmerWary.WARY, FarmerWary.NOTICED, FarmerWary.NEARLY] as Array[int])
	assert_has(_farmer.throat.heard, "sniffing")


func test_right_before_him_there_is_no_time() -> void:
	await _meet(4.0)
	assert_lt(await _walk_about(2.0), 0.6)


func test_he_lets_a_statue_in_the_dark_be() -> void:
	await _meet(10.0)
	watch_signals(_farmer)
	await wait_until(func() -> bool: return _farmer.wary_level >= FarmerWary.NOTICED, 4.0)
	assert_eq(_farmer.wary_level, FarmerWary.NOTICED)
	var where: Vector3 = _farmer.global_position
	await wait_physics_frames(40)
	assert_gt(_farmer.rig().show_light, 0.5, "the lantern is up")
	assert_gt(_player.hiding.strain, 0.0, "the heart is in the ears")
	await wait_until(func() -> bool: return _farmer.wary_level == FarmerWary.CALM, 6.0)
	assert_false(_farmer.is_hunting())
	assert_signal_emit_count(_farmer, "near_miss", 1)
	assert_has(_farmer.throat.heard, "grunt_low")
	assert_lt(_farmer.global_position.distance_to(where), FarmsteadFarmer.CREEPS + 0.6, "a step or two, no more")
	await wait_physics_frames(90)
	assert_eq(_farmer.wary_level, FarmerWary.CALM, "he does not look at the same post again")
	assert_eq(_player.hiding.strain, 0.0)


func test_who_stirs_under_his_eyes_is_hunted() -> void:
	await _meet(10.0)
	await wait_until(func() -> bool: return _farmer.wary_level >= FarmerWary.NOTICED, 4.0)
	assert_lt(await _walk_about(2.0), 1.6)


func test_out_of_his_sight_again_he_goes_on() -> void:
	await _meet(14.0)
	await wait_until(func() -> bool:
		_player.global_position.x += 1.5 / 60.0
		return _farmer.wary_level >= FarmerWary.NOTICED, 4.0)
	watch_signals(_farmer)
	_player.global_position = YARD + Vector3(0.0, 0.1, 60.0)
	await wait_until(func() -> bool: return _farmer.wary_level == FarmerWary.CALM, 4.0)
	assert_eq(_farmer.wary_level, FarmerWary.CALM)
	assert_signal_emitted(_farmer, "near_miss")


func test_crouched_in_the_dark_he_sees_nobody_at_twelve_metres() -> void:
	await _meet(12.0)
	var stance: Stance = _player.get_node(^"%Stance") as Stance
	assert_true(_farmer._has_line_of_sight(_player))
	stance.is_crouched = true
	assert_false(_farmer._has_line_of_sight(_player))
	(_player.get_node(^"%Flashlight") as Flashlight).is_on = true
	assert_true(_farmer._has_line_of_sight(_player), "a torch gives one away")


func test_he_turns_to_what_he_has_heard() -> void:
	await _meet(60.0)
	NoiseSystem.report(YARD + Vector3(18.0, 0.0, 0.0), 30.0, NoiseSystem.Kind.ITEM)
	assert_eq(_farmer.state, Zorka.State.ALERT)
	await wait_physics_frames(50)
	assert_gt((-_farmer.global_basis.z).dot(Vector3.RIGHT), 0.7, "not with his back to it")


func test_when_he_breaks_off_the_bell_in_the_corn_stops_too() -> void:
	await _meet(60.0)
	var hunters: FarmHunters = _level.hunters
	hunters._prowl(TICK, [_player] as Array[Player])
	assert_true(hunters.cow.voice.ghost.is_finite())
	_farmer._apply_wary(FarmerWary.WARY, 1)
	hunters._prowl(TICK, [_player] as Array[Player])
	assert_false(hunters.cow.voice.ghost.is_finite())
