extends GutTest
## How Arman is lost behind the lone tree (the owner's change 21 of 2026-12-23): he is out of sight before the quickest
## repair is done, nobody can go after him meanwhile, he screams when the bikes are mended, and what is left lies there.

const STEP: float = 0.05
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: SteppeStory


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	await wait_physics_frames(4)


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, name_of)


func _player_at(at: Vector3, peer: int = 1) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.set_multiplayer_authority(peer)
	add_child_autofree(player)
	player.global_position = at
	return player


## The friend stands at the parking place and everybody stops there.
func _stop() -> void:
	_story.friend.place(_mark("marker_bikes_parked"), -PI / 2.0)
	_story.player_stops_for_test()
	# They look at the tyres, and he says that he goes behind the tree.
	while _story._gone_for < 0.0:
		_tick(STEP)


## The host's clock; his own steps go with it (he moves with the physics otherwise).
func _tick(seconds: float) -> void:
	for step: int in int(seconds / STEP):
		_story.tick(STEP)
		_story.friend._physics_process(STEP)


func _mend_all() -> void:
	for bike: Vehicle in _story.thorns.bikes_here():
		bike.tyres.set_to(BikeTyres.State.MENDED)


## The shortest time from the stop until `players` can have mended a bike each, two at one bike being twice as quick.
func _quickest(players: int) -> float:
	# The thorns: the least way of the wheel to one and to the other, and the fingers that close.
	var found: float = (TyreFeel.NOT_AT_FIRST + TyreFeel.APART) / TyreFeel.TURN_SPEED + 2.0 * TyreFeel.CLOSES + BikeTyres.THORN_HELD + BikeTyres.AFTER_THORNS
	var wound: float = 0.0
	for state: BikeTyres.State in [BikeTyres.State.PULLED, BikeTyres.State.TAPED]:
		wound += BikeTyres.SECONDS[state]
	var one: float = found + wound + BikeTyres.quickest_pumping()
	var pair: float = found + wound * RepairPoint.ASSIST_FACTOR + BikeTyres.quickest_pumping()
	return (one if players == 1 else minf(one, pair * 2.0))


## He takes his leave first, and is behind the tree soon: long before anybody who does not hurry is done.
func test_he_is_soon_behind_the_tree() -> void:
	_player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	await wait_physics_frames(2)
	_stop()
	var spent: float = 0.0
	while _story._behind_for < 0.0 and spent < 30.0:
		_tick(STEP)
		spent += STEP
	gut.p("behind the tree after %.1f s; quickest repair: 1 player %.1f s, 4 players %.1f s" % [spent, _quickest(1), _quickest(4)])
	assert_eq(_story.goodbye.step, ArmanGoodbye.Step.OVER, "he has filmed them")
	assert_lt(spent, _quickest(1) + 6.0)
	assert_lt(_story.friend.global_position.distance_to(_story.hiding_place()), 0.2)


func test_behind_the_trunk_nobody_at_the_bikes_can_see_him() -> void:
	_player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	await wait_physics_frames(2)
	_stop()
	_tick(16.0)
	# The fog moves with the pictures, not with the host's clock.
	await wait_seconds(SteppeStory.FOG_CLOSES + 0.3)
	assert_gte(_story._behind_for, 0.0)
	assert_lt(_story.fog.cleared, RoadFog.THICK - 0.1, "the fog has closed behind him")
	var him: Vector3 = _story.friend.global_position
	for place: String in ["marker_group_wait", "marker_bikes_parked", "marker_bike_01", "marker_bike_04"]:
		var far: float = him.distance_to(_mark(place))
		assert_gt(far, RoadFog.sight_at(1.0 - _story.fog.cleared), "%s: farther than one sees" % place)


func test_the_scream_waits_until_he_is_behind_the_trunk() -> void:
	_player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	await wait_physics_frames(2)
	_stop()
	_tick(SteppeStory.REPAIR_AFTER + 0.2)
	assert_eq(_story.phase, SteppeStory.Phase.REPAIR)
	_story.talk.stop()
	_mend_all()
	_tick(0.2)
	_story.talk.stop()
	assert_eq(_story.phase, SteppeStory.Phase.MENDED, "quicker than anybody could")
	assert_lt(_story._behind_for, 0.0, "he is still on his way")
	while _story._behind_for < 0.0:
		_tick(STEP)
		assert_eq(_story.phase, SteppeStory.Phase.MENDED)
	_tick(SteppeStory.SCREAM_AFTER - 0.3)
	assert_eq(_story.phase, SteppeStory.Phase.MENDED, "a moment behind it first")
	_tick(0.6)
	assert_eq(_story.phase, SteppeStory.Phase.SCREAM)
	assert_has(_story.narrator.heard, "S8_READY_S")


func test_he_does_not_scream_while_a_bike_is_flat() -> void:
	_player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	await wait_physics_frames(2)
	_stop()
	_tick(60.0)
	assert_eq(_story.phase, SteppeStory.Phase.REPAIR)
	assert_does_not_have(_story.narrator.heard, "S8_READY_S")
	assert_true(_story.friend.visible)


## He hums behind the trunk; once something breathes and all the flames lean to it; before the bikes are ready it is quiet,
## and only then somebody notices. The scream comes last.
func test_the_humming_stops_before_anybody_notices() -> void:
	var player: Player = _player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	await wait_physics_frames(2)
	_stop()
	var hum: TreeHum = _story.loss.hum
	while _story._behind_for < 0.0:
		_tick(STEP)
		assert_eq(hum.state, TreeHum.State.BEFORE, "not while he walks")
	_tick(SteppeStory.HUMS_AFTER + 0.2)
	assert_eq(hum.state, TreeHum.State.HUMS)
	assert_eq(_story.phase, SteppeStory.Phase.REPAIR)
	var bike: Vehicle = _story.thorns.bikes_here()[0]
	bike.tyres.set_to(BikeTyres.State.TAPED)
	bike.tyres.interactable().progress = 0.6
	_tick(0.1)
	assert_false(hum.has_breathed, "he has hardly begun")
	hum._process(SteppeStory.BREATH_AFTER.x + 0.1)
	_tick(0.1)
	assert_true(hum.has_breathed)
	hum._process(TreeHum.HUSHED.x + 0.05)
	assert_true(hum.is_hushed(), "he holds his breath for that one")
	hum._process(0.6)
	assert_gt((player.lighter.get(&"_draught") as Vector3).dot(hum.on), 0.7, "every flame leans to the bushes")
	hum._process(TreeHum.HUSHED.y)
	assert_almost_eq((player.lighter.get(&"_draught") as Vector3).length(), 0.0, 0.01, "and stands straight again")
	assert_false(hum.is_hushed())
	bike.tyres.set_to(BikeTyres.State.SEALED)
	bike.tyres.set(&"_strokes", 4)
	_tick(0.1)
	assert_eq(hum.state, TreeHum.State.CUT, "two strokes before the end")
	assert_does_not_have(_story.narrator.heard, "C1_MISSED")
	assert_eq(_story.phase, SteppeStory.Phase.REPAIR)
	_mend_all()
	_tick(0.2)
	assert_eq(_story.phase, SteppeStory.Phase.MENDED)
	while not _story.narrator.heard.has("C1_MISSED") and _story.phase == SteppeStory.Phase.MENDED:
		_tick(STEP)
	assert_eq(_story.phase, SteppeStory.Phase.MENDED, "noticed before the scream")
	assert_gt(_story.narrator.heard.find("C1_MISSED"), _story.narrator.heard.find("S8_READY_S"))
	while _story.phase == SteppeStory.Phase.MENDED:
		_tick(STEP)
	assert_eq(_story.phase, SteppeStory.Phase.SCREAM)


func test_the_wire_is_spoken_of_once() -> void:
	_player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	await wait_physics_frames(2)
	_stop()
	_tick(SteppeStory.REPAIR_AFTER + 0.2)
	_story.talk.stop()
	for round_: int in 2:
		_story.thorns._on_thorn(TyreFeel.THORNS, 1)
		_tick(0.2)
		_story.talk.stop()
	assert_eq(_story.narrator.heard.count("C1_WIRE"), 1)


## No wall: who goes after him comes out of the fog by the bikes again, and only that one.
func test_the_fog_leads_back_whoever_goes_after_him() -> void:
	var stays: Player = _player_at(_mark("marker_group_wait") + Vector3(-1.0, 0.3, 0.0))
	await wait_physics_frames(2)
	_stop()
	_tick(SteppeStory.REPAIR_AFTER + 0.2)
	assert_false(_story.leash.is_lost(stays.global_position))
	for place: String in ["marker_bike_01", "marker_bike_04", "marker_bikes_parked"]:
		assert_false(_story.leash.is_lost(_mark(place)), "%s: room to mend" % place)
	assert_true(_story.leash.is_lost(_story.hiding_place()))
	assert_true(_story.leash.is_lost(_mark("marker_bikes_parked") + Vector3(40.0, 0.0, 0.0)), "nor along the road")
	stays.global_position = SteppeStory.TRUNK + Vector3(0.0, 1.0, -9.0)
	_story.tick(STEP)
	await wait_seconds(FogLeash.FADE_OUT + FogLeash.BLACK + 0.3)
	assert_lt(stays.global_position.distance_to(_mark("marker_group_wait")), 2.5, "by the bikes again")
	assert_false(_story.leash.is_lost(stays.global_position))
	var ahead: Vector3 = -stays.global_basis.z
	assert_gt(ahead.dot((_mark("marker_bikes_parked") - stays.global_position).normalized()), 0.7, "looking at them")
	_story.phase = SteppeStory.Phase.SEARCH
	stays.global_position = SteppeStory.TRUNK + Vector3(0.0, 1.0, -9.0)
	_story.tick(STEP)
	await wait_seconds(FogLeash.FADE_OUT + FogLeash.BLACK + 0.3)
	assert_lt(stays.global_position.distance_to(SteppeStory.TRUNK), 12.0, "when they look for him the way is free")


func test_what_is_left_lies_by_the_tree_and_he_is_gone() -> void:
	var loss: TreeLoss = _story.loss
	watch_signals(loss)
	_story.friend.place(loss.spot, 0.0)
	loss.scream()
	loss.set_process(false)
	while loss.is_running and loss.clock < TreeLoss.FALL_AT - 0.1:
		loss.advance(STEP)
	assert_true(_story.friend.visible)
	assert_false((loss.get_node(^"JacketPiece") as Node3D).visible)
	while loss.is_running:
		loss.advance(STEP)
	assert_signal_emit_count(loss, "finished", 1)
	assert_true(loss.is_over)
	assert_false(_story.friend.visible, "his body is not here")
	assert_null(loss.get_node_or_null(^"TornArm"), "the script: nothing of himself")
	assert_true((loss.get_node(^"JacketPiece") as Node3D).visible)
	assert_true(loss.get_children().all(func(node: Node) -> bool: return not node is Decal), "the blood is the artist's: no second set")
	var cracked: Node3D = loss.camcorder.get_node(^"event_tree_camera") as Node3D
	assert_true(cracked.is_visible_in_tree(), "the camcorder lies there with its screen open")
	assert_false((loss.camcorder.get_node(^"Model") as Node3D).visible, "and only one of it")
	for left: Node3D in ([loss.get_node(^"JacketPiece"), loss.camcorder] as Array[Node3D]):
		assert_between(left.global_position.y - loss.grounded(left.global_position).y, -0.05, 0.4, "%s on the ground" % left.name)
		assert_lt(left.global_position.distance_to(loss.spot), 4.5, "%s where he stood" % left.name)


func test_his_voice_is_there_in_both_languages() -> void:
	for line: String in [TreeLoss.CRY, TreeLoss.BLOW]:
		for locale: String in ["ru", "en"]:
			assert_true(ResourceLoader.exists(DialogueDirector.VOICE_FOLDER % [locale, line]), "%s %s" % [locale, line])


func test_a_saved_game_goes_on_after_it() -> void:
	_story.set_state({"phase": 9})
	assert_eq(_story.phase, SteppeStory.Phase.AFTER, "the number old saves carry")
	assert_true(_story.loss.is_over)
	assert_false(_story.friend.visible)
	assert_true((_story.loss.get_node(^"JacketPiece") as Node3D).visible)
	assert_true(_story.bush.is_dreadful)
	assert_true(_story.tape_seen)


func test_a_saved_game_goes_on_with_the_scream() -> void:
	_player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	_story.set_state({"phase": 4})
	assert_eq(_story.phase, SteppeStory.Phase.MENDED, "the number old saves carry")
	assert_true(_story.friend.visible)
	assert_gte(_story._behind_for, 0.0, "he is behind the tree already")
	_tick(SteppeStory.SCREAM_AFTER + 0.3)
	assert_eq(_story.phase, SteppeStory.Phase.SCREAM)


## The host's call to play a recording finds its node on every peer, on both levels of the road.
func test_the_levels_carry_the_cutscene_node_from_the_start() -> void:
	assert_eq(_level.find_children("*", "CutscenePlayer", true, false).size(), 1)
	var riverside: Node = add_child_autofree(load("res://levels/riverside_road/riverside_road.tscn").instantiate())
	assert_eq(riverside.find_children("*", "CutscenePlayer", true, false).size(), 1)


## On his whole ride his wheels are on the road: the ground under him never falls away or comes up between two points.
func test_he_never_floats_on_his_ride() -> void:
	var way: PackedVector3Array = _story.ground_route(_story.road_way())
	var worst: float = 0.0
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var along: float = 0.0
	var length: float = PathWalker.length(way)
	while along < length:
		var at: Vector3 = PathWalker.point_at(way, along)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 6.0, 1))
		assert_false(hit.is_empty(), "ground under %s" % at)
		if not hit.is_empty():
			worst = maxf(worst, absf(at.y - (hit["position"] as Vector3).y))
		along += 0.5
	gut.p("farthest from the ground on %.0f m: %.3f m" % [length, worst])
	assert_lt(worst, 0.08)


## After the tape nobody gets into the bushes, and whoever tries says so.
func test_nobody_goes_into_the_bushes() -> void:
	var player: Player = _player_at(_mark("marker_tree_evidence") + Vector3.UP * 0.3)
	_story.set_state({"phase": 9})
	await wait_physics_frames(3)
	assert_gt(_story.bush.distance_of(_mark("marker_tree_evidence")), 1.0, "the place where he stood can be searched")
	assert_gt(_story.bush.distance_of(_story.clues.camera_at), 1.0)
	player.global_position = _story.bush.global_position - _story.loss.on * (FearBush.EDGE + 0.5) + Vector3.UP * 0.3
	_tick(0.2)
	assert_has(_story.narrator.heard, "S9_NO_WAY")
	assert_true(player.test_move(player.global_transform, _story.loss.on * 3.0), "the thicket stops them")


## The phone tells them that nobody will come; the first who looks says it for all.
func test_the_first_phone_finds_no_signal() -> void:
	var player: Player = _player_at(_story.clues.camera_at + Vector3(0.0, 0.3, 1.0))
	await wait_physics_frames(2)
	_story.phase = SteppeStory.Phase.SEARCH
	_story.loss.skip_to_end()
	_story._on_camera_taken(player)
	assert_eq(_story.phase, SteppeStory.Phase.GATHER)
	assert_eq(_story.clues.item.holder_id, 1, "it is out of the grass and in the hand of whoever took it")
	var left: Array[Node] = _story.loss.camcorder.get_children().filter(func(part: Node) -> bool: return part is VisualInstance3D == false and part is Node3D and (part as Node3D).is_visible_in_tree())
	assert_true(left.is_empty(), "and not in the grass as well")
	while _story.phase == SteppeStory.Phase.GATHER:
		_tick(STEP)
	assert_eq(_story.phase, SteppeStory.Phase.PHONE, "no scene in a test: the tape is over at once")
	assert_eq(player.pocket_light.kind, PocketLight.Kind.NONE)
	_tick(16.0)
	assert_has(_story.narrator.heard, "S9_PHONES_S")
	assert_eq(_story.phase, SteppeStory.Phase.PHONE, "somebody has to look")
	await wait_until(func() -> bool: return not player.camera_strap.is_out(), 4.0)
	player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_false(PocketLight.finds_network(player))
	_tick(0.3)
	assert_eq(_story.phase, SteppeStory.Phase.AFTER)
	assert_has(_story.narrator.heard, "S9_NO_SIGNAL_S")


## The one who took the camera stands with it before the face; the recording is asked for once, whatever comes again.
func test_the_recording_goes_on_once() -> void:
	var player: Player = _player_at(_story.clues.camera_at + Vector3(0.0, 0.3, 1.0))
	await wait_physics_frames(2)
	_story.phase = SteppeStory.Phase.SEARCH
	_story.loss.skip_to_end()
	_story._on_camera_taken(player)
	assert_true(_story.circle.holds(player))
	assert_true(player.keys_go_elsewhere())
	_story.circle.tape_wanted.emit()
	assert_eq(_story.phase, SteppeStory.Phase.PHONE)
	assert_true(_story.tape_seen)
	assert_false(_story.circle.is_on())
	_tick(16.0)
	_story.circle.tape_wanted.emit()
	_tick(1.0)
	assert_eq(_story.phase, SteppeStory.Phase.PHONE)
	assert_eq(_story.narrator.heard.count("S9_WHISTLE_S"), 1)


## Loaded again in the middle of it nobody is left standing with the camera, and it lies in the grass again.
func test_a_checkpoint_in_the_middle_lets_everybody_go() -> void:
	var player: Player = _player_at(_story.clues.camera_at + Vector3(0.0, 0.3, 1.0))
	await wait_physics_frames(2)
	_story.phase = SteppeStory.Phase.SEARCH
	_story.loss.skip_to_end()
	_story._on_camera_taken(player)
	var saved: Dictionary = _story.get_state()
	assert_true(player.keys_go_elsewhere())
	_story.set_state(saved)
	assert_false(_story.circle.is_on())
	assert_false(player.keys_go_elsewhere())
