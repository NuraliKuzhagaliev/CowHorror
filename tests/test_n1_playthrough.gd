extends GutTest
## Chapter 1 played through the real code paths with the bot (tests/bot/bot_n1.gd): ride, station, toilet, crow,
## tree, scream, camera, recording (clip #1), the cow, the chase along the road and the ruts, the farm zone.

const LEVEL: PackedScene = preload("res://levels/n1_station/n1_station.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.25


## A checkpoint service that records instead of writing the developer's real save.
class FakeService:
	extends CheckpointService
	var reached_ids: Array[String] = []

	func reach(level: Node, checkpoint_id: String, spawn: Vector3, level_index: int) -> void:
		reached_ids.append(checkpoint_id)
		last = snapshot(level, checkpoint_id, spawn, level_index)


var _level: Node3D
var _story: N1Story
var _director: ChapterDirector
var _deaths: DeathDirector
var _service: FakeService
var _log: TapeLog
var _players: Array[Player] = []
var _requested: Array[int] = []


func before_each() -> void:
	SeedService.seed_value = 4242
	_requested.clear()
	_players.clear()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	_log = add_child_autofree(TapeLog.new())
	_service = add_child_autofree(FakeService.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_director = add_child_autofree(ChapterDirector.new())
	_director.profile_path = "user://test_n1_profile.json"
	_director.save_path = "user://saves/test_n1_save.json"
	_director.cooldown_msec = 0
	_director.level_requested.connect(func(index: int) -> void: _requested.append(index))
	_level = add_child_autofree(LEVEL.instantiate())
	_story = _level.get("story") as N1Story


func _team(size: int) -> void:
	for index: int in size:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(index + 1)
		player.character = index
		player.position = Vector3(float(index), 0.5, 0.0)
		add_child_autofree(player)
		_players.append(player)
	await wait_physics_frames(2)


## Advances every clock by hand: the story, Arman and the cow.
func _advance(delta: float) -> void:
	(_level.get_node("Arman") as ScriptedMover).advance(delta)
	_story.tick(delta)
	if _story.chase.stage in [N1Chase.Stage.APPROACH, N1Chase.Stage.CHASE, N1Chase.Stage.EDGE]:
		(_level.get_node("Cow") as N1Zorka).advance(delta)


## Puts the story straight into a phase (as a restored save would), without its entry actions.
func _force(phase: N1Story.Phase) -> void:
	_story._started = true
	_story.phase = phase


func _bot() -> BotN1:
	return BotN1.new(_level, _players, _advance)


func _heard() -> Array[String]:
	return (_level.get("narrator") as StoryNarrator).heard


func test_the_whole_chapter_is_playable_solo() -> void:
	await _team(1)
	var bot: BotN1 = _bot()
	await bot.ride_behind_arman()
	assert_eq(_story.phase, N1Story.Phase.STATION)
	assert_has(_heard(), "N1_ARM_001")
	assert_has(_heard(), "N1_ARM_004")
	assert_does_not_have(_heard(), "N1_ARM_003", "the Danil joke needs Danil")
	await bot.station_and_toilet()
	assert_has(_heard(), "N1_ARM_010")
	assert_has(_heard(), "N1_ARM_011")
	assert_has(_heard(), "N1_ARM_012")
	assert_has(_heard(), "N1_GRP_013")
	assert_true((_level.get_node("Outhouse") as N1Outhouse).crow_done, "the crow flew for the opener")
	assert_true(await bot.wait_for_the_scream())
	assert_true(_level.get_node("PropJacket").visible, "the clothes lie at the tree after the scream")
	assert_false((_level.get_node("Camcorder") as WorldItem).dormant)
	await bot.find_the_camera()
	assert_eq(_story.phase, N1Story.Phase.COW)
	assert_eq(_log.clips().size(), 1, "clip #1 is Arman's tape")
	assert_eq(_log.clips()[0]["best"], "ARMAN_TAPE")
	assert_eq(_log.clips()[0]["quality"], 35)
	assert_eq(_service.reached_ids, ["cp1_2"], "the recording saves cp1_2")
	var survived: bool = await bot.ride(BotN1.escape_path(), 14.0, 9.0, _players[0])
	assert_true(survived, "a rider at 14 / 9 m/s is never caught")
	assert_eq(_director.chapter, 2)
	assert_has(_requested, Chapters.level_index(2))
	assert_has(_heard(), "N1_GRP_030_S")
	assert_eq(bot.beats, ["ride", "station", "toilet", "check", "scream", "camera", "recording"])


func test_a_rider_who_stops_in_the_corn_dies() -> void:
	await _team(1)
	var cow: N1Zorka = _level.get_node("Cow") as N1Zorka
	_force(N1Story.Phase.COW)
	_story.chase.start()
	cow.global_position = Vector3(36.0, 0.0, -1280.0)
	var rider: Player = _players[0]
	rider.global_position = Vector3(80.0, 0.5, -1300.0)
	(_level.get_node("Bike0") as Vehicle).occupants = [rider.get_multiplayer_authority()]
	_story.chase.speed_override[rider.get_multiplayer_authority()] = 0.0
	_story.chase.stage = N1Chase.Stage.CHASE
	for i: int in 200:
		_advance(STEP)
		if rider.is_dead:
			break
	assert_true(rider.is_dead, "she is at the floor speed and gets him")


func test_a_player_in_the_shop_cannot_be_caught() -> void:
	await _team(1)
	var cow: N1Zorka = _level.get_node("Cow") as N1Zorka
	_story.chase.start()
	_story.chase.stage = N1Chase.Stage.CHASE
	_players[0].global_position = Vector3(58.0, 0.5, -950.0)
	cow.global_position = Vector3(56.0, 0.0, -950.0)
	for i: int in 40:
		_story.chase.tick(STEP)
	assert_false(_players[0].is_dead)
	assert_eq(_story.chase.target_peer, 0, "nobody in reach: the shop is a refuge")


func test_the_cow_stops_at_the_edge_and_goes_away() -> void:
	await _team(1)
	var cow: N1Zorka = _level.get_node("Cow") as N1Zorka
	_force(N1Story.Phase.CHASE_CORN)
	_story.chase.start()
	_story.chase.stage = N1Chase.Stage.CHASE
	cow.global_position = Vector3(350.0, 0.0, -1580.0)
	_players[0].global_position = Vector3(425.0, 0.5, -1595.0)
	for i: int in 80:
		_advance(STEP)
	assert_gte(_story.phase, N1Story.Phase.EDGE)
	assert_lt(cow.global_position.x, N1Rules.EDGE_X + 0.5)
	assert_eq(_story.chase.stage, N1Chase.Stage.GONE)
	assert_false(cow.visible)


func test_the_chapter_ends_twelve_seconds_after_the_first_player_arrives() -> void:
	await _team(2)
	_force(N1Story.Phase.EDGE)
	_players[0].global_position = N1Rules.FARM_ZONE_CENTRE + Vector3(0.0, 0.5, 0.0)
	_players[1].global_position = Vector3(100.0, 0.5, -1400.0)
	for i: int in 40:
		_story.tick(STEP)
	assert_eq(_story.phase, N1Story.Phase.EDGE, "the second player is still out")
	for i: int in 30:
		_story.tick(STEP)
	assert_eq(_director.chapter, 2)


func test_players_over_the_crow_rule_a_hovering_player_delays_the_scream() -> void:
	await _team(1)
	_force(N1Story.Phase.TREE)
	_story._start_tree()
	(_level.get_node("Arman") as ScriptedMover).place(N1Rules.ABDUCTION, 0.0)
	_players[0].global_position = N1Rules.ABDUCTION + Vector3(5.0, 0.5, 0.0)
	for i: int in int(40.0 / STEP):
		_advance(STEP)
	assert_eq(_story.phase, N1Story.Phase.TREE, "somebody is watching")
	assert_has(_heard(), "N1_ARM_015")
	for i: int in int(60.0 / STEP):
		_advance(STEP)
	assert_true(_story.moved_on, "at 90 s he walks 25 m on")
	assert_has(_heard(), "N1_ARM_016")
	_players[0].global_position = N1Rules.CHECKPOINT_SPAWN
	for i: int in int(30.0 / STEP):
		_advance(STEP)
	assert_gte(_story.phase, N1Story.Phase.SCREAM)


func test_save_and_restore_at_each_checkpoint_phase() -> void:
	await _team(1)
	var snapshot: Dictionary = _service.snapshot(_level, "cp1_2", N1Rules.CHECKPOINT_SPAWN, Chapters.level_index(1))
	var saved: Dictionary = (snapshot["world"] as Dictionary)
	var story_key: String = str(_level.get_path_to(_story))
	assert_true(saved.has(story_key), "the story is stateful")
	for phase: N1Story.Phase in [N1Story.Phase.STATION, N1Story.Phase.SCREAM, N1Story.Phase.TAPE, N1Story.Phase.CHASE_CORN]:
		_story.phase = phase
		var state: Dictionary = _story.get_state()
		_story.set_state(state)
		assert_eq(_story.phase, N1Story.restore_phase(int(phase)), N1Story.Phase.keys()[phase])
	# A restore in the chase phases puts the cow back at the road start, hidden until she appears again.
	assert_false((_level.get_node("Cow") as N1Zorka).visible)
	_story.set_state({"phase": int(N1Story.Phase.FIND)})
	assert_true(_level.get_node("PropJacket").visible, "the find restarts with the props in place")
	_story.set_state({"phase": int(N1Story.Phase.STATION)})
	assert_false(_level.get_node("PropJacket").visible)
	assert_false((_level.get_node("Outhouse") as N1Outhouse).crow_done, "the scare can happen again after a reload")


func test_the_outhouse_scare_happens_once() -> void:
	await _team(1)
	var outhouse: N1Outhouse = _level.get_node("Outhouse") as N1Outhouse
	var flights: Array[int] = []
	outhouse.crow_flew.connect(func() -> void: flights.append(1))
	outhouse.fire_crow(_players[0])
	outhouse.fire_crow(_players[0])
	assert_eq(flights.size(), 1)


func test_the_chapter_waits_in_the_shop_pacing_not_chasing() -> void:
	await _team(1)
	var cow: N1Zorka = _level.get_node("Cow") as N1Zorka
	_players[0].global_position = Vector3(58.0, 0.5, -950.0)
	_story.chase.start()
	for i: int in int(80.0 / STEP):
		_story.chase.tick(STEP)
		cow.advance(STEP)
	assert_eq(_story.chase.stage, N1Chase.Stage.APPROACH, "she paces outside")
	assert_lt(cow.global_position.distance_to(N1Rules.SHOP_DOOR + Vector3(-20.0, 0.0, 0.0)), 6.0)
	assert_false(_players[0].is_dead)


func test_he_walks_to_the_tree_with_the_walk_away_clip_and_stops_at_the_trunk() -> void:
	await _team(1)
	var mover: ScriptedMover = _level.get_node("Arman") as ScriptedMover
	var body: ArmanNpc = mover.get_node("Body") as ArmanNpc
	mover.place(N1Rules.SCARED_SPOT, 0.0)
	_story._apply_dismount()
	await wait_seconds(0.2)
	_force(N1Story.Phase.TREE)
	_story._start_tree()
	assert_eq(body.current_clip(), ArmanNpc.CLIP_WALK_AWAY)
	_players[0].global_position = N1Rules.CHECKPOINT_SPAWN
	for i: int in int(1.0 / STEP):
		_advance(STEP)
	assert_almost_eq(mover.speed, ArmanNpc.WALK_AWAY_SPEED, 0.001)
	for i: int in int(ArmanNpc.WALK_AWAY_SECONDS / STEP):
		_advance(STEP)
	assert_almost_eq(mover.speed, N1Rules.ARMAN_WALK_SPEED, 0.001, "after the one cycle he walks on")
	for i: int in int(40.0 / STEP):
		if not mover.is_moving:
			break
		_advance(STEP)
	assert_false(mover.is_moving)
	assert_eq(body.current_clip(), ArmanNpc.CLIP_AT_TREE)
	var heading: Vector3 = (N1Rules.ABDUCTION - N1Rules.SCARED_SPOT).normalized()
	var forward: Vector3 = -mover.global_basis.z
	assert_gt(forward.dot(heading), 0.99, "he faces the way he walked: at the trunk")
	var trunks: int = 0
	for child: Node in _level.get_children():
		if child.name.begins_with("Trunk"):
			trunks += 1
	assert_eq(trunks, 2)
