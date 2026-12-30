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
	# As in the game: the scene under the bridge is long over.
	(_level.story as RiversideStory).intro.end()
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
	friend.place(RiversideKit.to_world(ON_DECK), 0.0)
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(OVER) + Vector3(2.0 + index, 0.4, 2.0))
	_put(OVER)
	await wait_seconds(BridgeCollapse.OVER_SECONDS + 0.6)
	assert_false(_bridge.is_way_back_gone(), "he is still on the wide part")
	friend.place(_bridge.edge_at(Vector3(4.1, -2.5, BridgeCollapse.HE_FROM + 1.0)).origin, 0.0)
	await wait_seconds(BridgeCollapse.OVER_SECONDS + BridgeCollapse.gone_seconds() + 0.8)
	assert_true(_bridge.is_way_back_gone())
	assert_gt(_ground(Vector3(1507.0, 10.6, -46.5)), 9.0, "what stands on the near bank stands")
	for strip: Vector3 in STRIPS:
		assert_lt(_ground(strip), 5.8, "nothing to walk on at %s" % strip)
	for along: float in [-42.0, -36.0, -30.0, -24.0]:
		assert_lt(_ground(Vector3(1503.0, 9.2, along)), 5.0, "nothing of the deck is left at %.0f" % along)
	assert_false(_bridge._sag.find_children("*", "MeshInstance3D", true, false).any(
		func(mesh: Node) -> bool: return (mesh as MeshInstance3D).is_visible_in_tree()), "all of it is in the river")
	assert_false(_bridge._pier.visible)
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
	_bridge._apply_state(BridgeCollapse.State.GONE, BridgeCollapse.gone_seconds() + 1.0)
	for strip: Node3D in _bridge._strips:
		assert_false(strip.visible, "under water")


## The edge runs back to the deck, then a breath of nothing, then the deck breaks: all of it before their eyes.
func test_f3_when_the_edge_is_gone_the_whole_deck_breaks() -> void:
	assert_eq(_bridge._strips.size(), BridgeCollapse.STRIPS_IN_ALL)
	assert_gt(BridgeCollapse.strip_falls_at(0), RiversideStory.GAP_SOFT + 0.4, "the eyes are there first")
	assert_gt(BridgeHand.climbs_at() + BridgeCollapse.strip_falls_at(0), BridgeCollapse.strikes_at(), "and it strikes the water before he climbs out")
	var breaks: float = BridgeCollapse.breaks_at()
	assert_almost_eq(breaks - BridgeCollapse.strip_falls_at(BridgeCollapse.STRIPS_IN_ALL - 1), BridgeCollapse.BREAK_BREATH, 0.001)
	_bridge._apply_state(BridgeCollapse.State.GONE, breaks - 0.1)
	assert_false(_bridge._is_broken)
	assert_true(_bridge._whole_meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.visible))
	var hangs: Transform3D = _bridge._sag.global_transform
	_bridge._apply_state(BridgeCollapse.State.GONE, breaks + 0.0001)
	assert_true(_bridge._is_broken)
	for half: Node3D in _bridge._halves:
		assert_true(half.visible)
		assert_almost_eq(half.global_position, hangs.origin, Vector3.ONE * 0.01, "it begins where the deck hung")
	# While it folds the inner ends of the halves go down together and the outer ones hold.
	var inner: Vector3 = Vector3(0.0, 0.0, BridgeCollapse.BREAKS_AT)
	_bridge._apply_state(BridgeCollapse.State.GONE, breaks + BridgeCollapse.FOLD * 0.8)
	var near: Transform3D = _bridge._halves[0].global_transform
	var far: Transform3D = _bridge._halves[1].global_transform
	assert_almost_eq(near.origin, hangs.origin, Vector3.ONE * 0.01)
	assert_almost_eq((near * inner).y, (far * inner).y, 0.05)
	assert_lt((near * inner).y, (hangs * inner).y - 2.0)
	# Then it falls without a jump, and late comers see the same.
	var last: float = (near * inner).y
	for step: int in 40:
		_bridge._apply_state(BridgeCollapse.State.GONE, breaks + BridgeCollapse.FOLD * 0.8 + step * 0.04)
		var now: float = (_bridge._halves[0].global_transform * inner).y
		assert_between(last - now, -0.6, 1.2, "step %d" % step)
		last = now
	assert_lt(last, RiversideKit.OFFSET.y + BridgeCollapse.WATER_Y, "under water")
	_bridge._apply_state(BridgeCollapse.State.FALLING, 60.0)
	assert_false(_bridge._is_broken, "a checkpoint before it: whole again")
	assert_true(_bridge._whole_meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.visible))
	assert_true(_bridge._pier.visible)


## Nothing is lost and nothing doubled where the deck is cut in two.
func test_f5_the_halves_are_the_whole_deck() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(2.0, 1.0, 10.0)
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	var whole: MeshInstance3D = autofree(MeshInstance3D.new())
	whole.mesh = made
	var cut: Array[ArrayMesh] = MeshCut.halves(whole, Transform3D.IDENTITY, 1.0)
	assert_almost_eq(cut[0].get_aabb().end.z, 1.0, 0.001)
	assert_almost_eq(cut[1].get_aabb().position.z, 1.0, 0.001)
	assert_almost_eq(_area(cut[0]) + _area(cut[1]), _area(made), 0.001)


func _area(mesh: Mesh) -> float:
	var faces: PackedVector3Array = mesh.get_faces()
	var sum: float = 0.0
	for first: int in range(0, faces.size(), 3):
		sum += (faces[first + 1] - faces[first]).cross(faces[first + 2] - faces[first]).length() / 2.0
	return sum


## All over: their eyes are drawn round to it (that the feet stand still meanwhile: test_look_lock).
func test_f4_their_eyes_are_drawn_round_to_it() -> void:
	var story: RiversideStory = _level.story
	assert_not_null(story.look)
	_put(OVER)
	story.look.hold_on(RiversideKit.to_world(RiversideStory.GAP_AT), 1.6, 0.0, RiversideStory.GAP_SOFT, true)
	await wait_seconds(1.35)
	var view: Transform3D = _player.view_transform()
	assert_lt((-view.basis.z).angle_to(RiversideKit.to_world(RiversideStory.GAP_AT) - view.origin), 0.12)


## Whoever runs on down the hill, their bike left behind: it goes before they are out of sight of it, not five seconds later.
func test_f6_it_goes_while_the_first_of_them_still_sees_it() -> void:
	_bridge._apply_state(BridgeCollapse.State.FALLING, 60.0)
	_bridge._over_for = 0.0
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(ON_DECK) + Vector3(-0.8 * index - 12.0, 0.3, 0.0))
	(_level.story.friend as RoadFriend).place(RiversideKit.to_world(OVER), 0.0)
	_put(OVER)
	await wait_seconds(0.5)
	assert_false(_bridge.is_way_back_gone(), "near it their bikes are waited for a little")
	_put(Vector3(1497.2, 6.4, BridgeCollapse.SEEN_FROM.y + 0.5))
	await wait_seconds(0.3)
	assert_true(_bridge.is_way_back_gone())
	assert_true(_bridge.is_seen_from(_player.global_position), "and is seen from there")


## At the foot of the hill there is nothing to see: nobody's eyes and feet are held there.
func test_f7_nobody_is_held_to_look_at_a_hill() -> void:
	var story: RiversideStory = _level.story
	var eyes: LookLock = story.look
	eyes._left = 0.0
	eyes._hold_feet(false)
	var before: RiversideStory.Phase = story.phase
	story.phase = RiversideStory.Phase.CROSSING
	for place: Array in [[Vector3(1493.6, 4.6, 40.0), false], [OVER, true]]:
		_put(place[0])
		await wait_physics_frames(2)
		assert_eq(_bridge.is_seen_from(_player.global_position), place[1], str(place[0]))
		story._on_way_back_gone()
		assert_eq(eyes.is_on(), place[1], "held at %s" % place[0])
		assert_eq(_player.feet_locked, place[1])
		await wait_physics_frames(4)
		assert_eq(_player.feet_locked, place[1], "nothing else in the level lets them go")
	eyes._left = 0.0
	eyes._hold_feet(false)
	story.phase = before
	story._gap = RiversideStory.GapStep.BEFORE


## Whoever runs on over the bridge does not draw him along: he comes behind the last of them, and no nearer to the end than his
## last stop.
func test_f8_he_is_the_last() -> void:
	_stress.set_physics_process(false)
	var story: RiversideStory = _level.story
	var before: Dictionary = {"phase": story.phase, "gap": story._gap, "route": story._route, "lead": story._lead, "hold": story._hold_at}
	var was: BridgeCollapse.State = _bridge.state
	_bridge.state = BridgeCollapse.State.CREAKING
	story._gap = RiversideStory.GapStep.BEFORE
	story._is_edge_seen = true
	story._route = story.on_ground(RiversideStory.ROUTE_OVER)
	story._lead = RideLead.new()
	var other: Player = PLAYER.instantiate() as Player
	other.name = "2"
	add_child_autofree(other)
	var way: PackedVector3Array = story._route
	var lets_by: float = story._place_on_route(RiversideStory.LETS_BY_AT)
	var stop: float = story._place_on_route(RiversideStory.HIS_LAST_STOP)
	for case: Array in [[lets_by + 14.0, lets_by - 6.0, lets_by], [lets_by + 20.0, lets_by + 12.0, lets_by + 12.0 - RiversideStory.BEHIND_THEM], [stop + 9.0, stop + 8.0, stop]]:
		_player.global_position = PathWalker.point_at(way, float(case[0]))
		other.global_position = PathWalker.point_at(way, float(case[1]))
		story.friend.start(way, 0.0)
		story.friend.distance = lets_by - 4.0
		for tick: int in 1200:
			story._go_over([_player, other] as Array[Player], 1.0 / 60.0)
			story.friend.distance += story.friend.speed / 60.0
		assert_almost_eq(story.friend.distance, float(case[2]), 0.3, "one at %.0f, one at %.0f" % [case[0], case[1]])
	story.friend.halt()
	(story.friend as RoadFriend).place(RiversideKit.to_world(OVER), 0.0)
	_bridge.state = was
	story.phase = before["phase"]
	story._gap = before["gap"]
	story._route = before["route"]
	story._lead = before["lead"]
	story._hold_at = before["hold"]
	_stress.set_physics_process(true)


## Two of them ran down the hill far from each other, neither stands on the bridge any more: it comes down all the same.
func test_f9_it_falls_when_all_have_run_down_the_hill() -> void:
	_stress.set_physics_process(false)
	var other: Player = PLAYER.instantiate() as Player
	other.name = "2"
	add_child_autofree(other)
	var foot: Vector3 = BridgeCollapse.HILL_FOOT + Vector3.UP * 0.5
	other.global_position = RiversideKit.to_world(ON_DECK + Vector3(0.0, 0.0, -30.0))
	_put(foot)
	_bridge._apply_state(BridgeCollapse.State.CREAKING, 0.0)
	_bridge._waits = 0.0
	await wait_physics_frames(6)
	assert_eq(_bridge.state, BridgeCollapse.State.CREAKING, "one is still on the near side")
	assert_gt(_bridge._waits, 0.0, "but the time for the straggler runs")
	other.global_position = RiversideKit.to_world(foot + Vector3(1.5, 0.0, 0.0))
	await wait_physics_frames(6)
	assert_eq(_bridge.state, BridgeCollapse.State.FALLING)
	_stress.set_physics_process(true)


func test_g_a_bike_left_behind_comes_along() -> void:
	var bridge: BridgeCollapse = _bridge
	bridge._apply_state(BridgeCollapse.State.FALLING, 10.0)
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(ON_DECK) + Vector3(-0.8 * index - 12.0, 0.3, 0.0))
	_put(OVER)
	bridge._over_for = BridgeCollapse.BIKE_SECONDS - 0.2
	await wait_seconds(1.6)
	assert_true(bridge.is_way_back_gone())
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	assert_between(RiversideKit.to_model(bike.global_position).z, 14.0, 20.0, "one bike for one rider, at the head of the hill")
	await wait_physics_frames(60)
	var stands: Vector3 = RiversideKit.to_model(bike.global_position)
	assert_between(stands.y, 5.0, 6.6, "on the road, %s" % stands)
	assert_between(stands.z, 14.0, 20.0, "and it does not roll off by itself")
	assert_gt(-bike.global_basis.z.dot(RiversideKit.to_world(Vector3(1494.0, 3.6, 49.5)) - bike.global_position), 25.0, "it looks downhill")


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
