extends GutTest
## The end of the bridge: Arman hangs over the edge, somebody has his wrist or nobody has, and he is out again in the same time.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: RiversideStory
var _hand: BridgeHand
var _bridge: BridgeCollapse
var _player: Player


func before_each() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(4)
	_story = _level.story
	_story.intro.end()
	_story.gate.open_at_once()
	_hand = _story.hand
	_bridge = _level.collapse


func after_each() -> void:
	_player.free()
	_level.free()


## He runs behind them, they are over: the way back goes now.
func _begin(at: Vector3 = Vector3(-0.4, 0.4, 3.0)) -> void:
	_bridge._apply_state(BridgeCollapse.State.FALLING, 60.0)
	_put(_player, at)
	_story.friend.walk_bike(true)
	_story._go(RiversideStory.ROUTE_OVER, 0.0, RiversideStory.Phase.CROSSING)
	_story.friend.distance = _story._place_on_route(BridgeHand.EDGE_AT.z - 4.0)
	_story._is_edge_seen = true
	_bridge._enter(BridgeCollapse.State.GONE, "", Vector3.ZERO, 0.0)
	await wait_physics_frames(2)


func _put(player: Player, at: Vector3) -> void:
	player.global_position = _hand.edge() * at
	player.velocity = Vector3.ZERO


func _until(second: float) -> void:
	while _hand.seconds() < second:
		await get_tree().physics_frame


func _hold(player: Player, holds: bool, what: Interactable = null) -> void:
	(what if what != null else _hand._hand).set_holding(player, holds)


func test_whoever_holds_has_his_wrist_until_he_is_out() -> void:
	watch_signals(_hand)
	await _begin()
	await _until(0.6)
	assert_signal_emitted(_hand, "called")
	assert_eq(_hand.step, BridgeHand.Step.HANGING)
	var interactor: Interactor = _player.get_node(^"%Interactor") as Interactor
	assert_eq(interactor.called_to, _hand._hand, "nobody has to aim at him")
	assert_eq(interactor.focus, _hand._hand, "though the feet are held")
	assert_has(_story.narrator.heard, "BH_YOUR_HAND")
	_hold(_player, true)
	await _until(1.8)
	assert_eq(_hand.main, 1)
	assert_eq(_hand._closed[0], 1.0, "the hand is there")
	assert_true(_player.feet_locked)
	assert_lt(BridgeHand._flat_far(_player, _hand._place(0, 1.8)), 0.05)
	assert_almost_eq(_player.global_position.y, _hand.edge().origin.y, 0.25, "down at the edge, on the concrete")
	await _until(BridgeHand.over_at() + 0.1)
	assert_signal_emitted_with_parameters(_hand, "climbed_out", [true])
	assert_eq(_hand.step, BridgeHand.Step.AFTER)
	assert_false(_player.feet_locked, "free again")
	assert_null(interactor.called_to)
	assert_false(_story.friend.is_taken)
	assert_gt((_hand.edge().affine_inverse() * _story.friend.global_position).z, 0.6, "he stands on the far part")
	await wait_until(func() -> bool: return _story.narrator.heard.has("BH_OWES_A_LIFE"), 12.0)
	assert_has(_story.narrator.heard, "BH_OWES_A_LIFE")
	assert_does_not_have(_story.narrator.heard, "BH_NO_HURRY_S")
	await wait_until(func() -> bool: return _story.phase == RiversideStory.Phase.TO_SKIP, 25.0)
	assert_eq(_story.phase, RiversideStory.Phase.TO_SKIP, "and the evening goes on")
	assert_true(_story.friend.is_riding, "on the bike he threw over before him")


func test_nobody_helps_and_he_gets_out_by_himself() -> void:
	watch_signals(_hand)
	await _begin()
	await _until(BridgeHand.LEFT_ALONE + 0.3)
	assert_eq(_hand.main, 0)
	assert_true(_story._is_left_alone)
	assert_true(_story.look.is_on(), "all eyes go to the bridge")
	assert_true(_player.feet_locked)
	await _until(BridgeHand.over_at() + 0.1)
	assert_signal_emitted_with_parameters(_hand, "climbed_out", [false])
	assert_false(_player.feet_locked)
	await wait_until(func() -> bool: return _story.narrator.heard.has("BH_NO_HURRY_S"), 12.0)
	assert_has(_story.narrator.heard, "BH_NO_HURRY_S")


func test_who_lets_go_leaves_him_to_his_own_hands_and_may_take_him_again() -> void:
	await _begin()
	await _until(0.5)
	_hold(_player, true)
	await _until(1.2)
	assert_eq(_hand.main, 1)
	_hold(_player, false)
	await _until(1.6)
	assert_eq(_hand.main, 0)
	assert_eq(_hand._closed[0], 0.0)
	assert_eq(_hand.step, BridgeHand.Step.HANGING, "he does not fall")
	_hold(_player, true)
	await _until(BridgeHand.climbs_at() - BridgeHand.QUIET + 0.05)
	assert_eq(_hand.main, 1)
	_hold(_player, false)
	await _until(BridgeHand.climbs_at() + 0.1)
	assert_true(_hand.was_helped, "once the span is in the river nobody lets go")


func test_the_second_has_the_first_by_the_jacket_and_takes_over() -> void:
	var other: Player = PLAYER.instantiate() as Player
	other.name = "2"
	add_child(other)
	await wait_physics_frames(1)
	await _begin()
	other.global_position = _hand.edge() * Vector3(-1.2, 0.3, 3.0)
	await _until(0.5)
	_hold(_player, true)
	await _until(0.7)
	_hold(other, true)
	await wait_physics_frames(2)
	assert_eq([_hand.main, _hand.second], [1, 2], "whoever was first keeps him")
	var shakes: float = _spread(1.0)
	_hand._closed[1] = 1.0
	assert_lt(_spread(1.0), 0.001, "two of them: it is still")
	assert_gt(shakes, 0.004, "alone the hand shakes")
	_player.is_dead = true
	await wait_physics_frames(3)
	assert_eq([_hand.main, _hand.second], [2, 0], "the first falls out: the second has him")
	_player.is_dead = false
	_hold(_player, true)
	other.free()
	await wait_physics_frames(3)
	assert_eq([_hand.main, _hand.second], [1, 0], "the second leaves the game: whoever holds again has him")


## How far the grip moves in this many seconds.
func _spread(over: float) -> float:
	var most: float = 0.0
	for step: int in 30:
		most = maxf(most, _hand.clasp(2.0 + over * step / 30.0).origin.distance_to(_hand.clasp(2.0).origin))
	return most


func test_who_is_dead_far_or_riding_has_no_hand_for_him() -> void:
	await _begin()
	await _until(0.5)
	assert_true(_hand.may_help(_player))
	_player.is_dead = true
	assert_false(_hand.may_help(_player))
	_player.is_dead = false
	_put(_player, Vector3(-0.5, 0.3, BridgeHand.REACH + 1.0))
	assert_false(_hand.may_help(_player), "too far")
	_hold(_player, true)
	await wait_physics_frames(3)
	assert_eq(_hand.main, 0)


func test_a_pause_in_the_middle_holds_everything() -> void:
	await _begin()
	await _until(0.5)
	_hold(_player, true)
	await _until(1.5)
	var before: float = _hand.seconds()
	var hung: Vector3 = _story.friend.global_position
	get_tree().paused = true
	await get_tree().create_timer(0.6, true).timeout
	assert_almost_eq(_hand.seconds(), before, 0.05)
	assert_almost_eq(_story.friend.global_position, hung, Vector3.ONE * 0.03)
	get_tree().paused = false
	await wait_physics_frames(3)
	assert_eq(_hand.main, 1, "they still have him")
	await _until(BridgeHand.over_at() + 0.1)
	assert_true(_hand.was_helped)


## A checkpoint in the middle: the bridge stands again, and nobody is held.
func test_the_bridge_stands_again() -> void:
	await _begin()
	await _until(0.5)
	_hold(_player, true)
	await _until(1.5)
	_bridge._apply_state(BridgeCollapse.State.FALLING, 60.0)
	await wait_physics_frames(3)
	assert_eq(_hand.step, BridgeHand.Step.BEFORE)
	assert_false(_player.feet_locked)
	assert_false(_story.friend.is_taken)
	assert_false((_player.get_node(^"%Stance") as Stance).reaches_down)


## The mug hangs at his arm while his bike lies about, and goes back to the bar.
func test_the_mug_stays_on_him() -> void:
	if _story.mug == null:
		pass_test("played without it")
		return
	await _begin()
	_story.mug.holder = MugGame.ARMAN
	await _until(1.0)
	await wait_process_frames(2)
	assert_eq(_story.mug.look.anchor, _hand._hook)
	assert_gt(_story.mug.look.pace, MugGame.QUIET, "it is heard over the water")
	await _until(BridgeHand.over_at() + 0.1)
	await wait_process_frames(2)
	assert_ne(_story.mug.look.anchor, _hand._hook)


## Whoever has walked on already runs back to him, up the slope, and is there in time.
func test_from_further_down_they_run_to_him() -> void:
	await _begin(Vector3(-0.8, 1.0, 11.0))
	await _until(0.5)
	assert_true(_hand.may_help(_player))
	_hold(_player, true)
	await _until(3.2)
	assert_eq(_hand._closed[0], 1.0)
	assert_almost_eq(_player.global_position.y, _hand.edge().origin.y, 0.3)


## The jacket is asked for from as far as the hand is: the host does not drop the hold of somebody who still has to run there.
func test_the_second_may_come_from_further_down() -> void:
	var other: Player = PLAYER.instantiate() as Player
	other.name = "2"
	add_child_autofree(other)
	await wait_physics_frames(1)
	await _begin()
	await _until(0.5)
	_hold(_player, true)
	await _until(0.7)
	other.global_position = _hand.edge() * Vector3(-1.2, -0.6, 9.0)
	_hold(other, true, _hand._jacket)
	await wait_physics_frames(4)
	assert_eq([_hand.main, _hand.second], [1, 2])


## Both hands are one shape turned round, palm to palm: each is on the other's wrist.
func test_the_two_hands_are_the_same_from_both_sides() -> void:
	var frame: Transform3D = WristClasp.frame(Vector3(1.0, 2.0, 3.0), Vector3(0.3, 0.8, 0.5), Vector3.RIGHT)
	var above: HandHold = WristClasp.hand(frame, true, 1.0)
	var below: HandHold = WristClasp.hand(frame, false, 1.0)
	assert_almost_eq(above.normal, -below.normal, Vector3.ONE * 0.001, "they face each other")
	assert_almost_eq((above.at + below.at) / 2.0, frame.origin, Vector3.ONE * 0.001)
	assert_almost_eq(above.at.distance_to(below.at), WristClasp.APART, 0.01)
	var turned: Basis = Basis(frame.basis.z, PI)
	assert_almost_eq(turned * above.thumb, below.thumb, Vector3.ONE * 0.001, "half a turn makes one the other")


## The scene is no longer than the look back was: he is out as it ends.
func test_it_takes_the_time_of_the_look_back() -> void:
	assert_lte(BridgeCollapse.strip_falls_at(0) + BridgeHand.over_at() + RiversideStory.GAP_SILENCE, 9.3)
	assert_gt(BridgeHand.climbs_at(), HangPose.FALL_SECONDS + 1.0)
