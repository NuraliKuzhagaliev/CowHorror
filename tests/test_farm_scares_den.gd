extends GutTest
## The match in his den (docs/SCARES.md, S14): he is there only when he has walked there himself, he lets them come, he gets up once an evening,
## counts, and only then hunts; refused he does the same without a blow; waited out he is only the farmer again.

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
	Settings.scares = Settings.Scares.FULL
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


## The key is taken, the match burns down, and he has begun to count.
func _counts() -> void:
	await _sits()
	_player.global_position = _belt._den + Vector3(-0.6, -0.9, -0.4)
	_belt.taken.emit(_player)
	await wait_until(func() -> bool: return _scares.lurk.step == DenLurk.Step.COUNTS, 6.0)
	assert_eq(_scares.lurk.step, DenLurk.Step.COUNTS)


## So long before he is done with it.
func _count_nearly_over(left: float = 0.3) -> void:
	_scares.lurk._burns_for = DenLurk.count_seconds() - left
	_scares.lurk._knocked = DenLurk.KNOCKS + 1


func _friend(at: Vector3) -> Player:
	var friend: Player = PLAYER.instantiate()
	friend.name = "7"
	add_child_autofree(friend)
	friend.set_multiplayer_authority(7)
	friend.set_physics_process(false)
	friend.global_position = at
	return friend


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
	assert_eq(_scares.lurk.step, DenLurk.Step.COUNTS, "and he does not run after them")
	assert_false(_farmer.is_hunting())
	assert_true(_scares.director.is_free() and not _scares._is_free(), "nothing else comes meanwhile")
	_count_nearly_over()
	await wait_until(func() -> bool: return _farmer.is_hunting(), 2.0)
	assert_true(_farmer.is_hunting(), "now it is the chase")
	assert_false(_scares.lurk.is_on())
	assert_true(_scares.lurk._lamp.visible)
	assert_true(_farmer.rig().keeps_light, "he brings his light")
	assert_null(_player.carrier)
	_belt.at = UndergroundRules.KeyAt.DEN
	_farmer._enter(Zorka.State.PATROL, 0.0)
	_scares._on_left_in_den()
	assert_false(_scares.lurk.is_wanted(), "once an evening")


## A crawl of 45 metres takes them 32 s and him 17: without these seconds nobody gets out (measured with a real player: tools/qa, den_run).
func test_he_counts_long_enough_for_a_runner_and_one_too_many() -> void:
	assert_between(DenLurk.count_seconds(), 15.0, 18.0)
	assert_almost_eq(DenLurk.knock_at(1) - DenLurk.knock_at(0), DenLurk.KNOCK_EVERY, 0.001)
	assert_almost_eq(DenLurk.knock_at(DenLurk.KNOCKS) - DenLurk.knock_at(DenLurk.KNOCKS - 1), DenLurk.ONE_MORE_AFTER, 0.001, "the last one comes when it seems over")
	assert_eq(DenLurk._knocks_until(DenLurk.count_seconds()), DenLurk.KNOCKS + 1)
	await _counts()
	_player.global_position = Vector3(33.5, -2.95, -59.95)
	_scares.lurk._burns_for = DenLurk.FIRST_KNOCK - 0.1
	_scares.lurk._knocked = 0
	await wait_seconds(0.3)
	assert_eq(_scares.lurk._knocked, 1)
	assert_gt(_scares.lurk.knuckles_at().y, _farmer.global_position.y + 1.5, "at the ceiling")


func test_whoever_stays_is_his() -> void:
	await _counts()
	_count_nearly_over()
	await wait_until(func() -> bool: return _player.carrier != null, 3.0)
	assert_not_null(_player.carrier)


func test_he_goes_for_the_friend_who_stayed_before_the_one_who_ran() -> void:
	await _counts()
	_player.global_position = Vector3(40.0, -2.95, -60.0)
	_friend(Vector3(26.0, -2.95, -57.0))
	_count_nearly_over()
	await wait_until(func() -> bool: return _farmer.is_hunting() or _farmer.state == Zorka.State.HOLD, 2.0)
	assert_eq(_farmer.selector.current, 7)


func test_he_does_not_go_for_somebody_in_a_cage_or_dead() -> void:
	await _counts()
	_player.global_position = Vector3(40.0, -2.95, -60.0)
	_player.is_dead = true
	_count_nearly_over()
	await wait_until(func() -> bool: return not _scares.lurk.is_on(), 2.0)
	assert_false(_scares.lurk.is_on())
	assert_false(_farmer.is_hunting())
	_player.is_dead = false


func test_hidden_meanwhile_they_are_not_found_at_once() -> void:
	await _counts()
	var spot: HideSpot = _level.find_children("HideUgNicheWest*", "", true, false)[0] as HideSpot
	_player.global_position = spot.global_position
	spot._on_interacted(_player)
	await wait_until(func() -> bool: return _player.hiding.is_hidden(), 2.0)
	assert_true(_player.hiding.is_hidden())
	_count_nearly_over()
	await wait_until(func() -> bool: return not _scares.lurk.is_on(), 2.0)
	await wait_seconds(0.5)
	assert_false(_farmer.is_hunting())
	assert_null(_player.carrier)


func test_a_checkpoint_or_a_leaver_ends_the_count() -> void:
	await _counts()
	_scares.set_state(_scares.get_state())
	assert_false(_scares.lurk.is_on())
	assert_false(_farmer.is_lurking())
	assert_false(_farmer.is_hunting())


func test_whoever_leaves_while_he_counts_is_forgotten() -> void:
	await _counts()
	_player.free()
	_count_nearly_over()
	await wait_until(func() -> bool: return not _scares.lurk.is_on(), 2.0)
	assert_false(_scares.lurk.is_on())
	assert_false(_farmer.is_hunting())


## Somebody who joins sees him where he is in it, and hears only what is still to come.
func test_a_late_one_sees_him_in_the_middle_of_it() -> void:
	await _counts()
	_scares.lurk._apply_step(DenLurk.Step.COUNTS, 1, DenLurk.knock_at(4) + 0.2)
	assert_eq(_scares.lurk._knocked, 5)
	assert_eq(_scares.lurk.step, DenLurk.Step.COUNTS)


func test_in_the_soft_mode_he_stays_by_his_chair() -> void:
	Settings.scares = Settings.Scares.SOFT
	await _sits()
	_player.global_position = _belt._den + Vector3(-0.6, -0.9, -0.4)
	_belt.taken.emit(_player)
	await wait_until(func() -> bool: return _scares.lurk.step == DenLurk.Step.UP, 3.0)
	await wait_seconds(0.3)
	var soft: float = _farmer.to_global(_farmer.rig().face()).distance_to(_player.view_transform().origin)
	assert_gt(_farmer.rig().stands_back, 0.4, "on this machine only")
	assert_gt(soft, 1.7)
	Settings.scares = Settings.Scares.FULL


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


## Too soon after another hit: no blow and nobody is seized, but a match burns, and they have the same seconds.
func test_refused_he_lights_a_match_and_counts_all_the_same() -> void:
	await _sits()
	_player.global_position = _belt._den + Vector3(-0.6, -0.9, -0.4)
	_scares._since_hit = 5.0
	_belt.taken.emit(_player)
	assert_false(_scares.director.is_playing())
	assert_eq(_scares.lurk.step, DenLurk.Step.MATCH)
	assert_true(_scares.lurk._flame.visible)
	assert_false(_farmer.is_hunting())
	await wait_seconds(DenMatch.COUNTS_AT - 0.4)
	assert_eq(_scares.lurk.step, DenLurk.Step.MATCH, "as long as the scare itself: the same start")
	await wait_until(func() -> bool: return _scares.lurk.step == DenLurk.Step.COUNTS, 2.0)
	assert_eq(_scares.lurk.step, DenLurk.Step.COUNTS)
	assert_null(_player.carrier)
	assert_eq(_scares._since_hit > 5.0, true, "it has not counted as a hit")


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
