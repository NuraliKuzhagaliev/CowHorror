class_name SteppeStory
extends Node
## Chapter 1 after the time skip (docs/story/SCRIPT_2026-12-22.md, location 3). The team rides along the embankment road
## into thicker and thicker fog, over thorns that nobody sees (`ThornStop`): they mend the tyres by the lone tree. Arman
## goes behind it, films them from there and is dragged off into the field of thorns before their eyes (TreeTaking). They
## shout after him and are left with his camera. Something comes through the field, they run for the bikes, and she
## stands on the road behind them (`CowReveal`). She runs them down the road into the corn that leads to the farm.
## Every decision is the host's; the other peers get the sounds, lines and the cow's presence by RPC.

enum Phase { SEAT, RIDE, STOP, REPAIR, LEAVES, WAIT, SCREAM, SEARCH, TAPE, AFTER, REVEAL, WALK, FIELD, DONE }

## This level's index in Main.LEVELS.
const LEVEL_INDEX: int = 13
const SPEAKER: String = "N1_SPK_ARMAN"
const RIDE_SPEED: float = 6.0
const WAIT_SPEED: float = 1.5
const LAG_FROM: float = 8.0
const LAG_SPAN: float = 20.0
const WALK_SPEED: float = 2.4
const NEAR_TEAM: float = 18.0
const HOLD_AT: float = 16.0
const GO_AT: float = 10.0
const SEAT_DELAY: float = 1.5
## Seconds after the stop until those who still sit on a bike are put on their feet.
const DISMOUNT_AFTER: float = 7.0
## Behind the tree he films them for so long; then he hears something and calls, and it comes for him when somebody of
## the team is near enough to see it and looks, or after so many seconds more. With nobody in reach at all it waits.
const FILM_SECONDS: float = 10.0
const TAKE_NEAR: float = 14.0
const TAKE_TEAM: float = 45.0
const CALLED_SECONDS: float = 5.0
const WAIT_SECONDS: float = 42.0
## What he says during it: seconds into TreeTaking, and the key.
const TAKE_LINES: Array = [[4.6, "FR_TAKE_NOTICE"], [7.4, "FR_TAKE_RUN"], [9.5, "FR_TAKE_DRAG_1"], [12.2, "FR_TAKE_DRAG_2"]]
## His steps towards the others: round the trunk on the side away from where the camera falls.
const RUN_BY: Array[Vector3] = [Vector3(180.4, 6.45, 12.4), Vector3(179.8, 6.4, 9.6)]
const TRUNK: Vector3 = Vector3(178.0, 6.4, 13.3)
## From the moment he is gone until it is quiet enough to go and look for him.
const QUIET_AFTER: float = 4.0
## The frames of the taking that join the team's tape (shares of it): while he is still in the picture.
const TEAM_TAPE_AT: Array[float] = [0.1, 0.2, 0.3, 0.45]
## At the wall of thorns they shout, and he answers from farther and farther: seconds after the first shout, metres past
## the place where he was lost, the line and his voice.
const SHOUT_REACH: float = 7.0
const SHOUT_LIMIT: float = 12.0
const ANSWERS: Array = [
	[2.2, 6.0, "TREE_ANSWER_1", "arman_take_run"], [6.0, 45.0, "TREE_ANSWER_2", "arman_take_drag"],
	[10.5, 95.0, "TREE_ANSWER_3", "arman_take_drag"],
]
const LOOK_HALF_ANGLE: float = deg_to_rad(38.0)
const LOOK_RANGE: float = 170.0
## After the tape somebody runs through the field towards them: seconds between two bursts of it, and how much nearer
## (share of the way to the tree) each one is.
const STEPS_EVERY: float = 3.2
const STEPS_NEARER: float = 0.22
## Back at the bikes: somebody of the team so near to the place, and the others here too or so many seconds later.
const BACK_REACH: float = 5.0
const BACK_TEAM: float = 22.0
const BACK_WAIT: float = 8.0
## Nobody goes back to the bikes: she shows herself all the same.
const AFTER_LIMIT: float = 60.0
## She waits this long for them to get on their bikes (nearer than CLOSE she waits for nothing).
const HEAD_START: float = 14.0
const CLOSE: float = 10.0
const TRIGGER_REACH: float = 3.5
const CORN_HALF_WIDTH: float = 45.0
## The farm begins at the very end of the corn: at this marker, when the first has been here so long and the others are
## near, or after a longer wait without them.
const FARM_MARK: String = "trigger_load_farm"
const FARM_REACH: float = 9.0
const FARM_AFTER: float = 2.5
const FARM_TEAM: float = 14.0
const FARM_WAIT: float = 12.0
## She pushes through the corn behind them when they come there, so far back.
const FARM_COW_BEHIND: float = 14.0
const RETRY_AFTER: float = 1.4
## After a death nothing hunts anybody until every peer has moved its player back.
const CALM_AFTER_RETRY: float = 1.5
## A kill scene that never reports back is given up on.
const KILL_LIMIT: float = 20.0
## After a kill in the chase that the team survives she stays over the body so long, then goes.
const CHASE_AFTER_KILL: float = 9.0
## A retry of the chase puts the bikes back in a file along the road, this far apart, starting this far ahead of the
## parking place where the team stands (never on top of anybody).
const BIKE_SPACING: float = 2.6
const BIKES_AHEAD: float = 4.0
const THICKET_HIDES: float = 6.0
## The line of the notebook for each part.
const OBJECTIVES: Dictionary[Phase, String] = {
	Phase.RIDE: "N1_OBJ_RIDE", Phase.REPAIR: "ROAD_OBJ_TYRES", Phase.LEAVES: "N1_OBJ_WAIT", Phase.SEARCH: "N1_OBJ_FIND",
	Phase.AFTER: "ROAD_OBJ_BIKES", Phase.WALK: "FR_OBJ_ROAD", Phase.FIELD: "FR_OBJ_FIELD",
}
const HERD_YAWS: Array[float] = [0.4, 2.1, -1.3, 3.0, -0.2, 1.1]

var phase: Phase = Phase.SEAT
var phase_time: float = 0.0
var friend: RoadFriend
var narrator: StoryNarrator
var clues: RoadClues
var taking: TreeTaking
## The flat tyres and their repair.
var thorns: ThornStop
## She stands on the road behind them.
var reveal: CowReveal
var fog: RoadFog
## What his camcorder films on the way and at the tree: the tape they watch.
var footage: ArmanFootage
var cow: N1Zorka
## How she comes and goes: never in anybody's view.
var stage: CowStage
var herd: Array[HerdCow] = []
## The herd when she comes through it (`HerdScatter`).
var scatter: HerdScatter
## Back on the bikes after the tape: she runs them down the road, out of the herd and through the corn (`SteppeChase`).
var chase: SteppeChase
## The camera of the tree is watched.
var tape_seen: bool = false

var _level: Node3D
var _steppe: Node3D
var _route: PackedVector3Array
var _holding: bool = false
var _called_at: float = -1.0
var _take_line: int = 0
var _taken_at: float = -1.0
var _warned: bool = false
var _field_said: bool = false
## Seconds since somebody stood at the wall of thorns (-1: nobody yet), and how often he has answered.
var _shout_clock: float = -1.0
var _answers: int = 0
var _steps: int = 0
var _steps_in: float = 0.0
var _back_for: float = 0.0
## From the catch until the team stands at the retry point again.
var _restarting: bool = false
## Who held Arman's camera when the last of them was caught (0: nobody): they have it again after the retry.
var _camera_back_to: int = 0
var _calm: float = 0.0
var _kills: int = 0
var _rim: OmniLight3D
var _retry_at: Vector3 = Vector3.INF
var _farm_clock: float = 0.0
var _marks: Dictionary[String, Vector3] = {}
var _saved: Dictionary = {}
var _patience: TeamPatience = TeamPatience.new()


static func create(level: Node3D) -> SteppeStory:
	var story: SteppeStory = SteppeStory.new()
	story.name = "Story"
	story._level = level
	story._steppe = level.get(&"steppe") as Node3D
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	var start: Vector3 = SteppeKit.marker(story._steppe, "spawn_loc03") + Vector3(5.0, 0.2, 0.0)
	story.fog = level.get(&"fog") as RoadFog
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = start
	story.friend.rotation.y = -PI / 2.0
	level.add_child(story.friend)
	story.cow = N1Zorka.new()
	story.cow.name = "Cow"
	story.cow.visible = false
	story.cow.collision_layer = 0
	level.add_child(story.cow)
	for label: Node in story.cow.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	level.add_child(story)
	return story


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	multiplayer.peer_connected.connect(_on_peer)
	RoadScenes.register()
	for point: String in [
			"spawn_loc03", "trigger_thorns", "marker_bikes_parked", "marker_friend_leaves_bike",
			"marker_group_wait", "marker_arman_film", "marker_tree_evidence", "marker_field_edge_shout",
			"marker_field_steps_source", "path_arman_drag_04", "path_arman_drag_05", "trigger_cow_reveal",
			"trigger_herd_warn", "trigger_field_enter", FARM_MARK]:
		_marks[point] = SteppeKit.marker(_steppe, point)
	clues = RoadClues.create(_level, _steppe, SteppeKit.marker(_steppe, "marker_arman_camera"))
	clues.camera_taken.connect(_on_camera_taken)
	# His own camcorder lies in the grass, in the torn hand (TreeTakingStage).
	clues.leave_out("event_tree_camera")
	footage = ArmanFootage.create(_level)
	ArmanTapeView.attach.call_deferred(_level, footage)
	_let_her_through_the_herd()
	_build_rim()
	stage = CowStage.new(cow, func(shown: bool, at: Vector3, yaw: float) -> void: _apply_cow.rpc(shown, at, yaw))
	stage.cover = _hidden_by_the_thicket
	add_to_group(&"stateful")
	thorns = ThornStop.create(_level, _steppe, friend)
	thorns.spare_given.connect(func() -> void: narrator.say(SPEAKER, "ROAD_SPARE_TAPE"))
	reveal = CowReveal.create(self, cow, stage, fog, LookLock.create(_level), narrator, _steppe)
	reveal.finished.connect(_on_revealed)
	_build_taking()
	_build_herd()
	scatter = HerdScatter.create(self, cow, stage, herd)
	chase = SteppeChase.create(self, cow, stage, scatter, narrator, _steppe)
	chase.fog = fog
	chase.caught.connect(_on_chase_caught)
	_retry_at = _marks["marker_group_wait"]


func _build_taking() -> void:
	# The ground is asked from the physics, which knows the new level only after its first step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var spot: Vector3 = ground_route([_marks["marker_arman_film"]])[0]
	var mouth: Vector3 = ground_route([_marks["path_arman_drag_04"]])[0]
	var run: PackedVector3Array = ground_route([spot] + RUN_BY)
	taking = TreeTaking.create(_level, friend, mouth, spot, run, TRUNK)
	footage.camcorder = taking.stage.camcorder
	clues.place_camera(taking.stage.camera_rest().origin, taking.stage.camcorder)
	taking.finished.connect(_on_taken)
	if not _saved.is_empty():
		set_state(_saved)


## The herd is closed off for the players by an invisible wall; she comes through it.
func _let_her_through_the_herd() -> void:
	for node: Node in _steppe.find_children("*herd_barrier*", "PhysicsBody3D", true, false):
		cow.add_collision_exception_with(node)


## A weak cold light beside and above her, on her alone, so that her shape stands out from the dark.
func _build_rim() -> void:
	_rim = OmniLight3D.new()
	_rim.name = "Rim"
	_rim.light_color = Color(0.6, 0.72, 1.0)
	_rim.light_energy = 5.0
	FigureLight.limit(_rim)
	_rim.light_specular = 0.0
	_rim.omni_range = 9.0
	_rim.position = Vector3(2.4, 3.2, -1.6)
	cow.add_child(_rim)


## The herd of ordinary cows: they stand and chew and turn their heads after those who come near.
func _build_herd() -> void:
	var spots: PackedVector3Array = SteppeKit.markers(_steppe, "marker_herd_cow_")
	for index: int in spots.size():
		var one: HerdCow = HerdCow.new()
		one.name = "HerdCow%d" % index
		one.ear_tag = index + 1
		one.position = spots[index]
		one.rotation.y = HERD_YAWS[index % HERD_YAWS.size()]
		_level.add_child(one)
		herd.append(one)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		friend.send_state(peer_id)
		clues.send_state(peer_id)
		if taking != null:
			taking.send_state(peer_id)
		thorns.send_state(peer_id)
		fog.send_state(peer_id)
		reveal.send_state(peer_id)
		_apply_cow.rpc_id(peer_id, cow.visible, cow.global_position, cow.rotation.y)
		chase.send_state(peer_id)


func _physics_process(delta: float) -> void:
	tick(delta)


## What DreadDirector asks of a story.
func dread_cow_shown() -> bool:
	return cow.visible


func dread_quiet() -> bool:
	return phase == Phase.WAIT or phase == Phase.SCREAM


func dread_corn() -> bool:
	return phase == Phase.FIELD


## The story goes on with the living: the dead watch until the next checkpoint raises them, and nobody waits for them.
static func living(everybody: Array[Player]) -> Array[Player]:
	return everybody.filter(func(player: Player) -> bool: return not player.is_dead)


## Host: one step of the story. With nobody alive in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = living(Graybox.players(get_tree()))
	if not multiplayer.is_server() or team.is_empty() or taking == null:
		return
	phase_time += delta
	stage.tick(delta, team)
	match phase:
		Phase.SEAT:
			_seat(team)
		Phase.RIDE:
			thorns.watch()
			_follow(team, delta, RIDE_SPEED)
			if _holding:
				_patience.wait_for(team, team.filter(func(player: Player) -> bool: return _behind(player) > GO_AT), delta)
			elif friend.is_moving:
				_patience.waited = 0.0
			elif _patience.is_ready_on(team, _route, friend.distance, friend.global_position, NEAR_TEAM, delta):
				# Those behind are here; whoever rode on ahead is not waited for.
				_stop()
		Phase.STOP:
			_stopped(team)
		Phase.REPAIR:
			_repair(team, delta)
		Phase.LEAVES:
			if not friend.is_moving:
				_at_the_tree()
		Phase.WAIT:
			_wait(team)
		Phase.SCREAM:
			_scream_step()
		Phase.SEARCH:
			_search(team, delta)
		Phase.AFTER:
			_after(team, delta)
		Phase.REVEAL:
			reveal.tick(delta)
		Phase.WALK:
			_walk(team, delta)
		Phase.FIELD:
			_field(team, delta)
		Phase.DONE:
			pass


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0
	_holding = false
	if OBJECTIVES.has(next):
		_objective(OBJECTIVES[next])


func _objective(key: String) -> void:
	if Notebook.current != null:
		Notebook.current.set_objective(key)


# ---- a saved game -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase)}


## Host: the story goes on from the checkpoint (they are taken as he walks off, after the recording and when she has
## shown herself), not from the start of the ride. Anything else in the save starts the ride again.
func set_state(state: Dictionary) -> void:
	if taking == null:
		# The level is still being built: as soon as it stands.
		_saved = state
		return
	var saved: Variant = state.get("phase")
	if not multiplayer.is_server() or not (saved is int or saved is float):
		return
	if int(saved) in [Phase.LEAVES, Phase.AFTER, Phase.REVEAL]:
		thorns.skip()
	if int(saved) == Phase.LEAVES:
		friend.halt()
		friend.place(_marks["marker_friend_leaves_bike"], 0.0)
		friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), ground_route([_marks["marker_bikes_parked"]])[0]))
		_walk_off()
	elif int(saved) in [Phase.AFTER, Phase.REVEAL]:
		friend.halt()
		friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), ground_route([_marks["marker_bikes_parked"]])[0]))
		taking.skip_to_end()
		clues.show_clues()
		clues.put_away()
		clues.free_camera()
		tape_seen = true
		if int(saved) == Phase.AFTER:
			_enter(Phase.AFTER)
		else:
			_retry_at = _marks["marker_group_wait"]
			reveal.show_done()
			_enter(Phase.WALK)


# ---- the ride and the stop ---------------------------------------------------------------------------

## Everyone is put in a saddle, one bike each, and the ride begins with a checkpoint.
func _seat(team: Array[Player]) -> void:
	if phase_time < SEAT_DELAY:
		return
	if DeathDirector.current != null and DeathDirector.current.dead_count() > 0:
		# Whoever fell with the bridge gets up now and rides with the others.
		DeathDirector.current.on_checkpoint(_marks["spawn_loc03"] + Vector3.UP * 0.4)
		team = Graybox.players(get_tree())
	var bikes: Array[Vehicle] = _bikes()
	var index: int = 0
	for player: Player in team:
		if index < bikes.size() and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null:
			bikes[index].seat(player)
		index += 1
	_route = ground_route(road_way())
	friend.mount()
	friend.start(_route, 0.0)
	# He films the ride, the others behind him.
	friend.film(true)
	taking.set_lamp(true)
	footage.start(ArmanFootage.Part.RIDE)
	_enter(Phase.RIDE)
	_checkpoint("cp1_2", _marks["spawn_loc03"])


## His ride: the road bends, so along the artist's points, over the thorns and to where he leaves the bike.
func road_way() -> Array:
	var way: Array = [_marks["spawn_loc03"] + Vector3(5.0, 0.0, 0.0)]
	way.append_array(Array(SteppeKit.markers(_steppe, "path_road_")))
	way.append_array([_marks["trigger_thorns"], _marks["marker_bikes_parked"]])
	return way


## His way from the road down the slope and round the trunk to where he films them from.
func tree_way() -> PackedVector3Array:
	return ground_route([_marks["marker_friend_leaves_bike"]] + Array(SteppeKit.markers(_steppe, "marker_friend_path_"))
		+ [RUN_BY[1], RUN_BY[0], _marks["marker_arman_film"]])


## For a test: the stop, without riding there first.
func player_stops_for_test() -> void:
	_stop()


## For a test: she has shown herself and waits for them to ride.
func enter_walk_for_test() -> void:
	reveal.show_done()
	_enter(Phase.WALK)


func _stop() -> void:
	friend.dismount(Transform3D(Basis(Vector3.UP, friend.rotation.y), friend.global_position))
	narrator.say(SPEAKER, "ROAD_THORNS")
	footage.close(ArmanFootage.Part.RIDE)
	_enter(Phase.STOP)


## Flat tyres: whoever still sits on a bike is put on their feet, and the repair begins.
func _stopped(team: Array[Player]) -> void:
	var riding: Array[Player] = team.filter(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null)
	if not riding.is_empty():
		if phase_time >= DISMOUNT_AFTER:
			for player: Player in riding:
				var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
				ride.dismount_to_walk(player.get_multiplayer_authority())
				# Off it for good: the bike stays where it is and nobody is left holding it.
				(ride.get_node(BikePush.NODE_NAME) as BikePush).release()
		return
	if phase_time < 1.2:
		return
	# A bike for the dead too: they get up when the tyres are mended.
	var dead: int = DeathDirector.current.dead_count() if DeathDirector.current != null else 0
	thorns.begin(team.size() + dead)
	_enter(Phase.REPAIR)


## Every bike of the team rides again: the tape is used up, and he still has to go.
func _repair(team: Array[Player], delta: float) -> void:
	thorns.tick(delta, team)
	if phase_time < ThornStop.FRIEND_MENDED or not thorns.is_mended(team.size()):
		return
	thorns.finish(team)
	_walk_off()
	_checkpoint("cp1_3", _marks["marker_group_wait"])


func _walk_off() -> void:
	narrator.say(SPEAKER, "ROAD_STILL_GO")
	_route = tree_way()
	friend.start(_route, WALK_SPEED)
	friend.film(true)
	taking.set_lamp(true)
	_enter(Phase.LEAVES)


## Behind the trunk he does not do what he said: he films them at the bikes.
func _at_the_tree() -> void:
	friend.place(friend.position, PathWalker.yaw_of(_marks["marker_bikes_parked"] - friend.position))
	friend.stand_with(ArmanNpc.CLIP_AT_TREE)
	footage.start(ArmanFootage.Part.TREE)
	_called_at = -1.0
	_enter(Phase.WAIT)


## He films. He hears something and calls them; it comes when they are there to see it.
func _wait(team: Array[Player]) -> void:
	if phase_time < FILM_SECONDS:
		return
	if _called_at < 0.0:
		_called_at = phase_time
		narrator.say(SPEAKER, "FR_TAKE_CALL")
		taking.call_out()
		_objective("FR_OBJ_COME")
	var seen: bool = team.any(func(player: Player) -> bool:
		return player.global_position.distance_to(friend.global_position) <= TAKE_NEAR and _is_looking(player, friend.global_position))
	var in_reach: bool = _any_within(team, friend.global_position, TAKE_TEAM)
	if seen or in_reach and phase_time - _called_at >= CALLED_SECONDS or phase_time >= WAIT_SECONDS:
		_take()


# ---- the scream and the camera ------------------------------------------------------------------------

func _take() -> void:
	_take_line = 0
	_taken_at = -1.0
	_enter(Phase.SCREAM)
	fog.clear_to(RoadFog.CLEAR_TAKING, 2.5)
	taking.begin()


## He is in the mist: what he had on him is all that is left.
func _on_taken() -> void:
	if not multiplayer.is_server() or phase != Phase.SCREAM:
		return
	_taken_at = phase_time
	footage.close(ArmanFootage.Part.TAKEN)
	narrator.player_line("FR_SEEN", _marks["marker_tree_evidence"])


## What he says while it takes him; when he is gone and it is quiet again, they can go and look.
func _scream_step() -> void:
	# At the blow the camcorder goes with his arm into the grass and films on from there.
	if taking.clock >= TreeTaking.HIT_AT and footage.recording == ArmanFootage.Part.TREE:
		footage.close(ArmanFootage.Part.TREE)
		footage.start(ArmanFootage.Part.TAKEN)
	while _take_line < TAKE_LINES.size() and phase_time >= float(TAKE_LINES[_take_line][0]):
		narrator.say(SPEAKER, str(TAKE_LINES[_take_line][1]))
		_take_line += 1
	if _taken_at >= 0.0 and phase_time - _taken_at >= QUIET_AFTER:
		clues.show_clues()
		fog.clear_to(RoadFog.CLEAR_NONE, 12.0)
		_enter(Phase.SEARCH)


## At the wall of thorns: they shout after him, and he answers from farther away every time.
func _search(team: Array[Player], delta: float) -> void:
	var edge: Vector3 = _marks["marker_field_edge_shout"]
	if _shout_clock < 0.0:
		if not _any_within(team, edge, SHOUT_REACH) and phase_time < SHOUT_LIMIT:
			return
		_shout_clock = 0.0
		narrator.player_line("FR_WHERE", edge)
	_shout_clock += delta
	if _answers < ANSWERS.size() and _shout_clock >= float(ANSWERS[_answers][0]):
		_answer(ANSWERS[_answers])
		_answers += 1
		if _answers == ANSWERS.size():
			_objective("ROAD_OBJ_CAMERA")


func _answer(answer: Array) -> void:
	var lost: Vector3 = _marks["path_arman_drag_04"]
	var away: Vector3 = (_marks["path_arman_drag_05"] - lost).normalized()
	narrator.say(SPEAKER, str(answer[2]))
	taking.answer_from(lost + away * float(answer[1]) + Vector3.UP * 1.5, str(answer[3]))


func _on_camera_taken(player: Player) -> void:
	if phase != Phase.SEARCH or not multiplayer.is_server():
		return
	_enter(Phase.TAPE)
	clues.put_away()
	taking.set_lamp(false)
	narrator.player_line("FR_CAMERA", player.global_position)
	var spot: Vector3 = _marks["marker_tree_evidence"]
	var away: Vector3 = (spot - _marks["marker_bikes_parked"]) * Vector3(1.0, 0.0, 1.0)
	var args: Dictionary = {"spot": spot, "away": away, "counts": footage.counts()}
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, RoadScenes.TAPE, args)
	if scene == null:
		_tape_over()
	else:
		scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _tape_over(), CONNECT_ONE_SHOT)


## Right after the recording: a bellow that is no cow's, and somebody runs towards them through the field.
func _tape_over() -> void:
	tape_seen = true
	clues.free_camera()
	_keep_on_the_team_tape()
	cow.voice.speak(&"cow_moo", _marks["marker_field_steps_source"] + Vector3.UP)
	narrator.player_line("FR_TAKEN", _marks["marker_tree_evidence"])
	_enter(Phase.AFTER)
	_checkpoint("cp1_4", _marks["marker_tree_evidence"])


## They run back to the bikes, and it comes nearer behind them.
func _after(team: Array[Player], delta: float) -> void:
	clues.tell_the_taker()
	_steps_in -= delta
	if _steps_in <= 0.0:
		_steps_in = STEPS_EVERY
		var source: Vector3 = _marks["marker_field_steps_source"]
		var at: Vector3 = source.lerp(_marks["marker_tree_evidence"], minf(_steps * STEPS_NEARER, 1.0))
		_steps += 1
		narrator.cue("ai:corn_stalker", at, 12.0, 1.25, 140.0)
		if _steps % 2 == 0:
			narrator.cue("ai:cow_moo", at + Vector3.UP, 14.0, 0.9, 200.0)
	var bikes_at: Vector3 = _marks["trigger_cow_reveal"]
	if _back_for > 0.0 or _any_within(team, bikes_at, BACK_REACH):
		_back_for += delta
	if _back_for > 0.0 and (_all_within(team, bikes_at, BACK_TEAM) or _back_for >= BACK_WAIT) or phase_time >= AFTER_LIMIT:
		_retry_at = _marks["marker_group_wait"]
		_enter(Phase.REVEAL)
		_off_the_bikes()
		reveal.begin()
		narrator.player_line("FR_COW", _marks["marker_bikes_parked"])


## She has grown before their eyes: the bikes, now.
func _on_revealed() -> void:
	if phase != Phase.REVEAL:
		return
	_checkpoint("cp1_5", _marks["marker_group_wait"])
	narrator.player_line("FR_RUN", _marks["marker_bikes_parked"])
	_enter(Phase.WALK)


## His last recording joins the team's tape (evidence for the police): four frames of the taking.
func _keep_on_the_team_tape() -> void:
	if TapeLog.current == null:
		return
	var taken: int = footage.counts()[ArmanFootage.Part.TAKEN]
	var stills: Array[Image] = []
	for slot: int in TapeStills.SLOTS:
		var picture: Image = footage.image(ArmanFootage.Part.TAKEN, int(float(taken) * TEAM_TAPE_AT[slot]))
		if picture != null:
			stills.append(picture)
	TapeLog.current.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 35, stills)


# ---- the road forward --------------------------------------------------------------------------------

## Host: a rider cannot turn right round, and she stands behind them: everybody on their feet to see her.
func _off_the_bikes() -> void:
	for player: Player in living(Graybox.players(get_tree())):
		var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
		if ride != null:
			ride.dismount_to_walk(player.get_multiplayer_authority())


## At the mark, or past it anywhere in this part of the corn: nobody has to find the exact spot.
func _is_in_the_corn(team: Array[Player]) -> bool:
	var mark: Vector3 = _marks["trigger_field_enter"]
	return _any_within(team, mark, TRIGGER_REACH) or team.any(func(player: Player) -> bool:
		return player.global_position.z > mark.z and absf(player.global_position.x - mark.x) < CORN_HALF_WIDTH)


## She waits for them under her lamp; then she runs them down the road, to the herd and into the corn.
func _walk(team: Array[Player], delta: float) -> void:
	_calm = maxf(_calm - delta, 0.0)
	if _restarting or _calm > 0.0:
		return
	if not chase.is_on():
		reveal.keep_her()
		_chase_begins(team)
	if _is_in_the_corn(team):
		_enter(Phase.FIELD)
		narrator.player_line("FR_FIELD", _marks["trigger_field_enter"])
		if ChapterDirector.current != null:
			ChapterDirector.current.expect_next_level(1)
		return
	if chase.is_on():
		chase.tick(delta, team)
	if not _warned and _any_within(team, _marks["trigger_herd_warn"], TRIGGER_REACH * 3.0):
		_warned = true
		narrator.player_line("FR_AHEAD", _marks["trigger_herd_warn"])


func _field(team: Array[Player], delta: float) -> void:
	if chase.is_on():
		chase.tick(delta, team)
	if _restarting:
		return
	var mark: Vector3 = _marks[FARM_MARK]
	# On foot through the corn one may pass the marker at a distance: past it counts as well.
	if _farm_clock > 0.0 or _any_within(team, mark, FARM_REACH) or team.any(func(player: Player) -> bool: return player.global_position.z > mark.z):
		_farm_clock += delta
	if _farm_clock > 0.0 and not _field_said:
		_field_said = true
		narrator.player_line("FR_FARM", mark)
		narrator.cue("ai:corn_stalker", mark - _level.get(&"exit_travel") as Vector3 * (FARM_REACH + FARM_COW_BEHIND), 6.0, 1.0, 60.0)
	if _farm_clock >= FARM_AFTER and (_all_within(team, _leader(team).global_position, FARM_TEAM) or _farm_clock >= FARM_WAIT):
		_enter(Phase.DONE)
		_let_her_go()
		if ChapterDirector.current != null:
			ChapterDirector.current.complete_chapter(1, true)


## The one who is farthest through the corn.
func _leader(team: Array[Player]) -> Player:
	return team.reduce(func(best: Player, player: Player) -> Player: return player if player.global_position.z > best.global_position.z else best)


# ---- the cow ------------------------------------------------------------------------------------------

## Host: she is gone at once (as above). In the game she goes by `_let_her_go`.
func _hide_cow() -> void:
	_forget_the_hunt()
	stage.cut()


## Host: she goes, unseen or on her own legs.
func _let_her_go() -> void:
	_forget_the_hunt()
	if chase != null:
		chase.end()
	stage.leave()


# ---- the herd breaks ---------------------------------------------------------------------------------------

## Host: the last of them is on a bike, they have had their head start, or somebody walks up to her: she comes.
func _chase_begins(team: Array[Player]) -> void:
	if chase.phase != SteppeChase.Phase.READY:
		return
	var near: bool = cow.visible and _any_within(team, cow.global_position, CLOSE)
	if near or phase_time >= HEAD_START or SteppeChase.all_riding(team, get_tree()):
		reveal.let_go()
		chase.begin(team)


## She has one of them. While somebody else is alive that one dies and she goes on after the others; the dead one
## watches until the next checkpoint (the farm) raises them. With the last of them everybody starts again at the bikes.
func _on_chase_caught(player: Player) -> void:
	var deaths: DeathDirector = DeathDirector.current
	var others: Array[Player] = living(Graybox.players(get_tree()))
	others.erase(player)
	if deaths == null or others.is_empty():
		_caught(player)
		return
	_save_the_camera(player, others)
	cow.hold()
	if cow.has_meta(KillDirector.HANDLER):
		cow.remove_meta(KillDirector.HANDLER)
	if KillDirector.current != null:
		cow.set_combat(true, false)
	if KillDirector.current != null and cow.combat:
		cow.catch_player(player)
	else:
		deaths.kill(player.get_multiplayer_authority())
	await get_tree().create_timer(CHASE_AFTER_KILL).timeout
	if is_inside_tree() and not _restarting and phase != Phase.DONE:
		# The others ride on: so does she.
		chase.resume()


## Host: nobody goes back for what the dead one drops on the road: Arman's camera passes to one who rides on.
func _save_the_camera(victim: Player, others: Array[Player]) -> void:
	var camera: WorldItem = clues.item
	if not is_instance_valid(camera) or camera.holder_id != victim.get_multiplayer_authority():
		return
	camera.release(victim.global_position + Vector3.UP * 0.5, Vector3.ZERO)
	for other: Player in others:
		if camera.state == WorldItem.State.IN_WORLD:
			other.inventory.pick_up(camera)


func _forget_the_hunt() -> void:
	cow.hold()


## The thicket of the limb is not solid, but it hides her all the same.
func _hidden_by_the_thicket(eye: Vector3, point: Vector3) -> bool:
	return taking != null and Geometry3D.get_closest_point_to_segment(taking.mouth, eye, point).distance_to(taking.mouth) < THICKET_HIDES * 0.5


@rpc("authority", "call_local", "reliable")
func _apply_cow(shown: bool, at: Vector3, yaw: float) -> void:
	cow.visible = shown
	if shown:
		FigureLight.mark(cow)
	# Her own pose updates would show her again on the other peers.
	cow.is_kept_hidden = not shown
	cow.collision_layer = 1 << 3 if shown else 0
	if not multiplayer.is_server():
		cow.snap_to(at, yaw)


## Whether the view of a player is on the point (where the eyes look, up and down too).
func _is_looking(player: Player, point: Vector3) -> bool:
	var view: Transform3D = player.view_transform()
	var to_point: Vector3 = point + Vector3.UP * 1.2 - view.origin
	var forward: Vector3 = -view.basis.z
	return to_point.length() < LOOK_RANGE and forward.angle_to(to_point) <= LOOK_HALF_ANGLE


## She has him. The kill scene plays when the session has a director; else the card alone.
func _caught(player: Player) -> void:
	_restarting = true
	_camera_back_to = clues.item.holder_id if is_instance_valid(clues.item) else 0
	_give_up_on_the_kill()
	cow.hold()
	var director: KillDirector = KillDirector.current
	if director != null:
		cow.set_meta(KillDirector.HANDLER, _start_over)
		cow.set_combat(true, false)
		if cow.combat:
			cow.catch_player(player)
	if director == null or not director.is_running_for(player.get_multiplayer_authority()):
		cow.voice.speak(&"cow_roar")
		_start_over(0, "")


## The kill scene reports its end (`_start_over`); should it ever not, the story does not wait for it.
func _give_up_on_the_kill() -> void:
	_kills += 1
	var mine: int = _kills
	await get_tree().create_timer(KILL_LIMIT).timeout
	if is_inside_tree() and _restarting and mine == _kills:
		_start_over(0, "")


## Host: the card goes up and everybody stands again where the road was last quiet.
func _start_over(victim_peer: int, _kill_id: String) -> void:
	var deaths: DeathDirector = DeathDirector.current
	if deaths != null and deaths.is_going_back():
		# The last heart gave out meanwhile: the whole team is on its way to the checkpoint already.
		_restarting = false
		return
	if deaths != null and victim_peer != 0:
		deaths.fall(victim_peer)
	if _level.has_method(&"card"):
		_level.card.rpc("MSG_CAUGHT", false)
	await get_tree().create_timer(RETRY_AFTER).timeout
	if not is_inside_tree() or (deaths != null and deaths.is_going_back()):
		_restarting = false
		return
	_hide_cow()
	chase.reset()
	if deaths != null:
		deaths.revive_all(_retry_at + Vector3.UP * 0.3)
	_level.call(&"back_to", _retry_at)
	_give_the_camera_back()
	_warned = false
	_farm_clock = 0.0
	_restarting = false
	_calm = CALM_AFTER_RETRY
	# Back at the bikes, the card still black: she stands under her lamp and comes again when they ride.
	_park_the_bikes()
	reveal.show_done()
	_enter(Phase.WALK)


func _give_the_camera_back() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == _camera_back_to and clues.item.state == WorldItem.State.IN_WORLD:
			player.inventory.pick_up(clues.item)


## Host: the bikes stand in a file at the parking place again, ahead of where the team stands (a retry of the chase).
func _park_the_bikes() -> void:
	var spot: Vector3 = _marks["marker_bikes_parked"]
	var bikes: Array[Vehicle] = _bikes()
	for index: int in bikes.size():
		bikes[index].return_to(spot + Vector3(BIKES_AHEAD + index * BIKE_SPACING, 0.4, 0.0))


# ---- helpers ------------------------------------------------------------------------------------------

func _checkpoint(checkpoint_id: String, spawn: Vector3) -> void:
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, checkpoint_id, spawn + Vector3.UP * 0.4, LEVEL_INDEX)


func _bikes() -> Array[Vehicle]:
	var out: Array[Vehicle] = []
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if _level.is_ancestor_of(node) and node is Vehicle:
			out.append(node as Vehicle)
	return out


func _all_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return team.all(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


func _any_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return at.is_finite() and team.any(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


## Arman rides beside the team's pace: he waits for whoever falls behind and is never left behind himself.
func _follow(team: Array[Player], _delta: float, full: float) -> void:
	var behind: float = 0.0
	for player: Player in _patience.awake(team):
		behind = maxf(behind, _behind(player))
	_holding = behind > (GO_AT if _holding else HOLD_AT)
	friend.speed = 0.0 if _holding else PathWalker.follow_speed(behind, full, WAIT_SPEED, LAG_FROM, LAG_SPAN)


## How far this player is behind him along the way.
func _behind(player: Player) -> float:
	return friend.distance - PathWalker.project(_route, player.global_position)


## A way laid onto the ground, a point every metre and a half (world positions in, world positions out).
func ground_route(points: Array) -> PackedVector3Array:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var out: PackedVector3Array = []
	for index: int in points.size():
		var here: Vector3 = points[index] as Vector3
		var last: bool = index == points.size() - 1
		var next: Vector3 = here if last else points[index + 1] as Vector3
		var steps: int = 1 if last else maxi(ceili(here.distance_to(next) / 1.5), 1)
		for step: int in steps:
			var at: Vector3 = here.lerp(next, float(step) / steps)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				at + Vector3.UP * 3.0, at + Vector3.DOWN * 4.0, 1)
			if friend != null and friend.has_node(^"Solid"):
				query.exclude = [(friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			out.append(hit["position"] as Vector3 if not hit.is_empty() else at)
	return out
