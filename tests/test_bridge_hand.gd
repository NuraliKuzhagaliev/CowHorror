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


func test_who_dies_with_his_hand_in_theirs_does_not_come_back_on_their_knees() -> void:
	await _begin()
	await _until(0.5)
	_hold(_player, true)
	await _until(1.4)
	var stance: Stance = _player.get_node(^"%Stance") as Stance
	var interactor: Interactor = _player.get_node(^"%Interactor") as Interactor
	assert_eq(_hand.main, 1)
	assert_true(stance.reaches_down)
	_player.is_dead = true
	await wait_physics_frames(3)
	assert_eq(_hand.main, 0)
	assert_false(stance.reaches_down)
	assert_false(_player.feet_locked)
	assert_null(interactor.called_to, "nothing is asked of the dead")
	await _until(BridgeHand.over_at() + 0.2)
	_player.is_dead = false
	await wait_physics_frames(3)
	assert_false(stance.reaches_down)
	assert_null(interactor.called_to)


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


func _give(player: Player, id: StringName) -> WorldItem:
	var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	item.data = ItemCatalog.data(id)
	item.name = "Held%s" % String(id).to_pascal_case()
	_level.add_child(item)
	item.global_position = player.global_position + Vector3.UP
	item.take(player)
	await wait_seconds(0.8)
	if player.inspect.is_open():
		player.inspect.close()
	await wait_until(func() -> bool: return item.visible and player.animator.item_amount(item) > 0.9, 4.0)
	return item


## The roll of tape was drawn round his wrist: the hand that closes on it is an empty one.
func test_what_was_in_the_hand_is_out_of_sight_while_it_holds_him_and_comes_back() -> void:
	var tape: WorldItem = await _give(_player, &"tape")
	assert_true(tape.visible, "in the hand before")
	await _begin()
	# Already beside him: there is no way on which it could be put away.
	_put(_player, BridgeHand.MAIN_AT + Vector3.UP * 0.1)
	await _until(0.5)
	_hold(_player, true)
	var seen: int = 0
	var held: int = 0
	var was_closed: float = 0.0
	while _hand.is_on():
		await get_tree().process_frame
		# What is read here was drawn in the frame before.
		if was_closed > 0.0:
			held += 1
			seen += int(tape.visible)
		was_closed = _hand._closed[0]
	assert_gt(held, 20)
	assert_eq(seen, 0, "not for one frame")
	assert_eq(_player.inventory.held_item(), tape, "it is still theirs")
	await wait_until(func() -> bool: return tape.visible, 2.0)
	assert_true(tape.visible, "and in the hand again")


## The one behind has the jacket with the same hand.
func test_nor_is_it_seen_in_the_hand_on_the_jacket() -> void:
	var tape: WorldItem = await _give(_player, &"tape")
	await _begin()
	_hand.set_meta(&"capture", true)
	var other: Player = PLAYER.instantiate() as Player
	other.name = "2"
	add_child(other)
	other.global_position = _hand._place(0, 0.5)
	_put(_player, BridgeHand.SECOND_AT + Vector3.UP * 0.1)
	await _until(0.5)
	_hand._apply_hold(2, 1)
	var seen: int = 0
	var was_closed: float = 0.0
	while _hand.seconds() < 1.8:
		await get_tree().process_frame
		if was_closed > 0.0:
			seen += int(tape.visible)
		was_closed = _hand._closed[1]
	assert_eq(_hand._closed[1], 1.0)
	assert_eq(seen, 0)
	other.free()


## One of every way to hold a thing (ItemGrip): small, hanging from the hand, hugged, on the shoulder, alight.
func test_whatever_a_hand_holds_can_be_laid_by() -> void:
	for id: StringName in [&"chocolate", &"canister", &"car_battery", &"ladder", &"hand_flare"] as Array[StringName]:
		var item: WorldItem = await _give(_player, id)
		assert_true(item.visible, "%s in the hand" % id)
		for tick: int in 30:
			_player.animator.lay_by()
			await get_tree().physics_frame
		await wait_process_frames(2)
		assert_true(_player.animator.right_hand_is_empty(), id)
		assert_false(item.visible, "%s is out of sight" % id)
		await wait_seconds(0.7)
		assert_true(item.visible, "%s is back" % id)
		item.use_up()
		await wait_physics_frames(3)


## A burning flashlight is in the other hand, and that one leans on the concrete: it lies under the fist, not in the slab.
func test_a_light_lies_on_the_concrete_under_the_hand_that_leans() -> void:
	await _begin()
	assert_eq(_hand._leans(_player, 1.0).at, _hand.edge() * BridgeHand.LEANS_AT)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	await wait_until(func() -> bool: return _player.animator.torch_in_hand(), 2.0)
	var fist: HandHold = _hand._leans(_player, 1.0)
	assert_almost_eq((_hand.edge().affine_inverse() * fist.at).y, BridgeHand.LEANS_AT.y + BridgeHand.LIGHT_THICK, 0.001)
	assert_ne(fist.shape, HandRig.open_palm(), "closed round it")
