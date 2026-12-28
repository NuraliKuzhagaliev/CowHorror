extends GutTest
## The broken bridge of map set v15: it creaks under the first one on it, comes down under the first one at its end, and
## when everybody is across its near end slides off as well and the narrow edge falls into the river piece by piece.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ON_DECK: Vector3 = Vector3(1505.6, 10.7, -36.0)
const AT_THE_END: Vector3 = Vector3(1504.4, 10.4, -9.0)
## Middles of pieces of the narrow edge.
const STRIPS: Array[Vector3] = [Vector3(1505.4, 8.9, -17.3), Vector3(1504.87, 8.6, -13.3), Vector3(1504.1, 8.0, -7.3), Vector3(1503.4, 7.4, -1.9)]
const OVER: Vector3 = Vector3(1497.8, 6.7, 9.0)

var _level: Node3D
var _player: Player
var _bridge: BridgeCollapse
var _stress: StressDirector
## Remembers that the meter shows already (`StressDirector.is_revealed`), as in the game.
var _chapters: ChapterDirector


func before_all() -> void:
	_chapters = ChapterDirector.new()
	add_child(_chapters)
	_stress = StressDirector.new()
	add_child(_stress)
	_stress.forced_active = true
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(6)
	_level.story.set_physics_process(false)
	_bridge = _level.collapse


func after_all() -> void:
	_player.free()
	_level.free()
	_stress.free()
	_chapters.free()


func _ground(model: Vector3) -> float:
	var from: Vector3 = RiversideKit.to_world(model)
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.5, from + Vector3.DOWN * 5.0, 1, [_player.get_rid()]))
	return RiversideKit.to_model(hit["position"] as Vector3).y if not hit.is_empty() else -INF


func _put(model: Vector3) -> void:
	_player.velocity = Vector3.ZERO
	_player.global_position = RiversideKit.to_world(model)


func test_a_the_way_the_deck_moves() -> void:
	var full: float = asin(BridgeCollapse.TIP_DROP / BridgeCollapse.LENGTH)
	assert_eq(BridgeCollapse.pose_at(BridgeCollapse.State.CREAKING, 9.0), Vector3.ZERO)
	assert_eq(BridgeCollapse.pose_at(BridgeCollapse.State.FALLING, BridgeCollapse.DREAD), Vector3.ZERO, "first it only creaks")
	assert_almost_eq(BridgeCollapse.pose_at(BridgeCollapse.State.FALLING, 60.0).x, full, 0.0001)
	assert_almost_eq(BridgeCollapse.pose_at(BridgeCollapse.State.GONE, 0.0).x, full, 0.0001, "it goes on from where it lay")
	var gone: Vector3 = BridgeCollapse.pose_at(BridgeCollapse.State.GONE, 60.0)
	assert_almost_eq(gone.y, BridgeCollapse.SETTLE_DROP, 0.0001, "the near end is off its support")
	assert_almost_eq(gone.y + sin(gone.x) * BridgeCollapse.LENGTH, BridgeCollapse.TIP_DROP, 0.0001, "the far end lies where it lay")


func test_b_it_stands_and_creaks_under_the_first_one() -> void:
	await wait_seconds(0.5)
	assert_eq(_bridge.state, BridgeCollapse.State.STANDING)
	_put(Vector3(1505.6, 1.0, -36.0))
	await wait_physics_frames(3)
	assert_eq(_bridge.state, BridgeCollapse.State.STANDING, "under the bridge is not on it")
	_put(ON_DECK)
	await wait_physics_frames(3)
	assert_eq(_bridge.state, BridgeCollapse.State.CREAKING)
	assert_false(_bridge.is_down())


func test_c_its_end_comes_down_with_whoever_stands_on_it() -> void:
	var before: float = _ground(AT_THE_END)
	_put(AT_THE_END)
	watch_signals(_bridge)
	await wait_seconds(BridgeCollapse.fall_seconds() + 0.6)
	assert_eq(_bridge.state, BridgeCollapse.State.FALLING)
	assert_true(_bridge.is_down())
	assert_signal_emitted(_bridge, "collapsed")
	assert_signal_emit_count(_bridge, "frightened", 1)
	assert_between(before - _ground(AT_THE_END), 1.4, 1.9, "the ground went down under him")
	assert_true(_player.is_on_floor(), "he stands on the fallen deck")
	assert_false(_player.is_dead)
	assert_almost_eq(RiversideKit.to_model(_player.global_position).y, _ground(RiversideKit.to_model(_player.global_position)), 0.12)
	assert_false(_stress.is_revealed(), "the fear begins with the tape, not here")


func test_e_one_walks_over_the_fallen_end_without_a_jump() -> void:
	var way: PackedVector3Array = _level.story.on_ground(RiversideStory.ROUTE_OVER)
	for index: int in way.size() - 1:
		assert_lt(way[index].y - way[index + 1].y, 0.75, "at %s" % RiversideKit.to_model(way[index]))


func test_f_all_of_it_goes_down_when_all_are_over() -> void:
	var friend: RoadFriend = _level.story.friend
	friend.place(RiversideKit.to_world(AT_THE_END), 0.0)
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(OVER) + Vector3(2.0 + index, 0.4, 2.0))
	_put(OVER)
	await wait_seconds(BridgeCollapse.OVER_SECONDS + 0.6)
	assert_false(_bridge.is_way_back_gone(), "he is still on the fallen side")
	friend.place(RiversideKit.to_world(OVER + Vector3(0.0, 0.0, 3.0)), 0.0)
	await wait_seconds(BridgeCollapse.OVER_SECONDS + _bridge.gone_seconds() + 0.8)
	assert_true(_bridge.is_way_back_gone())
	assert_gt(_ground(Vector3(1507.0, 10.6, -46.5)), 9.0, "what stands on the near bank stands")
	for strip: Vector3 in STRIPS:
		assert_lt(_ground(strip), 5.8, "nothing to walk on at %s" % strip)
	assert_gt(_ground(Vector3(1503.0, 9.2, -30.0)), 7.0, "the rest of the deck stays, crooked")
	assert_gt(_ground(Vector3(1501.0, 8.0, 3.0)), 6.0, "the far part stands")
	var back: Node = _level.find_child(BridgeCollapse.BACK_WALL, true, false)
	for shape: Node in back.find_children("*", "CollisionShape3D", true, false):
		assert_true((shape as CollisionShape3D).disabled, "no invisible wall behind them")
	assert_gt(RiversideKit.to_model(_level.spawn_point).z, 20.0, "whoever leaves the map is put back on this bank")


## Somebody who comes later sees what the others see; nothing depends on having been there.
func test_f2_the_edge_falls_from_the_far_part_and_is_the_same_for_late_comers() -> void:
	_put(OVER)
	assert_eq(_bridge._strips.size(), 11)
	_bridge._apply_state(BridgeCollapse.State.FALLING, 60.0)
	await wait_physics_frames(2)
	for strip: Vector3 in STRIPS:
		assert_gt(_ground(strip), 5.8, "whole again at %s" % strip)
	var half: float = BridgeCollapse.strip_falls_at(5) + 0.05
	_bridge._apply_state(BridgeCollapse.State.GONE, half)
	var first: Vector3 = _bridge._strips[0].global_position
	assert_lt(first.y, (_bridge._strips[10] as Node3D).global_position.y - 2.0, "the piece at their feet is far down already")
	assert_true(_bridge._is_loose(_bridge._strips[5]))
	assert_false(_bridge._is_loose(_bridge._strips[6]), "the next one still hangs")
	_bridge._apply_state(BridgeCollapse.State.GONE, half)
	assert_almost_eq(_bridge._strips[0].global_position, first, Vector3.ONE * 0.001)
	_bridge._apply_state(BridgeCollapse.State.GONE, _bridge.gone_seconds() + 1.0)
	for strip: Node3D in _bridge._strips:
		assert_false(strip.visible, "under water")


## The last three pieces hang on longer, and the very last one goes when nobody waits for it any more.
func test_f3_the_last_pieces_take_their_time() -> void:
	var before: float = 0.0
	for index: int in BridgeCollapse.STRIPS_IN_ALL:
		var at: float = BridgeCollapse.strip_falls_at(index)
		if index in range(1, 8):
			assert_almost_eq(at - before, BridgeCollapse.STRIP_STEP, 0.001)
		elif index in [8, 9]:
			assert_almost_eq(at - before, BridgeCollapse.STRIP_STEP + BridgeCollapse.LAST_STEP, 0.001)
		elif index == 10:
			assert_almost_eq(at - before, BridgeCollapse.VERY_LAST, 0.001)
		before = at
	assert_eq(_bridge._strips.size(), BridgeCollapse.STRIPS_IN_ALL)
	assert_gt(BridgeCollapse.strip_falls_at(0), RiversideStory.GAP_SOFT + 0.4, "the eyes are there first")
	assert_lt(BridgeCollapse.strip_falls_at(9), RiversideStory.GAP_LOOK, "this one they see")
	assert_gt(BridgeCollapse.strip_falls_at(10), RiversideStory.GAP_LOOK, "and this one is not shown to them")


## All over: their eyes are drawn round to it (that the feet stand still meanwhile: test_look_lock).
func test_f4_their_eyes_are_drawn_round_to_it() -> void:
	var story: RiversideStory = _level.story
	assert_not_null(story.look)
	_put(OVER)
	story.look.hold_on(RiversideKit.to_world(RiversideStory.GAP_AT), 1.6, 0.0, RiversideStory.GAP_SOFT, true)
	await wait_seconds(1.35)
	var view: Transform3D = _player.view_transform()
	assert_lt((-view.basis.z).angle_to(RiversideKit.to_world(RiversideStory.GAP_AT) - view.origin), 0.12)


func test_g_a_bike_left_behind_comes_along() -> void:
	var bridge: BridgeCollapse = _bridge
	bridge._apply_state(BridgeCollapse.State.FALLING, 10.0)
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(ON_DECK) + Vector3(-0.8 * index - 12.0, 0.3, 0.0))
	_put(OVER)
	bridge._over_for = BridgeCollapse.BIKE_SECONDS - 0.2
	await wait_seconds(1.6)
	assert_true(bridge.is_way_back_gone())
	assert_gt(RiversideKit.to_model((_level.get_node(^"Bike0") as Vehicle).global_position).z, 40.0, "one bike for one rider")


## The dead are not waited for on the near side. They get up at the first checkpoint of the steppe, where a bike of that
## level stands for each of the four.
func test_h_the_dead_hold_nobody_up() -> void:
	# Nobody is really connected as peer 2.
	_stress.set_physics_process(false)
	var fallen: Player = PLAYER.instantiate() as Player
	fallen.name = "2"
	add_child_autofree(fallen)
	fallen.global_position = RiversideKit.to_world(ON_DECK)
	_put(OVER)
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(OVER) + Vector3(2.0 + index, 0.4, 2.0))
	_bridge._apply_state(BridgeCollapse.State.FALLING, 10.0)
	_bridge._over_for = 0.0
	await wait_seconds(BridgeCollapse.OVER_SECONDS + 0.6)
	assert_false(_bridge.is_way_back_gone(), "a living one is still on the near side")
	fallen.is_dead = true
	await wait_seconds(BridgeCollapse.OVER_SECONDS + 0.6)
	assert_true(_bridge.is_way_back_gone(), "only the living count")
	assert_eq((load("res://levels/steppe_road/steppe_road.gd") as GDScript).get_script_constant_map()["BIKE_COUNT"], 4)
