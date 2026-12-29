extends GutTest
## The farmer before a hiding place (`HideVisit`): breathe when he breathes. First the rules alone, then the wardrobe of the
## bedroom on the real farm.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 1.0 / 60.0

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _spot: HideSpot
var _scenes_before: bool = false


func after_each() -> void:
	Input.action_release(&"hold_breath")
	if _level != null:
		CutscenePlayer.enabled = _scenes_before
	_level = null


# ---- the rules -------------------------------------------------------------------------------------------------------

## Plays a whole visit: `holds` says for a step and the seconds since it began whether the breath is held. Returns the visit.
func _play(holds: Callable, breath: float = 1.0, team: int = 1, pants: bool = false) -> HideVisit:
	var visit: HideVisit = HideVisit.new(null, team, false)
	var since: Array[float] = [0.0]
	visit.stepped.connect(func(_step: HideVisit.Step, _seconds: float) -> void: since[0] = 0.0)
	for tick: int in 60 * 40:
		visit.tick(TICK, true, bool(holds.call(visit.step, since[0])), pants, breath)
		since[0] += TICK
		if visit.step in [HideVisit.Step.OPEN, HideVisit.Step.LEAVE]:
			break
	return visit


func test_who_breathes_only_when_he_breathes_is_never_found() -> void:
	for team: int in [1, 2, 3, 4]:
		var visit: HideVisit = _play(func(step: HideVisit.Step, _at: float) -> bool: return step == HideVisit.Step.LISTEN, 1.0, team)
		assert_eq(visit.step, HideVisit.Step.LEAVE, "team of %d" % team)
		assert_eq(visit.doubt, 0.0)
		assert_eq(visit.round_number, HideVisit.ROUNDS)


func test_who_never_holds_is_warned_in_the_first_silence_and_found_in_the_second() -> void:
	var visit: HideVisit = _play(func(_step: HideVisit.Step, _at: float) -> bool: return false)
	assert_eq(visit.step, HideVisit.Step.OPEN)
	assert_eq(visit.round_number, 1, "the first silence only brings his face to the gap")


func test_a_third_of_a_second_late_is_forgiven_a_whole_one_is_not() -> void:
	var late: Callable = func(by: float) -> HideVisit:
		return _play(func(step: HideVisit.Step, at: float) -> bool: return step == HideVisit.Step.LISTEN and at >= by)
	assert_eq((late.call(0.3) as HideVisit).doubt, 0.0)
	assert_eq((late.call(0.3) as HideVisit).step, HideVisit.Step.LEAVE)
	assert_eq((late.call(1.2) as HideVisit).step, HideVisit.Step.OPEN)


func test_out_of_breath_one_is_louder_and_kurt_makes_it_quiet() -> void:
	var usual: float = HideVisit.doubt_after(0.0, 0.5, false, false, 1.0)
	assert_almost_eq(HideVisit.doubt_after(0.0, 0.5, false, true, 1.0), usual * 2.0, 0.001)
	assert_almost_eq(HideVisit.doubt_after(0.0, 0.5, false, false, 0.5), usual * 0.5, 0.001)
	assert_lt(HideVisit.doubt_after(0.6, 0.5, true, false, 1.0), 0.6, "a silence that stays silent calms him")


func test_a_gasp_opens_the_door_and_whom_he_saw_he_does_not_listen_for() -> void:
	var visit: HideVisit = HideVisit.new(null, 1, false)
	visit.tick(TICK, true, true, false, 1.0)
	assert_eq(visit.step, HideVisit.Step.STOP)
	visit.hear()
	assert_eq(visit.step, HideVisit.Step.OPEN)
	var seen: HideVisit = HideVisit.new(null, 1, true)
	seen.tick(TICK, true, true, false, 1.0)
	assert_eq(seen.step, HideVisit.Step.OPEN)


func test_what_he_cannot_get_to_he_lets_be() -> void:
	var visit: HideVisit = HideVisit.new(null, 1, false)
	for tick: int in int(HideVisit.COME_LIMIT * 60.0) + 2:
		visit.tick(TICK, false, true, false, 1.0)
	assert_eq(visit.step, HideVisit.Step.LEAVE)


func test_for_a_long_way_he_takes_the_time_it_needs() -> void:
	assert_eq(HideVisit.comes_within(5.0, 3.0), HideVisit.COME_LIMIT, "near by as ever")
	assert_gt(HideVisit.comes_within(120.0, 3.0), 50.0)
	assert_lt(HideVisit.comes_within(120.0, 3.0), 90.0, "but not for ever")
	assert_true(is_finite(HideVisit.comes_within(120.0, 0.0)))


# ---- the wardrobe ----------------------------------------------------------------------------------------------------

func _open_the_farm(place: NodePath = ^"HideBedroomWardrobe", from: float = 3.0) -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_farmer = _level.hunters.farmer
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_level.carry.by_leg_chance = 0.0
	_spot = _level.get_node(place)
	_player.global_position = _spot.exit_position()
	_spot._apply_enter(1)
	await wait_physics_frames(75)
	_level.hunters.wake_farmer(_spot.exit_position() - _spot.global_basis.z * from)
	await wait_physics_frames(2)


## Holds the breath as `holds` says for the step he is at, until the visit is over one way or the other.
func _sit_through(holds: Callable, seconds: float = 30.0) -> void:
	for tick: int in int(seconds * 60.0):
		var wants: bool = bool(holds.call(_farmer.visit_show.step))
		if wants != Input.is_action_pressed(&"hold_breath"):
			if wants:
				Input.action_press(&"hold_breath")
			else:
				Input.action_release(&"hold_breath")
		await wait_physics_frames(1)
		if _farmer.visit == null:
			return


func test_in_time_with_him_one_is_let_be_and_he_whistles_again() -> void:
	await _open_the_farm()
	watch_signals(_farmer)
	assert_true(_farmer._begin_visit(_spot, false))
	assert_eq(_farmer.state, Zorka.State.CHECK_SPOT)
	await _sit_through(func(step: HideVisit.Step) -> bool: return step == HideVisit.Step.LISTEN)
	assert_eq(_farmer.state, Zorka.State.PATROL)
	assert_false(_level.carry.is_on())
	assert_signal_emitted(_farmer, "visit_survived")
	assert_false(_farmer._begin_visit(_farmer._taken_place_at(_spot.exit_position()), false), "he does not turn round for the same place")
	assert_gt(_farmer._goal.distance_to(_spot.global_position), FarmsteadFarmer.LEAVES_PLACE - 1.0)
	assert_gt((_player.get_node(^"%Stamina") as Stamina).value, 20.0, "somebody rested has breath to spare")
	assert_eq(_player.hiding.strain, 0.0, "the dark at the edges is gone with him")
	for sound: String in ["breath_out", "breath_stop", "hand_wood", "grunt_low"]:
		assert_has(_farmer.throat.heard, sound)


func test_the_breath_held_straight_through_runs_out() -> void:
	await _open_the_farm()
	_farmer._begin_visit(_spot, false)
	await _sit_through(func(_step: HideVisit.Step) -> bool: return true)
	assert_true(_level.carry.is_on(), "he heard the gasp")
	assert_false(_player.hiding.is_in_spot())


func test_his_face_comes_to_the_gap_before_he_opens() -> void:
	await _open_the_farm()
	_farmer._begin_visit(_spot, false)
	await wait_until(func() -> bool: return _farmer.visit == null or (_farmer.visit.round_number == 1 and _farmer.visit.left < 0.3), 12.0)
	assert_not_null(_farmer.visit, "warned, not found yet")
	assert_gt(_farmer.visit_show.doubt, HideVisit.LEANS_FROM)
	var face: Vector3 = _farmer.to_global(_farmer.rig().face())
	assert_lt(face.distance_to(_spot.view_position(0)), 1.1, "eye to eye")
	assert_almost_eq(face.y, _spot.view_position(0).y, 0.35)
	assert_gt((face - _spot.global_position).dot(-_spot.global_basis.z), 0.3, "outside the doors")
	assert_true(_farmer.is_busy(), "a friend may reach for his belt now")


func test_whom_he_saw_climb_in_he_takes_out_at_once() -> void:
	await _open_the_farm()
	_player.hiding.mark_seen_by(_farmer.get_instance_id())
	_farmer._last_known = _spot.exit_position()
	_farmer._enter(Zorka.State.SEARCH, 10.0)
	await wait_physics_frames(2)
	assert_eq(_farmer.state, Zorka.State.CHECK_SPOT, "no roll")
	Input.action_press(&"hold_breath")
	await wait_until(func() -> bool: return _level.carry.is_on(), 6.0)
	assert_true(_level.carry.is_on())
	assert_does_not_have(_farmer.throat.heard, "breath_stop", "he did not listen first")


func test_a_bottle_elsewhere_draws_him_off() -> void:
	await _open_the_farm()
	_farmer._begin_visit(_spot, false)
	await _sit_through(func(step: HideVisit.Step) -> bool: return step == HideVisit.Step.LISTEN, 5.0)
	assert_true(_farmer.visit.is_listening())
	NoiseSystem.report(_spot.global_position + Vector3(-10.0, 0.0, 0.0), 20.0, NoiseSystem.Kind.ITEM)
	assert_eq(_farmer.state, Zorka.State.ALERT)
	assert_null(_farmer.visit)
	assert_false(_farmer.visit_show.is_on())


func test_who_climbs_out_in_front_of_him_is_his() -> void:
	await _open_the_farm()
	_farmer._begin_visit(_spot, false)
	await _sit_through(func(step: HideVisit.Step) -> bool: return step == HideVisit.Step.LISTEN, 4.0)
	_spot._apply_leave(1)
	await wait_until(func() -> bool: return _level.carry.is_on(), 4.0)
	assert_true(_level.carry.is_on())


func test_searching_he_listens_at_a_place_he_comes_by() -> void:
	await _open_the_farm()
	_farmer._last_known = _spot.exit_position()
	_farmer._enter(Zorka.State.SEARCH, 10.0)
	await wait_until(func() -> bool: return _farmer.visit != null, 6.0)
	assert_not_null(_farmer.visit)
	assert_false(_farmer.visit.knows)


func test_what_is_said_and_cut_into_wood_has_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in ["HIM_SCRATCH_WARDROBE", "HIM_GOES"]:
			assert_ne(String(TranslationServer.translate(key)), key, "%s %s" % [locale, key])
	TranslationServer.set_locale(before)
