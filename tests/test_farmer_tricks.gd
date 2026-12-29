extends GutTest
## What players tried to switch the farmer of chapter 2 off (review of 2026-12-29): staying near him, climbing on
## something, standing still again and again, a friend in his face while he listens, stones without end.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7
const YARD: Vector3 = Vector3(60.0, 0.1, -70.0)
const FAR_OFF: Vector3 = Vector3(76.0, 0.1, 20.0)
const CHOP: FarmerDay.Job = FarmerDay.Job.CHOP
## He is at the block, the wall of the garage between them.
const BEHIND_THE_GARAGE: Vector3 = Vector3(91.2, 0.1, -63.4)
const BLOCKS: Vector3 = Vector3(121.5, 1.85, -49.5)
const CART: Vector3 = Vector3(28.0, 1.15, -43.0)

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _director: MonsterDirector
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	_director = add_child_autofree(MonsterDirector.new())
	_director.set_physics_process(false)
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_farmer = _level.hunters.farmer
	_player.global_position = FAR_OFF
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_level.carry.by_leg_chance = 0.0


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60


func _wake(at: Vector3, keeps_day: bool = true) -> void:
	_level.hunters.wake_farmer(at)
	_farmer.keep_day(keeps_day)
	await wait_physics_frames(3)


func _befriend(at: Vector3) -> Player:
	var friend: Player = PLAYER.instantiate()
	friend.name = str(FRIEND)
	friend.set_multiplayer_authority(FRIEND)
	add_child_autofree(friend)
	friend.global_position = at
	return friend


func _team() -> Array[Player]:
	return Graybox.players(get_tree())


func _light(player: Player, on: bool = true) -> void:
	(player.get_node(^"%Flashlight") as Flashlight).is_on = on


## So many seconds of the director in steps of a tenth.
func _direct(seconds: float) -> void:
	for step: int in roundi(seconds * 10.0):
		_director._update_menace(_team(), 0.1)
		_director._apply_peak_rule(0.1)


func _quicker(times: int) -> void:
	Engine.time_scale = times
	Engine.physics_ticks_per_second = 60 * times


# ---- staying near him ------------------------------------------------------------------------------------------------

func test_near_him_behind_a_wall_nothing_tires_him() -> void:
	await _wake(FarmerDay.PLACES[CHOP] + Vector3.UP * 0.1)
	_player.global_position = BEHIND_THE_GARAGE
	await wait_physics_frames(3)
	assert_lt(_player.global_position.distance_to(_farmer.global_position), MonsterDirector.CLOSE_RANGE)
	assert_false(_farmer.sees(1))
	_direct(30.0)
	assert_eq(_director.menace_of(1), 0.0, "he never knew")


func test_a_hunt_lasts_long_enough_to_be_one() -> void:
	await _wake(YARD)
	_farmer.set_physics_process(false)
	_farmer.selector.current = 1
	_farmer._enter(Zorka.State.CHASE, 0.0)
	_director._menace[1] = 100.0
	_direct(MonsterDirector.SHORTEST_HUNT - 1.0)
	assert_eq(_farmer.state, Zorka.State.CHASE, "somebody tense before it began does not end it at once")
	_direct(1.5)
	assert_eq(_farmer.day.job, FarmerDay.Job.WINDED, "then it is enough")


func test_a_friend_he_has_looked_at_does_not_end_the_hunt_for_another() -> void:
	_befriend(FAR_OFF + Vector3(2.0, 0.0, 0.0))
	await _wake(YARD)
	_farmer.set_physics_process(false)
	_farmer.selector.current = 1
	_farmer._enter(Zorka.State.CHASE, 0.0)
	_director._menace[FRIEND] = 100.0
	_direct(16.0)
	assert_eq(_farmer.state, Zorka.State.CHASE)
	_direct(16.0)
	assert_ne(_farmer.state, Zorka.State.CHASE, "but no hunt goes on for ever")


func test_whom_he_takes_for_a_post_he_does_not_see() -> void:
	await _wake(YARD, true)
	_player.global_position = YARD + Vector3(0.0, 0.0, -10.0)
	_farmer._could_see[1] = true
	assert_true(_farmer.sees(1))
	_farmer._on_missed(1)
	assert_false(_farmer.sees(1), "or every statue would shorten his hunts")


# ---- up on something -------------------------------------------------------------------------------------------------

## He hunts whoever stands there; true when he has them within so many seconds.
func _takes_from(place: Vector3, from: Vector3, seconds: float = 9.0) -> bool:
	_player.global_position = place
	_light(_player)
	await _wake(from, false)
	assert_almost_eq(_player.global_position.y, place.y, 0.2, "they stand up there")
	_farmer.selector.current = 1
	_farmer._last_known = place
	_farmer._enter(Zorka.State.CHASE, 0.0)
	await wait_until(func() -> bool: return _level.carry.is_on(), seconds)
	return _level.carry.is_on()


func test_he_takes_them_off_the_pile_of_blocks() -> void:
	assert_true(await _takes_from(BLOCKS, BLOCKS * Vector3(1.0, 0.0, 1.0) + Vector3(-7.0, 0.1, 0.0)))


func test_he_takes_them_off_the_cart() -> void:
	assert_true(await _takes_from(CART, CART * Vector3(1.0, 0.0, 1.0) + Vector3(7.0, 0.1, 0.0)))


func test_his_arms_go_so_high_and_no_higher() -> void:
	await _wake(YARD, false)
	_farmer.set_physics_process(false)
	_player.set_physics_process(false)
	_light(_player)
	for one: Array in [[0.0, true], [1.2, true], [2.3, true], [2.6, false], [3.6, false]]:
		_player.global_position = _farmer.global_position + Vector3(0.0, one[0] as float, -1.6)
		await wait_physics_frames(1)
		assert_eq(_farmer._can_reach(_player), one[1] as bool, "%.1f m up" % (one[0] as float))
	_player.global_position = _farmer.global_position + Vector3(0.0, 1.2, -2.9)
	assert_false(_farmer._can_reach(_player), "nor further than they are long")


func test_he_gets_to_the_end_of_the_gallery() -> void:
	await _wake(Vector3(110.0, 0.1, -21.0), false)
	var place: HideSpot = _level.get_node(^"HideHangarCatwalkEnd")
	await wait_until(func() -> bool: return _farmer.can_get_to(place.exit_position()), 3.0)
	assert_true(_farmer.can_get_to(place.exit_position()), "his way ends at %.1v" % NavigationServer3D.map_get_path(_farmer.nav_map, _farmer.global_position, place.exit_position(), true)[-1])
	assert_true(await _takes_from(place.exit_position() + Vector3(-2.0, 0.0, 0.0), Vector3(122.0, 0.1, -17.0), 16.0), "and takes them there")


func test_from_afar_he_finds_the_way_behind_the_tank() -> void:
	await _wake(FarmHunters.REST_AT, false)
	var place: HideSpot = _level.get_node(^"HideHangarTank")
	await wait_until(func() -> bool: return _farmer.can_get_to(place.exit_position()), 3.0)
	assert_true(_farmer.can_get_to(place.exit_position()))


func test_a_long_way_to_a_hiding_place_he_walks_to_its_end(called: String = use_parameters(["HideHangarCatwalkEnd", "HideBedroomWardrobe", "HideHayloft"])) -> void:
	var place: HideSpot = _level.get_node(NodePath(called))
	_player.global_position = place.exit_position()
	place._apply_enter(1)
	await wait_physics_frames(75)
	await _wake(YARD, false)
	await wait_until(func() -> bool: return _farmer.can_get_to(place.exit_position()), 3.0)
	assert_true(_farmer._begin_visit(place, false))
	await wait_until(func() -> bool: return _farmer.visit == null or _farmer.visit.step != HideVisit.Step.COME, 60.0)
	assert_true(_farmer.visit != null and _farmer.visit.is_listening(), "he is at %.1v, %s, visit %s, %d in there" % [_farmer.global_position, Zorka.State.keys()[_farmer.state], HideVisit.Step.keys()[_farmer.visit.step] if _farmer.visit != null else "-", place.occupants.size()])


## The sill of the hayloft is a wedge steeper than a floor: he hung on it two times out of three.
func test_no_doorsill_holds_him_up() -> void:
	var place: HideSpot = _level.get_node(^"HideHayloft")
	_player.global_position = place.exit_position()
	place._apply_enter(1)
	await wait_physics_frames(75)
	for turn: int in 6:
		await _wake(Vector3(25.1 + turn * 0.2, 0.05, -33.4 - turn * 0.25), false)
		assert_true(_farmer._begin_visit(place, false))
		await wait_until(func() -> bool: return _farmer.visit == null or _farmer.visit.step != HideVisit.Step.COME, 5.0)
		assert_eq(_farmer.visit.step if _farmer.visit != null else HideVisit.Step.NONE, HideVisit.Step.STOP, "he is at %.1v" % _farmer.global_position)
		_farmer._enter(Zorka.State.PATROL, 0.0)


# ---- standing still --------------------------------------------------------------------------------------------------

func test_who_stands_still_in_the_dark_does_not_stop_his_day() -> void:
	watch_signals(_farmer)
	_player.global_position = Vector3(88.0, 0.1, -61.0)
	await _wake(FarmerDay.PLACES[CHOP] + Vector3.UP * 0.1)
	_quicker(4)
	var seconds: float = 0.0
	while seconds < 75.0 and _farmer.day.job == CHOP:
		await wait_physics_frames(6)
		seconds += 0.1
	assert_lt(seconds, 60.0, "the wood gets done all the same")
	assert_false(_farmer.is_hunting())
	assert_between(get_signal_emit_count(_farmer, "near_miss"), 1, 3, "he did stop and look")


func test_what_he_was_at_goes_on_where_it_was() -> void:
	await _wake(FarmerDay.PLACES[CHOP] + Vector3.UP * 0.1)
	await wait_until(func() -> bool: return _farmer.work.job == CHOP and _farmer.work.clock > 5.5, 9.0)
	var done: int = FarmerDay.beats_by(CHOP, _farmer.work.clock)
	_farmer._enter(Zorka.State.SEARCH, 1.0)
	assert_false(_farmer.work.is_on())
	_farmer._enter(Zorka.State.PATROL, 0.0)
	await wait_until(func() -> bool: return _farmer.work.is_on(), 5.0)
	assert_eq(FarmerDay.beats_by(CHOP, _farmer.work.clock), done, "no blow twice, none left out")
	assert_gt(_farmer.work.clock, 4.0)


func test_a_post_that_has_stood_there_before_he_trusts_for_longer() -> void:
	await _wake(YARD)
	_player.global_position = YARD + Vector3(0.0, 0.0, -10.0)
	_farmer._on_missed(1)
	assert_almost_eq(_farmer._trusts_until[1] - _farmer._clock, FarmerWary.TRUSTS, 0.1)
	_farmer._on_missed(1)
	assert_almost_eq(_farmer._trusts_until[1] - _farmer._clock, FarmerWary.TRUSTS_A_POST, 0.1)
	_player.global_position += Vector3(3.0, 0.0, 0.0)
	_farmer._on_missed(1)
	assert_almost_eq(_farmer._trusts_until[1] - _farmer._clock, FarmerWary.TRUSTS, 0.1, "somewhere else it is a new one")


# ---- at a hiding place -----------------------------------------------------------------------------------------------

## He listens at the wardrobe of the bedroom with the player in it; the friend comes to where he has room, `before` him or
## behind his back.
func _listens_with_a_friend(before: bool, crouched: bool, lit: bool) -> void:
	var spot: HideSpot = _level.get_node(^"HideBedroomWardrobe")
	_player.global_position = spot.exit_position()
	spot._apply_enter(1)
	var friend: Player = _befriend(FAR_OFF)
	friend.set_physics_process(false)
	(friend.get_node(^"Sync") as Node).set_physics_process(false)
	await wait_physics_frames(75)
	await _wake(spot.exit_position() - spot.global_basis.z * 2.0, false)
	Input.action_press(&"hold_breath")
	assert_true(_farmer._begin_visit(spot, false))
	await wait_until(func() -> bool: return _farmer.visit != null and _farmer.visit.step == HideVisit.Step.OUT and _farmer.visit.left < 1.0, 5.0)
	assert_true(_farmer.visit != null and _farmer.visit.is_listening())
	var at: Vector3 = _room_near_him(friend, before)
	assert_true(at.is_finite(), "there is room for them")
	friend.global_position = at
	(friend.get_node(^"Sync") as PlayerSync).net_crouched = crouched
	_light(friend, lit)
	await wait_physics_frames(50)
	Input.action_release(&"hold_breath")


func _room_near_him(friend: Player, before: bool) -> Vector3:
	for metres: float in [1.6, 2.0, 2.4, 2.8, 3.2]:
		for degrees: float in ([35.0, -35.0, 50.0, -50.0] if before else [180.0, 165.0, -165.0, 150.0, -150.0]):
			var at: Vector3 = _farmer.to_global(Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(degrees)) * metres) + Vector3.UP * 0.1
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				_farmer.global_position + Vector3.UP * 1.4, at + Vector3.UP * 1.1, 1, [_farmer.get_rid()])
			if friend.fits_at(at) and _farmer.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				return at
	return Vector3.INF


func test_listening_he_sees_a_friend_who_steps_before_him(lit: bool = use_parameters([true, false])) -> void:
	await _listens_with_a_friend(true, false, lit)
	assert_true(_farmer.is_hunting())
	assert_eq(_farmer.selector.current if not _level.carry.is_on() else int(_level.carry.peer), FRIEND)


func test_listening_he_does_not_notice_who_creeps_up_behind_him() -> void:
	await _listens_with_a_friend(false, true, false)
	assert_false(_farmer.is_hunting())
	assert_not_null(_farmer.visit)


func test_listening_he_does_not_notice_who_stands_behind_his_back() -> void:
	await _listens_with_a_friend(false, false, false)
	assert_false(_farmer.is_hunting(), "all his mind is on the door")


func test_a_guest_who_crouches_in_the_dark_is_as_hard_to_see_as_the_host() -> void:
	await _wake(YARD, false)
	_farmer.set_physics_process(false)
	_farmer.rotation.y = 0.0
	var friend: Player = _befriend(YARD + Vector3(0.0, 0.1, -12.0))
	friend.set_physics_process(false)
	var told: PlayerSync = friend.get_node(^"Sync") as PlayerSync
	told.set_physics_process(false)
	await wait_physics_frames(2)
	assert_true(_farmer._has_line_of_sight(friend))
	told.net_crouched = true
	assert_false(_farmer._has_line_of_sight(friend))


func test_a_guest_out_of_breath_is_as_loud_as_the_host() -> void:
	var friend: Player = _befriend(FAR_OFF)
	assert_false(_farmer.is_out_of_breath(friend))
	(friend.get_node(^"Sync") as PlayerSync).net_exhausted = true
	assert_true(_farmer.is_out_of_breath(friend), "told by the owner's copy")
	assert_false(_farmer.is_out_of_breath(_player))
	(_player.get_node(^"%Stamina") as Stamina).is_exhausted = true
	assert_true(_farmer.is_out_of_breath(_player))


func test_a_guest_holds_only_the_breath_they_have() -> void:
	var friend: Player = _befriend(FAR_OFF)
	var told: PlayerSync = friend.get_node(^"Sync") as PlayerSync
	told.set_physics_process(false)
	friend.hiding._set_breath(true)
	await wait_physics_frames(3)
	assert_false(friend.hiding.holding_breath, "not out in the yard")
	(_level.get_node(^"HideBarnSacks") as HideSpot)._apply_enter(FRIEND)
	friend.hiding._set_breath(true)
	await wait_physics_frames(3)
	assert_false(friend.hiding.holding_breath, "nor on the way in")
	await wait_physics_frames(60)
	assert_true(friend.hiding.holding_breath)
	var changes: int = 0
	for index: int in 30:
		var before: bool = friend.hiding.holding_breath
		friend.hiding._set_breath(index % 2 == 1)
		await wait_physics_frames(1)
		changes += int(before != friend.hiding.holding_breath)
	assert_lt(changes, 12, "a storm of words is not a storm of breaths")
	await wait_physics_frames(10)
	assert_true(friend.hiding.holding_breath, "the last word counts")
	told.net_exhausted = true
	await wait_physics_frames(10)
	assert_false(friend.hiding.holding_breath, "nobody holds a breath they have not got")


func test_before_the_hay_he_goes_down_to_look() -> void:
	var spot: HideSpot = _level.get_node(^"HideHaystack")
	_player.global_position = spot.exit_position()
	spot._apply_enter(1)
	await wait_physics_frames(75)
	await _wake(spot.exit_position() - spot.global_basis.z * 2.0, false)
	_farmer._begin_visit(spot, false)
	await wait_until(func() -> bool: return _farmer.visit == null or (_farmer.visit.round_number == 1 and _farmer.visit.left < 0.3), 12.0)
	assert_not_null(_farmer.visit, "warned, not found yet")
	assert_true(_farmer.rig().on_all_fours, "sure of it, he is down on hands and knees")
	assert_false(_farmer.is_crawling(), "but not under way in a hole")
	var face: Vector3 = _farmer.to_global(_farmer.rig().face())
	assert_almost_eq(face.y, spot.view_position(0).y, 0.25, "eye to eye")
	var head: Basis = _farmer.rig().stride.global_basis * _farmer.rig().stride._turn[_farmer.rig().stride._bones[&"head"]]
	var to_eyes: Vector3 = face.direction_to(spot.view_position(0))
	assert_gt(head.z.normalized().dot(to_eyes), 0.8, "it is the face one sees, not the hat")
	assert_true(_farmer.rig().lantern.visible, "and there is light on his face")


# ---- led about -------------------------------------------------------------------------------------------------------

func test_a_checkpoint_in_the_middle_of_a_hunt_leaves_nothing_of_it() -> void:
	await _wake(YARD)
	_player.global_position = YARD + Vector3(0.0, 0.0, -9.0)
	_farmer._meters[1] = 1.0
	_farmer.selector.current = 1
	_farmer._enter(Zorka.State.CHASE, 0.0)
	_farmer._hurry_until = INF
	_farmer._lunge_until = INF
	await wait_physics_frames(20)
	_player.global_position = FAR_OFF
	_level.hunters.wake_farmer(FarmHunters.REST_AT)
	assert_eq(_farmer.state, Zorka.State.PATROL)
	assert_true(_farmer._meters.is_empty(), "he has made out nobody yet")
	assert_eq(_farmer.selector.current, 0)
	assert_false(_farmer.is_lunging())
	assert_eq(_farmer._hurry_until, 0.0)
	await wait_physics_frames(30)
	assert_false(_farmer.is_hunting())


## Whoever throws one thing after another from where he does not see them leads him about; the fourth time he comes for the
## hand and not for the thing.
func test_stones_without_end_bring_him_to_the_hand_that_throws() -> void:
	await _wake(YARD)
	var hand: Vector3 = YARD + Vector3(-14.0, 0.0, -14.0)
	_player.global_position = hand
	(_player.get_node(^"%Stance") as Stance).is_crouched = true
	_farmer.sight_dark = 0.0
	_farmer.sight_lit = 0.0
	var goals: Array[Vector3] = []
	for index: int in 4:
		NoiseSystem.report(YARD + Vector3(12.0 if index % 2 == 0 else -12.0, 0.0, 8.0), 24.0, NoiseSystem.Kind.ITEM)
		assert_eq(_farmer.state, Zorka.State.ALERT)
		goals.append(_farmer._goal)
		await wait_physics_frames(150)
	for index: int in 3:
		assert_gt(goals[index].distance_to(hand), 8.0, "%d: he goes and looks where it fell" % index)
	assert_lt(goals[3].distance_to(hand), 1.5, "now he goes for the one who throws")


func test_a_bottle_thrown_by_hand_from_afar_frees_a_friend() -> void:
	var friend: Player = _befriend(YARD + Vector3(1.6, 0.0, 0.0))
	await _wake(YARD, false)
	for degrees: int in range(0, 360, 20):
		_player.global_position = YARD + Vector3(0.0, 0.0, 9.0).rotated(Vector3.UP, deg_to_rad(degrees))
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 1.6, YARD + Vector3.UP * 0.7, 1, [_farmer.get_rid(), _player.get_rid()])
		if _player.fits_at(_player.global_position) and _player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			break
	var bottle: WorldItem = (_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["BottleWoodpile"]
	bottle.global_position = _player.global_position + Vector3(0.0, 1.0, -0.4)
	_player.inventory.pick_up(bottle)
	await wait_physics_frames(40)
	assert_eq(_player.inventory.held_item(), bottle)
	_farmer._catch(friend)
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.SCREAM, 2.0)
	var to: Vector3 = _farmer.global_position + Vector3(0.0, 0.6, 0.0) - (_player.global_position + Vector3.UP * 1.6)
	_player.inventory._request_throw.rpc_id(1, Inventory.MAX_CHARGE, to)
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.STARTLED, 2.5)
	assert_eq(_level.carry.phase, FarmCarry.Phase.STARTLED, "the bottle is %s at %.1v, he at %.1v" % [bottle.state, bottle.global_position, _farmer.global_position])
	await wait_until(func() -> bool: return not _level.carry.is_on(), 2.0)
	assert_null(friend.carrier)
