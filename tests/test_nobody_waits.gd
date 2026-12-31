extends GutTest
## Chapter 1 without standing about (docs/CHAPTER1_ALIVE.md 3.2): half of his bar by the bikes, he rides beside them by day
## and before them at night, the fence is moved by the players, and the door of the toilet holds nobody up.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.05

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_each() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.story
	_story.set_physics_process(false)
	_story.friend.set_physics_process(false)
	_player = _new_player(1, _level.spawn_point)
	_story.intro.end()
	await wait_physics_frames(6)


func after_each() -> void:
	for node: Node in get_children():
		if node is Player:
			node.free()
	_level.free()


func _new_player(peer: int, at: Vector3) -> Player:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	made.position = at
	add_child(made)
	return made


func _run(seconds: float) -> void:
	for step: int in int(seconds / STEP):
		_story.tick(STEP)
		_story.friend.advance(STEP)
		_story.spill._physics_process(STEP)


# ---- by the bikes -------------------------------------------------------------------------------------------------------

func test_half_of_his_bar_is_a_bar_like_any_other() -> void:
	_player.set_physics_process(false)
	var half: HalfBar = _story.half
	assert_true(half.item.dormant, "in his pocket")
	for step: int in 600:
		_player.global_position = _story.friend.global_position + _story.friend.global_basis.z * 2.0
		_run(STEP)
		if half.step == HalfBar.Step.HELD_OUT:
			break
	assert_eq(half.step, HalfBar.Step.HELD_OUT)
	assert_has(_story.narrator.heard, "S1_PLAN_3", "the plan comes first")
	_run(0.5)
	assert_has(_story.narrator.heard, "S1_HALF")
	assert_true(_story.friend.reach.is_finite(), "his hand is out")
	await wait_seconds(1.0)
	assert_lt(half.item.global_position.distance_to(_story.friend.reach), 0.25, "and the bar lies in it")
	(half.item.get_node(^"Interactable") as Interactable).interact(_player)
	_run(0.2)
	assert_eq(half.step, HalfBar.Step.TAKEN)
	assert_not_null(ItemCatalog.carried(_player, ItemCatalog.BAR))
	assert_false(_story.friend.reach.is_finite())
	_run(4.0)
	assert_has(_story.narrator.heard, "S1_BELL")
	assert_true(_story.friend.is_riding)


func test_nobody_has_to_take_it() -> void:
	_player.set_physics_process(false)
	for step: int in 500:
		_player.global_position = _story.friend.global_position + _story.friend.global_basis.z * 2.0
		_run(STEP)
	assert_eq(_story.half.step, HalfBar.Step.GONE)
	assert_true(_story.half.item.dormant)
	assert_true(_story.friend.is_riding, "he sits in the saddle")
	assert_has(_story.narrator.heard, "S1_HOP_S")


func test_whoever_rides_off_at_once_is_not_held_up_and_hears_it_on_the_way() -> void:
	(_level.get_node(^"Bike0") as Vehicle).seat(_player)
	await wait_physics_frames(2)
	_run(0.3)
	assert_eq(_story.phase, RiversideStory.Phase.RIDE)
	assert_true(_story.friend.is_riding)
	_run(16.0)
	for key: String in ["S1_PLAN_1", "S1_PLAN_2", "S1_PLAN_3", "S1_BELL"]:
		assert_has(_story.narrator.heard, key)
	assert_does_not_have(_story.narrator.heard, "S1_HALF")


func test_the_first_ring_is_answered_with_a_word() -> void:
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.seat(_player)
	await wait_physics_frames(2)
	_run(0.3)
	bike.ring(_player)
	_run(14.0)
	assert_eq(_story.narrator.heard.count("S1_RANG"), 1)
	assert_does_not_have(_story.narrator.heard, "S1_BELL", "they know already")
	await wait_physics_frames(70)
	bike.ring(_player)
	_run(6.0)
	assert_eq(_story.narrator.heard.count("S1_RANG"), 1, "said once")


# ---- the ride -----------------------------------------------------------------------------------------------------------

func test_the_place_beside_somebody() -> void:
	assert_almost_eq(RoadFriend.beside_of(0.0, 0.0), RoadFriend.BESIDE, 0.001)
	assert_almost_eq(RoadFriend.beside_of(0.0, -0.8), -RoadFriend.BESIDE, 0.001, "on the side he is on")
	assert_almost_eq(RoadFriend.beside_of(0.8, 1.0), 0.8 - RoadFriend.BESIDE, 0.001, "no room there: the other one")
	for theirs: float in [-1.5, -0.7, 0.0, 0.4, 1.5]:
		assert_gt(absf(RoadFriend.beside_of(theirs, 0.0) - theirs), 0.9, "never on top of them")


func test_the_river_leaves_room_to_race() -> void:
	assert_eq(RideLead.share_from(RiversideStory.FREE_BY_THE_RIVER, 25.0, 0.0), 1.0)
	assert_lt(RideLead.share_from(RiversideStory.FREE_BY_THE_RIVER, 40.0, 0.0), 0.2)
	assert_eq(RideLead.share_from(RideLead.FREE_AHEAD, 20.0, 0.0), RideLead.share(20.0, 0.0), "elsewhere as it was")


## A player rides down the middle at an even pace: how far along and how far aside he is from them, once he is there.
func _ride_along(way: PackedVector3Array, seconds: float) -> Vector2:
	_player.set_physics_process(false)
	var along: float = 0.0
	var ahead: float = 0.0
	var aside: float = INF
	for step: int in int(seconds / STEP):
		along += 5.5 * STEP
		var bike: Vehicle = _player.vehicle
		bike.set_physics_process(false)
		bike.global_position = PathWalker.point_at(way, along)
		_player.global_position = bike.global_position
		_run(STEP)
		if step * STEP > seconds - 6.0:
			var off: Vector3 = _story.friend.global_position - _player.global_position
			var heading: Vector3 = PathWalker.heading_at(way, along)
			ahead = maxf(ahead, absf(off.dot(heading)))
			aside = minf(aside, absf(off.dot(heading.cross(Vector3.UP))))
	return Vector2(ahead, aside)


func test_by_day_he_rides_beside_them_and_at_night_before_them() -> void:
	# As he rides when nobody plays with his mug (test_mug_game).
	_story.mug = null
	(_level.get_node(^"Bike0") as Vehicle).seat(_player)
	await wait_physics_frames(2)
	_run(0.3)
	var day: Vector2 = await _ride_along(_story.on_ground(RiversideStory.first_ride(), false), 20.0)
	gut.p("by day: %.1f m along, %.1f m aside" % [day.x, day.y])
	assert_lt(day.x, 2.0, "level with them")
	assert_gt(day.y, 0.8, "never through them")
	_story._go(RiversideStory.ROUTE_FAR, 0.0, RiversideStory.Phase.FAR_RIDE)
	var night: Vector2 = await _ride_along(_story.on_ground(RiversideStory.ROUTE_FAR), 18.0)
	assert_gt(night.x, 3.0, "at night he goes first")
	assert_null(_story.friend.companion)


func test_he_rings_for_whoever_stays_behind_and_says_nothing() -> void:
	(_level.get_node(^"Bike0") as Vehicle).seat(_player)
	await wait_physics_frames(2)
	_run(1.0)
	_player.set_physics_process(false)
	var spoken: int = _story.narrator.heard.size()
	var before: int = get_tree().get_node_count_in_group(Sfx.GROUP)
	_story._hurry_clock = 0.0
	_story._nag(STEP)
	assert_gt(get_tree().get_node_count_in_group(Sfx.GROUP), before)
	assert_eq(_story.narrator.heard.size(), spoken)


# ---- the fence and the toilet ---------------------------------------------------------------------------------------------

func _to_the_gate() -> void:
	_story.scare.skip()
	_story.friend.mount()
	_player.global_position = RiversideKit.to_world(Vector3(1506.0, 9.8, -58.6))
	_story._go(RiversideStory.ROUTE_BACK.slice(4), 0.0, RiversideStory.Phase.TO_BRIDGE)
	_run(0.2)


func test_nobody_touches_the_fence_before_he_is_there() -> void:
	assert_false(_level.gate.may_be_moved())
	_to_the_gate()
	assert_true(_level.gate.may_be_moved())


func test_the_players_move_the_fence_and_two_are_faster() -> void:
	_to_the_gate()
	var gate: BridgeGate = _level.gate
	var hold: Interactable = gate.point.interactable()
	hold.set_holding(_player, true)
	await wait_seconds(BridgeGate.HEAVE_SECONDS * 0.4)
	assert_gt(hold.progress, 0.25)
	assert_almost_eq(hold.hold_seconds, BridgeGate.HEAVE_SECONDS, 0.01)
	var other: Player = _new_player(2, _player.global_position + Vector3(0.0, 0.0, 0.7))
	hold.set_holding(other, true)
	await wait_physics_frames(3)
	assert_almost_eq(hold.hold_seconds, BridgeGate.HEAVE_SECONDS * 0.5, 0.01)
	await wait_seconds(BridgeGate.HEAVE_SECONDS * 0.5)
	assert_true(gate.is_open)
	assert_false(gate.may_be_moved())
	assert_false(_player.feet_locked, "the way is free for them at once")
	# Two are quicker than he is on his feet again: he sets off when he has got up.
	assert_true(_story.spill.is_on())
	_run(ArmanSpill.LIES_FOR + HangPose.UP_SECONDS)
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING)
	assert_does_not_have(_story.narrator.heard, "FR_GATE", "he had nothing to do")


func test_an_idle_player_at_the_fence_is_helped() -> void:
	_to_the_gate()
	_run(BridgeGate.IDLE_LIMIT - 1.0)
	assert_false(_story._is_at_gate)
	_run(12.0)
	assert_true(_level.gate.is_open)
	assert_has(_story.narrator.heard, "FR_GATE")
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING)


func test_the_door_of_the_toilet_holds_nobody_up_for_longer_than_twelve_seconds() -> void:
	_player.global_position = RiversideKit.to_world(RiversideStory.IN_THE_YARD)
	_story.friend.dismount(Transform3D(Basis.IDENTITY, RiversideKit.to_world(RiversideStory.PARKING)))
	_story.friend.place(RiversideKit.to_world(RiversideStory.WAY_IN[RiversideStory.AT_DOOR_INDEX]), 0.0)
	_story._way_out = _story.on_ground(RiversideStory.WAY_IN)
	_story._enter(RiversideStory.Phase.CHECK)
	var waited: float = 0.0
	while _story.phase == RiversideStory.Phase.CHECK and waited < 40.0:
		_run(STEP)
		waited += STEP
	gut.p("nobody came: %.1f s" % waited)
	assert_lte(waited, RiversideStory.DOOR_LIMIT + 0.2)
	assert_has(_story.narrator.heard, "S5_THING_S_TIM", "he has said what he saw")
	assert_eq(_story.phase, RiversideStory.Phase.LEAVE)


# ---- after the bridge ---------------------------------------------------------------------------------------------------

func test_whoever_is_over_the_bridge_gets_on_as_soon_as_the_feet_are_free() -> void:
	var top: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_OVER[8])
	_level.collapse._apply_state(BridgeCollapse.State.FALLING, 60.0)
	_player.global_position = top + Vector3.UP * 0.3
	_story.friend.place(top, 0.0)
	_story._go(RiversideStory.ROUTE_OVER.slice(8), 0.0, RiversideStory.Phase.CROSSING)
	_story.hand.climbed_out.emit(true)
	assert_true(WalkBikeZone.covers(get_tree(), top), "not while it falls")
	_run(RiversideStory.GAP_SILENCE + 0.2)
	for at: Vector3 in RiversideStory.ROUTE_OVER.slice(6):
		assert_false(WalkBikeZone.covers(get_tree(), RiversideKit.to_world(at) + Vector3.UP * 0.5), "one may ride at %s" % at)
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING, "he still films")
	(_level.get_node(^"Bike0") as Vehicle).seat(_player)
	await wait_physics_frames(2)
	var waited: float = 0.0
	while _story.phase == RiversideStory.Phase.CROSSING and waited < 30.0:
		_run(STEP)
		waited += STEP
	gut.p("he comes after %.1f s" % waited)
	assert_eq(_story.phase, RiversideStory.Phase.TO_SKIP)
	assert_true(_story.friend.is_riding)
