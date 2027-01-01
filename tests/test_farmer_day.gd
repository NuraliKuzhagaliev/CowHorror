extends GutTest
## His day on the farm (`FarmerDay`, `WorkShow`): always the same round, and the noise of it is the team's cover.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FAR_OFF: Vector3 = Vector3(76.0, 0.1, 20.0)
const CHOP: FarmerDay.Job = FarmerDay.Job.CHOP

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _scenes_before: bool = false


func after_each() -> void:
	if _level != null:
		CutscenePlayer.enabled = _scenes_before
		Engine.time_scale = 1.0
	_level = null


# ---- the rules -------------------------------------------------------------------------------------------------------

func _round_of(parts: int, is_caged: bool, count: int) -> Array[FarmerDay.Job]:
	var day: FarmerDay = FarmerDay.new()
	day.begin()
	day.parts = parts
	var done: Array[FarmerDay.Job] = []
	for index: int in count:
		day.go_on(is_caged)
		done.append(day.job)
	return done


func test_his_round_is_always_the_same() -> void:
	var one: Array[FarmerDay.Job] = _round_of(0, false, 10)
	assert_eq(one.slice(0, 5), FarmerDay.ROUND)
	assert_eq(one.slice(5), FarmerDay.ROUND)


func test_with_three_parts_in_he_rests_no_more_and_comes_back_to_the_truck() -> void:
	var late: Array[FarmerDay.Job] = _round_of(3, false, 5)
	assert_does_not_have(late, FarmerDay.Job.BED)
	assert_eq(late.count(FarmerDay.Job.TRUCK), 2)
	assert_true(FarmerDay.lurks(FarmerDay.Job.TRUCK, 3))
	assert_false(FarmerDay.lurks(FarmerDay.Job.TRUCK, 2))


func test_while_somebody_sits_in_a_cage_he_has_nothing_to_do_near_it() -> void:
	assert_does_not_have(_round_of(0, true, 10), FarmerDay.Job.TALLY)
	assert_has(_round_of(0, true, 10), CHOP)


func test_over_the_blow_he_hears_a_fifth_and_between_two_blows_everything() -> void:
	var first: Vector3 = FarmerDay.BEATS[CHOP]
	assert_eq(FarmerDay.cover(CHOP, first.x + 0.1), FarmerDay.OVER_A_BLOW)
	assert_eq(FarmerDay.cover(CHOP, first.x - 0.2), FarmerDay.OVER_A_BLOW, "a moment early counts")
	assert_eq(FarmerDay.cover(CHOP, first.x + 1.3), 1.0)
	assert_eq(FarmerDay.cover(CHOP, 0.0), 1.0, "nothing yet")
	assert_eq(FarmerDay.cover(CHOP, first.x + first.y * 5.0 + 0.3), FarmerDay.OVER_A_BLOW)
	assert_eq(FarmerDay.cover(CHOP, FarmerDay.SECONDS[CHOP] + 3.0), 1.0, "after the last one")
	assert_eq(FarmerDay.cover(FarmerDay.Job.NONE, 3.0, true), FarmerDay.OVER_THE_TUNE)
	assert_eq(FarmerDay.cover(FarmerDay.Job.TALLY, 2.1), 1.0, "a piece of chalk covers nobody")


func test_every_job_ends_after_its_last_beat() -> void:
	for job: FarmerDay.Job in FarmerDay.BEATS:
		var beats: Vector3 = FarmerDay.BEATS[job]
		assert_gt(FarmerDay.SECONDS[job], beats.x + beats.y * (beats.z - 1.0), str(job))
		assert_eq(FarmerDay.beats_by(job, FarmerDay.SECONDS[job]), int(beats.z))


func test_the_axe_is_down_at_the_blow_and_high_before_it() -> void:
	var at: float = FarmerDay.BEATS[CHOP].x + FarmerDay.BEATS[CHOP].y * 3.0
	assert_almost_eq(WorkShow.raised(at - 0.001), 0.0, 0.05)
	assert_almost_eq(WorkShow.raised(at + 0.2), 0.0, 0.01, "it sticks in the wood")
	assert_almost_eq(WorkShow.raised(at - 0.3), 1.0, 0.01)


func test_out_of_breath_he_goes_home_and_then_on_with_his_round() -> void:
	var day: FarmerDay = FarmerDay.new()
	day.begin()
	day.go_on(false)
	day.give_up(40.0)
	assert_eq(day.job, FarmerDay.Job.WINDED)
	day.leave_it()
	assert_eq(day.job, FarmerDay.Job.BED, "chased up again he is not out of breath twice")
	assert_eq(day.seconds(), 40.0)
	day.go_on(false)
	assert_eq(day.job, FarmerDay.Job.TALLY)


# ---- on the farm -----------------------------------------------------------------------------------------------------

func _begin(at: Vector3) -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_farmer = _level.hunters.farmer
	_player.global_position = FAR_OFF
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_level.hunters.wake_farmer(at)
	_farmer.keep_day(true)
	await wait_physics_frames(3)


func _at_the_block() -> void:
	await _begin(FarmerDay.PLACES[CHOP] + Vector3.UP * 0.1)
	await wait_until(func() -> bool: return _farmer.work.job == CHOP, 4.0)
	assert_eq(_farmer.work.job, CHOP)


## Until so long after (or before) his next blow.
func _wait_for_blow(off: float) -> void:
	await wait_until(func() -> bool:
		var since: float = FarmerDay.since_beat(CHOP, _farmer.work.clock)
		return _farmer.work.clock > 2.0 and since >= off and since < off + 0.12, 6.0)


func test_every_place_of_his_day_can_be_reached() -> void:
	await _begin(FarmHunters.REST_AT)
	# The navigation map is put together beside the game: on a busy computer that takes longer than three frames.
	await wait_until(func() -> bool: return _farmer.can_get_to(FarmerDay.PLACES[CHOP]), 4.0)
	for job: FarmerDay.Job in FarmerDay.PLACES:
		assert_true(_farmer.can_get_to(FarmerDay.PLACES[job]), str(job))


func test_he_goes_his_round_by_himself() -> void:
	await _begin(FarmerDay.PLACES[CHOP] + Vector3(-2.0, 0.1, 0.0))
	var done: Array[FarmerDay.Job] = []
	_farmer.work_begun.connect(func(job: FarmerDay.Job) -> void: done.append(job))
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	for index: int in 6:
		await wait_until(func() -> bool: return done.size() > index, 8.0)
		var seconds: float = _farmer.day.seconds() if _farmer.day.is_at_it else 0.0
		await wait_until(func() -> bool: return not _farmer.day.is_at_it, seconds + 2.0)
		_farmer.day.strolls = false
		# The long way there he is spared (tools/farmer/measure_day.gd walks all of it).
		_farmer.snap_to(FarmerDay.PLACES[_farmer.day.job] + Vector3.UP * 0.1, 0.0)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	assert_eq(done.slice(0, 5), FarmerDay.ROUND)
	assert_eq(done.back(), CHOP, "and again")
	for sound: String in ["chop", "bed_springs", "sit_groan", "chalk", "bucket_pour", "knock_hood"]:
		assert_has(_farmer.throat.heard, sound)
	assert_eq(_farmer.work.strokes, WorkShow.OLD_STROKES + 5, "one more gate on the wall")


func test_the_wheel_is_heard_between_two_blows_and_not_on_one() -> void:
	await _at_the_block()
	watch_signals(_farmer)
	var wheel: Vector3 = FarmPickup.POINTS[FarmsteadRules.Step.WHEEL_ON]
	var truck: Vector3 = _level.pickup.vehicle.to_global(wheel)
	var loud: float = FarmsteadRules.STEP_NOISE[FarmsteadRules.Step.WHEEL_ON]
	await _wait_for_blow(0.05)
	NoiseSystem.report(truck, loud, NoiseSystem.Kind.ITEM)
	assert_eq(_farmer.state, Zorka.State.PATROL, "he heard his axe")
	assert_signal_emit_count(_farmer, "deafened", 1)
	await _wait_for_blow(1.1)
	NoiseSystem.report(truck, loud, NoiseSystem.Kind.ITEM)
	assert_eq(_farmer.state, Zorka.State.ALERT, "now he heard the wheel")
	assert_false(_farmer.work.is_on(), "he lets the wood be")


func test_what_he_was_at_he_comes_back_to() -> void:
	await _at_the_block()
	_farmer.investigate(FarmerDay.PLACES[CHOP] + Vector3(3.0, 0.0, 3.0))
	assert_false(_farmer.work.is_on())
	_farmer._enter(Zorka.State.PATROL, 0.0)
	await wait_until(func() -> bool: return _farmer.work.is_on(), 8.0)
	assert_eq(_farmer.work.job, CHOP)


func test_nobody_calls_him_away_from_his_round() -> void:
	await _begin(Vector3(60.0, 0.1, -70.0))
	assert_true(_farmer.keeps_own_day())
	var before: FarmerDay.Job = _farmer.day.job
	_farmer.patrol_towards(FAR_OFF)
	assert_eq(_farmer.day.job, before)
	_farmer.keep_day(false)
	assert_false(_farmer.keeps_own_day())


func test_where_the_director_ends_a_hunt_he_coughs_goes_home_and_sits() -> void:
	await _begin(Vector3(60.0, 0.1, -62.0))
	_player.global_position = _farmer.global_position + Vector3(0.0, 0.0, -9.0)
	_farmer.selector.current = 1
	_farmer._enter(Zorka.State.CHASE, 0.0)
	_farmer.go_backstage(30.0)
	assert_eq(_farmer.state, Zorka.State.PATROL)
	await wait_until(func() -> bool: return _farmer.work.is_winded() and _farmer.work.clock > 1.0, 4.0)
	assert_true(_farmer.work.is_winded())
	assert_gt(_farmer.rig().bow, 0.7, "bent double")
	assert_has(_farmer.throat.heard, "cough_bent")
	assert_false(_farmer.is_hunting(), "he has no eyes for anybody now")
	_player.global_position = FAR_OFF
	await wait_until(func() -> bool: return _farmer.work.job == FarmerDay.Job.BED and _farmer.work.clock > 2.0, 50.0)
	assert_eq(_farmer.work.job, FarmerDay.Job.BED)
	assert_gt(_farmer.rig().sit, 0.9)
	assert_eq(_farmer.day.seconds(), 30.0)


func test_with_somebody_in_his_hands_the_director_changes_nothing() -> void:
	await _begin(Vector3(60.0, 0.1, -70.0))
	_player.global_position = Vector3(61.0, 0.1, -70.0)
	_farmer._catch(_player)
	_farmer.go_backstage(30.0)
	assert_eq(_farmer.state, Zorka.State.HOLD)
	assert_true(_level.carry.is_on())


func test_from_three_parts_on_his_light_is_out_beside_the_truck() -> void:
	await _begin(FarmerDay.PLACES[FarmerDay.Job.TRUCK] + Vector3.UP * 0.2)
	_level.hunters.tune(3)
	_farmer.day.go_on(false)
	assert_eq(_farmer.day.job, FarmerDay.Job.TRUCK)
	await wait_until(func() -> bool: return _farmer.work.is_lurking() and _farmer.work.clock > 1.5, 6.0)
	assert_eq(_farmer.rig().lantern_out, 1.0)
	assert_does_not_have(_farmer.throat.heard, "knock_hood")
	_farmer.keep_day(false)
	await wait_physics_frames(80)
	assert_eq(_farmer.rig().lantern_out, 0.0, "and burns again when he goes")


## Every place he may go to from the cage, and his way from there on: none leads past it again.
func test_no_way_of_his_leads_back_past_the_cage() -> void:
	await _begin(Vector3(17.0, 0.1, -64.0))
	var map: RID = _level.hunters.farmer_map
	var from: Vector3 = _farmer.global_position
	assert_true(await wait_until(func() -> bool: return not NavigationServer3D.map_get_path(map, from, FarmerDay.PLACES[CHOP], true).is_empty(), 20.0))
	var bed: Vector3 = _level.cages.bed(0)
	var stops: Array[Vector3] = []
	for job: FarmerDay.Job in FarmerDay.ROUND:
		if FarmerDay.is_open(job, true):
			stops.append(FarmerDay.PLACES[job])
	for index: int in stops.size():
		assert_gt(_nearest_to(bed, map, stops[index], stops[(index + 1) % stops.size()]), 40.0, "his round from %s" % stops[index])
	var goals: int = 0
	for point: Node3D in ZoneRoute.points(get_tree(), FarmsteadFarmer.POINTS, _farmer.zones):
		if point.global_position.distance_to(from) >= FarmsteadFarmer.LEAVES_CAGE:
			goals += 1
			assert_gt(_nearest_to(bed, map, point.global_position, stops[0]), 40.0, "to his work from %s" % point.global_position)
	assert_gt(goals, 10)


func _nearest_to(what: Vector3, map: RID, from: Vector3, to: Vector3) -> float:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
	var near: float = INF
	for index: int in range(1, way.size()):
		near = minf(near, Geometry3D.get_closest_point_to_segment(what, way[index - 1], way[index]).distance_to(what))
	return near


## A busy computer: the map of the farm is not worked out yet when he leaves the cage. He waits for it and then goes where
## he was going, still at a run (he used to give up the way and walk off to his work, seconds late).
func test_he_sets_out_when_his_map_is_ready() -> void:
	await _begin(Vector3(17.0, 0.1, -64.0))
	var map: RID = _level.hunters.farmer_map
	var not_yet: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_active(not_yet, true)
	var region: RID = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, not_yet)
	await wait_physics_frames(2)
	_farmer._agent.set_navigation_map(not_yet)
	_player.global_position = _level.cages.bed(0)
	_level.cages.shut_in(1, 0)
	_farmer._enter(Zorka.State.HOLD, INF)
	_farmer.let_go()
	var from: Vector3 = _farmer.global_position
	await wait_seconds(Zorka.STUCK_SECONDS * 2.0 + 0.5)
	assert_true(_farmer.day.strolls, "he still means to")
	assert_lt(_farmer.global_position.distance_to(from), 0.3, "and does not run into the wall")
	_farmer._agent.set_navigation_map(map)
	await wait_seconds(4.0)
	assert_gt(_farmer.global_position.distance_to(from), 10.0, "off he runs")
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(not_yet)


func test_alone_in_a_cage_one_is_left_alone() -> void:
	await _begin(Vector3(17.0, 0.1, -64.0))
	_player.global_position = _level.cages.bed(0)
	_level.cages.shut_in(1, 0)
	_farmer._enter(Zorka.State.HOLD, INF)
	_farmer.let_go()
	assert_true(_farmer.day.strolls, "away from the cage first")
	var nearest: float = INF
	var away: float = 0.0
	Engine.time_scale = 2.0
	Engine.physics_ticks_per_second = 120
	var let_go_at: float = _farmer._clock
	while away < 60.0:
		await wait_physics_frames(6)
		if _farmer._waits_for_the_map:
			let_go_at = _farmer._clock
		away = _farmer._clock - let_go_at
		if away > 25.0:
			nearest = minf(nearest, _farmer.global_position.distance_to(_player.global_position))
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	assert_gt(nearest, 40.0)
	assert_ne(_farmer.day.job, FarmerDay.Job.TALLY)


func test_who_comes_late_is_told_what_he_is_at() -> void:
	await _at_the_block()
	var other: WorkShow = _farmer.work
	other._apply_work(int(FarmerDay.Job.TALLY), 11.0, 5.2, false, 52)
	assert_eq(other.strokes, 52)
	assert_eq(other._beats, 3, "what was heard before is not heard again")
	other._apply_work(77, 11.0, 0.0, false, 9999)
	assert_false(other.is_on())
	assert_eq(other.strokes, WorkShow.MOST_STROKES)
