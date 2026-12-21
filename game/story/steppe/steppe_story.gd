class_name SteppeStory
extends Node
## Chapter 1 after the time skip (docs/story/SCRIPT_2026-12-16.md, location 3). The team rides along the embankment road,
## Arman has to go and walks down to the lone tree, calls the others over, and is taken before their eyes (TreeTaking);
## only his camera is left (the bikes stay whole: the team rides on, docs/story task board 2026-12-22),
## a cow stands on the road behind, a herd blocks the way ahead and the only way leads through the corn to the farm.
## Every decision is the host's; the other peers get the sounds, lines and the cow's presence by RPC.

enum Phase { SEAT, RIDE, STOP, LEAVES, WAIT, SCREAM, SEARCH, TAPE, AFTER, WALK, FIELD, DONE }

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
## He calls the others this long after he got to the tree, and again after every CALL_AGAIN while nobody comes.
const CALL_AFTER: float = 5.0
const CALL_AGAIN: float = 14.0
## It comes for him when somebody is near enough to see it and looks, or is very near; the rest of the team get a few
## seconds to come up. With nobody near it comes after WAIT_SECONDS: his voice and his lamp carry to the road.
const ALONE_SECONDS: float = 3.0
const TAKE_NEAR: float = 18.0
const TAKE_CLOSE: float = 10.0
const TAKE_TEAM: float = 45.0
const TEAM_SECONDS: float = 6.0
const WAIT_SECONDS: float = 42.0
## What he says during it: seconds into TreeTaking, and the key.
const TAKE_LINES: Array = [[4.6, "FR_TAKE_NOTICE"], [7.4, "FR_TAKE_RUN"], [9.5, "FR_TAKE_DRAG_1"], [12.2, "FR_TAKE_DRAG_2"]]
## The thicket the limb comes out of, from the tree: to the side and on the slope that faces the road, so he is dragged
## across the view and not behind the top of the hill.
const THICKET: Vector3 = Vector3(17.0, 0.0, -13.0)
## The trunk, from the marker behind it.
const TRUNK: Vector3 = Vector3(-1.0, 0.0, -4.5)
## Behind the trunk and out on the side of the thicket, so the trunk hides the blow from nobody on the road.
const BEHIND_TRUNK: Vector3 = Vector3(1.5, 0.0, 1.0)
## From the moment he is gone until it is quiet enough to go and look for him.
const QUIET_AFTER: float = 4.0
## The frames of the taking that join the team's tape (shares of it): while he is still in the picture.
const TEAM_TAPE_AT: Array[float] = [0.1, 0.2, 0.3, 0.45]
const FOUND_REACH: float = 4.5
const CAMLOCK_REACH: float = 7.0
## She is looked at while the view is within this angle of her; unseen for this long she is gone.
const LOOK_HALF_ANGLE: float = deg_to_rad(38.0)
const LOOK_RANGE: float = 170.0
const SEEN_AT_LEAST: float = 1.6
const GONE_AFTER: float = 0.6
## Nobody ever turned to her: the road goes on without it.
const AFTER_LIMIT: float = 40.0
const COW_SPEED: float = 13.0
const CATCH_REACH: float = 1.7
const TRIGGER_REACH: float = 3.5
## The farm begins in the middle of the corn, before the field ends in a bare hill: near this marker, when the first has
## been here so long and the others are near, or after a longer wait without them.
const FARM_MARK: String = "path_field_guide_05"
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
## She cannot get to them (something is in the way): the charge is over, and for so long she makes off instead of trying
## again from the same place.
const CHARGE_LIMIT: float = 8.0
const CHARGE_REST: float = 5.0
## Where she shows herself at a watch point: this far from the one who sees her, in the direction of the point. Farther
## off she is a few dark pixels.
const WATCH_DISTANCES: Array[float] = [20.0, 23.0, 18.0, 27.0, 33.0]
const THICKET_HIDES: float = 6.0
## She is never put where somebody looks, so the way to her is the first of these turns that is out of every view.
const WATCH_TURNS: Array[float] = [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.1, -1.1, 1.4, -1.4, 1.8, -1.8, 2.2, -2.2, 2.7, -2.7]
## A herd cow this near to the burst, and no nearer to the team, may turn out to be her.
const HERD_REACH: float = 45.0
const HERD_GAP: float = 6.0
## The line of the notebook for each part.
const OBJECTIVES: Dictionary[Phase, String] = {
	Phase.RIDE: "N1_OBJ_RIDE", Phase.LEAVES: "N1_OBJ_WAIT", Phase.SEARCH: "N1_OBJ_FIND", Phase.AFTER: "FR_OBJ_ROAD",
	Phase.WALK: "FR_OBJ_ROAD", Phase.FIELD: "FR_OBJ_FIELD",
}
const HERD_YAWS: Array[float] = [0.4, 2.1, -1.3, 3.0, -0.2, 1.1]

var phase: Phase = Phase.SEAT
var phase_time: float = 0.0
var friend: RoadFriend
var narrator: StoryNarrator
var clues: RoadClues
var taking: TreeTaking
## What his camcorder films on the way and at the tree: the tape they watch.
var footage: ArmanFootage
var cow: N1Zorka
## How she comes and goes: never in anybody's view.
var stage: CowStage
var herd: Array[HerdCow] = []
## The herd when she comes through it, and her flicker at the watch points (`HerdScatter`).
var scatter: HerdScatter
## Back on the bikes after the tape: she runs them down the road, out of the herd and through the corn (`SteppeChase`).
var chase: SteppeChase
## The camera of the tree is watched.
var tape_seen: bool = false

var _level: Node3D
var _steppe: Node3D
var _route: PackedVector3Array
var _line: int = 0
var _holding: bool = false
## One of the herd is about to turn on them.
var _bursting: bool = false
var _calls: int = 0
var _first_near: float = -1.0
var _take_line: int = 0
var _taken_at: float = -1.0
var _resisted: bool = false
var _warned: bool = false
var _field_said: bool = false
var _watched: Dictionary[String, bool] = {}
var _watch_point: Vector3 = Vector3.INF
var _watch_seen: float = 0.0
var _unseen: float = 0.0
var _charging: bool = false
var _charge_clock: float = 0.0
var _rest: float = 0.0
## From the catch until the team stands at the retry point again.
var _restarting: bool = false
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
			"spawn_loc03", "marker_bikes_parked", "marker_friend_leaves_bike", "marker_group_wait", "marker_tree_scream_source",
			"marker_tree_evidence", "marker_bikes_cow_attack", "marker_cow_silhouette", "marker_herd_transform",
			"marker_field_to_farm", "marker_slide_down_04", "marker_slide_bottom_04", "marker_tree_friend_goes",
			"trigger_cow_resist", "trigger_cow_kill", "trigger_herd_warn", "trigger_herd_kill", "trigger_field_enter",
			"event_tree_camcorder", "marker_cow_watch_01", "marker_cow_watch_02", "marker_cow_watch_03",
			"marker_cow_watch_04", "trigger_camlock_02", "trigger_camlock_03", "trigger_camlock_04", "path_swath_01", FARM_MARK]:
		_marks[point] = SteppeKit.marker(_steppe, point)
	clues = RoadClues.create(_level, _steppe, _marks["event_tree_camcorder"])
	clues.camera_taken.connect(_on_camera_taken)
	# The trail of the model runs away from the road; he is dragged along it now (TreeTakingStage leaves the blood).
	clues.leave_out("event_tree_blood")
	# His own camcorder lies in the grass now, in the torn hand.
	clues.leave_out("event_tree_camcorder")
	footage = ArmanFootage.create(_level)
	ArmanTapeView.attach.call_deferred(_level, footage)
	_let_her_through_the_herd()
	_build_rim()
	stage = CowStage.new(cow, func(shown: bool, at: Vector3, yaw: float) -> void: _apply_cow.rpc(shown, at, yaw))
	stage.cover = _hidden_by_the_thicket
	add_to_group(&"stateful")
	_build_taking()
	_build_herd()
	scatter = HerdScatter.create(self, cow, stage, herd)
	chase = SteppeChase.create(self, cow, stage, scatter, narrator, _steppe)
	chase.turn = SteppeKit.marker(_steppe, "trigger_turn_right_field")
	chase.caught.connect(_on_chase_caught)
	_retry_at = _marks["marker_group_wait"]


func _build_taking() -> void:
	# The ground is asked from the physics, which knows the new level only after its first step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var goes: Vector3 = _marks["marker_tree_friend_goes"]
	var trunk: Vector3 = goes + TRUNK
	var points: PackedVector3Array = ground_route([goes + THICKET])
	var run: PackedVector3Array = ground_route([tree_spot(), trunk + Vector3(1.9, 0.0, -0.8), trunk + Vector3(0.8, 0.0, -4.4),
		trunk + Vector3(-0.2, 0.0, -7.4)])
	taking = TreeTaking.create(_level, friend, points[0], ground_route([tree_spot()])[0], run)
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


## Host: one step of the story. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not multiplayer.is_server() or team.is_empty() or taking == null:
		return
	phase_time += delta
	stage.tick(delta, team)
	match phase:
		Phase.SEAT:
			_seat(team)
		Phase.RIDE:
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
		Phase.LEAVES:
			if not friend.is_moving:
				_at_the_tree()
		Phase.WAIT:
			_wait(team)
		Phase.SCREAM:
			_scream_step()
		Phase.SEARCH:
			if _any_within(team, _marks["marker_tree_evidence"], FOUND_REACH) and _line == 0:
				_line = 1
				narrator.player_line("FR_WHERE", _marks["marker_tree_evidence"])
		Phase.AFTER:
			_after(team, delta)
		Phase.WALK:
			_walk(team, delta)
		Phase.FIELD:
			_field(team, delta)
		Phase.DONE:
			pass


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0
	_line = 0
	_holding = false
	if OBJECTIVES.has(next):
		_objective(OBJECTIVES[next])


func _objective(key: String) -> void:
	if Notebook.current != null:
		Notebook.current.set_objective(key)


# ---- a saved game -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase)}


## Host: the story goes on from the checkpoint (they are taken as he walks off and after the recording), not from the
## start of the ride. Anything else in the save starts the ride again.
func set_state(state: Dictionary) -> void:
	if taking == null:
		# The level is still being built: as soon as it stands.
		_saved = state
		return
	var saved: Variant = state.get("phase")
	if not multiplayer.is_server() or not (saved is int or saved is float):
		return
	if int(saved) == Phase.LEAVES:
		friend.halt()
		friend.place(_marks["marker_friend_leaves_bike"], 0.0)
		friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), ground_route([_marks["marker_bikes_parked"]])[0]))
		_walk_off()
	elif int(saved) == Phase.AFTER:
		friend.halt()
		friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), ground_route([_marks["marker_bikes_parked"]])[0]))
		taking.skip_to_end()
		clues.show_clues()
		clues.put_away()
		clues.free_camera()
		tape_seen = true
		_show_watch(_marks["marker_cow_watch_01"])
		_enter(Phase.AFTER)


# ---- the ride and the stop ---------------------------------------------------------------------------

## Everyone is put in a saddle, one bike each, and the ride begins with a checkpoint.
func _seat(team: Array[Player]) -> void:
	if phase_time < SEAT_DELAY:
		return
	var bikes: Array[Vehicle] = _bikes()
	var index: int = 0
	for player: Player in team:
		if index < bikes.size() and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null:
			bikes[index].seat(player)
		index += 1
	var goal: Vector3 = _marks["marker_bikes_parked"]
	_route = ground_route([_marks["spawn_loc03"] + Vector3(5.0, 0.0, 0.0), goal])
	friend.mount()
	friend.start(_route, 0.0)
	# He films the ride, the others behind him.
	friend.film(true)
	taking.set_lamp(true)
	footage.start(ArmanFootage.Part.RIDE)
	_enter(Phase.RIDE)
	_checkpoint("cp1_2", _marks["spawn_loc03"])


## Where he stands: behind the trunk, as the road sees it.
func tree_spot() -> Vector3:
	return _marks["marker_tree_friend_goes"] + TRUNK + BEHIND_TRUNK


## His way from the road down the slope and round the trunk.
func tree_way() -> PackedVector3Array:
	var trunk: Vector3 = _marks["marker_tree_friend_goes"] + TRUNK
	return ground_route([
		_marks["marker_friend_leaves_bike"], _marks["marker_slide_down_04"], _marks["marker_slide_bottom_04"],
		SteppeKit.marker(_steppe, "marker_friend_path_01"), SteppeKit.marker(_steppe, "marker_friend_path_02"),
		SteppeKit.marker(_steppe, "marker_friend_path_03"), trunk + Vector3(-3.2, 0.0, -1.5), trunk + Vector3(-2.4, 0.0, 2.2),
		tree_spot()])


## For a test: the stop, without riding there first.
func player_stops_for_test() -> void:
	_stop()


## For a test: the road ahead, with the cow standing far behind.
func enter_walk_for_test() -> void:
	_show_silhouette()
	_enter(Phase.WALK)


func _stop() -> void:
	friend.dismount(Transform3D(Basis(Vector3.UP, friend.rotation.y), friend.global_position))
	narrator.say(SPEAKER, "FR_STOP")
	footage.close(ArmanFootage.Part.RIDE)
	_enter(Phase.STOP)


## They put the bikes down on the shoulder; he is impatient and goes down the slope to the far lone tree.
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
	_walk_off()
	_checkpoint("cp1_3", _marks["marker_group_wait"])


func _walk_off() -> void:
	narrator.say(SPEAKER, "FR_TREE")
	_route = tree_way()
	friend.start(_route, WALK_SPEED)
	friend.film(true)
	taking.set_lamp(true)
	_enter(Phase.LEAVES)


func _at_the_tree() -> void:
	var trunk: Vector3 = _marks["marker_tree_friend_goes"] + TRUNK
	friend.place(friend.position, PathWalker.yaw_of(trunk - friend.position))
	friend.stand_with(ArmanNpc.CLIP_AT_TREE)
	# He films round himself while he stands there, and whoever comes to him.
	footage.start(ArmanFootage.Part.TREE)
	_calls = 0
	_first_near = -1.0
	_enter(Phase.WAIT)


## He is behind the tree. He hears something and calls them; it comes when they are there to see it.
func _wait(team: Array[Player]) -> void:
	var nearest: float = _nearest(team, friend.global_position).global_position.distance_to(friend.global_position)
	if nearest > TAKE_NEAR and phase_time >= CALL_AFTER + _calls * CALL_AGAIN:
		_calls += 1
		narrator.say(SPEAKER, "FR_TAKE_CALL")
		taking.call_out()
		_objective("FR_OBJ_COME")
	var seen: bool = nearest <= TAKE_CLOSE or nearest <= TAKE_NEAR and team.any(
		func(player: Player) -> bool: return _is_looking(player, friend.global_position))
	if seen and _first_near < 0.0:
		_first_near = phase_time
	var all_here: bool = _all_within(team, friend.global_position, TAKE_TEAM)
	var here: bool = _first_near >= 0.0 and (all_here or phase_time - _first_near >= TEAM_SECONDS)
	if phase_time >= ALONE_SECONDS and here or phase_time >= WAIT_SECONDS:
		_take()


# ---- the scream and the camera ------------------------------------------------------------------------

func _take() -> void:
	_take_line = 0
	_taken_at = -1.0
	_enter(Phase.SCREAM)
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
		_enter(Phase.SEARCH)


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


## Right after the recording: a bellow that is no cow's, and on the hill one stands and looks.
func _tape_over() -> void:
	tape_seen = true
	clues.free_camera()
	_keep_on_the_team_tape()
	narrator.player_line("FR_TAKEN", _marks["marker_tree_evidence"])
	_show_watch(_marks["marker_cow_watch_01"])
	cow.voice.speak(&"cow_moo", _watch_point + Vector3.UP)
	_enter(Phase.AFTER)
	_checkpoint("cp1_4", _marks["marker_tree_evidence"])


func _after(team: Array[Player], delta: float) -> void:
	if _chase_begins(team):
		return
	if _watch_over(team, delta) or phase_time >= AFTER_LIMIT:
		narrator.player_line("FR_LOOKED", _marks["marker_tree_evidence"])
		_retry_at = _marks["marker_bikes_parked"]
		_show_silhouette()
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

## The cow stands far behind, in the dark: nobody goes towards her, and whoever does not stop is torn apart.
func _show_silhouette() -> void:
	_watch_point = Vector3.INF
	stage.appear(_marks["marker_cow_silhouette"], _marks["marker_bikes_parked"])


func _walk(team: Array[Player], delta: float) -> void:
	_calm = maxf(_calm - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	if _restarting or _calm > 0.0:
		return
	_chase_begins(team)
	if _any_within(team, _marks["trigger_field_enter"], TRIGGER_REACH):
		if not chase.is_on():
			_let_her_go()
		_enter(Phase.FIELD)
		if not chase.is_on():
			_retry_at = _marks["path_swath_01"]
		narrator.player_line("FR_FIELD", _marks["trigger_field_enter"])
		if ChapterDirector.current != null:
			ChapterDirector.current.expect_next_level(1)
		return
	if chase.is_on():
		chase.tick(delta, team)
		return
	_charge_step(team, delta)
	if _charging or _restarting:
		return
	var resist: Vector3 = _marks["trigger_cow_resist"]
	var kill: Vector3 = _marks["trigger_cow_kill"]
	var hit: Array[Player] = team.filter(func(player: Player) -> bool: return player.global_position.x <= kill.x + 1.0)
	if not hit.is_empty() and cow.visible and _rest <= 0.0:
		_begin_charge(hit[0])
		return
	if not _resisted and _any_below(team, resist.x):
		_resisted = true
		narrator.player_line("FR_RESIST", resist)
	_camlock_watchers(team, delta)
	if not _warned and _any_within(team, _marks["trigger_herd_warn"], TRIGGER_REACH * 3.0):
		_warned = true
		narrator.player_line("FR_HERD", _marks["trigger_herd_warn"])
	if _any_within(team, _marks["trigger_herd_kill"], TRIGGER_REACH) and _rest <= 0.0:
		_herd_kills(team)
	elif _bursting and not stage.is_there():
		# They turned back before she came.
		_bursting = false
		stage.leave()


## The cow of the camera locks: stand at the point and she is on the rise, look away and she is gone, to be there
## again at the next point, driving the team on.
func _camlock_watchers(team: Array[Player], delta: float) -> void:
	for number: String in ["02", "03"]:
		if _watched.get(number, false) or cow.visible and _charging:
			continue
		if _any_within(team, _marks["trigger_camlock_" + number], CAMLOCK_REACH):
			_watched[number] = true
			_show_watch(_marks["marker_cow_watch_" + number])
			cow.voice.speak(&"cow_moo", _watch_point + Vector3.UP)
	if _watch_point.is_finite() and _watch_over(team, delta):
		narrator.player_line("FR_LOOKED", _watch_point)


func _field(team: Array[Player], delta: float) -> void:
	if chase.is_on():
		chase.tick(delta, team)
	if _restarting:
		return
	if not _watched.get("04", false) and _any_within(team, _marks["trigger_camlock_04"], CAMLOCK_REACH):
		_watched["04"] = true
		_show_watch(_marks["marker_cow_watch_04"])
	elif _watch_point.is_finite():
		_watch_over(team, delta)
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

## Host: she stands at `at`, facing `towards`, for every peer, at once: for a black screen, a tool or a test.
func _show_cow(at: Vector3, towards: Vector3) -> void:
	stage.cut_to(at, towards)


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

## Host: the last of them is on a bike again after the tape: she comes (SteppeChase). True when it began now.
func _chase_begins(team: Array[Player]) -> bool:
	if _restarting or _calm > 0.0 or chase.phase != SteppeChase.Phase.READY or not SteppeChase.all_riding(team, get_tree()):
		return false
	if not chase.begin(team):
		return false
	# Whatever she was doing at a watch point, that is over: she runs.
	_watch_point = Vector3.INF
	_watched["02"] = true
	_watched["03"] = true
	_watched["04"] = true
	_charging = false
	_bursting = false
	_warned = true
	# Caught in the chase they start again at the bikes.
	_retry_at = _marks["marker_bikes_parked"]
	if phase == Phase.AFTER:
		_enter(Phase.WALK)
	return true


## She has one of them. A team that can lose one (three or four, nobody dead yet) goes on without them, and the dead
## one watches with the living until the next checkpoint raises them; else everybody starts again before the turn.
func _on_chase_caught(player: Player) -> void:
	var deaths: DeathDirector = DeathDirector.current
	var team: Array[Player] = Graybox.players(get_tree())
	if deaths == null or deaths.permanent or deaths.dead_count() + 1 >= DeathDirector.doom_threshold(team.size()):
		_caught(player)
		return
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


func _forget_the_hunt() -> void:
	_watch_point = Vector3.INF
	_charging = false
	_bursting = false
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


## She stands at a watch point, facing the team.
func _show_watch(at: Vector3) -> void:
	var gaze: Vector3 = _marks["marker_bikes_parked"]
	var stand: Vector3 = at
	var watcher: Player = _nearest(Graybox.players(get_tree()), at)
	if watcher != null:
		gaze = watcher.global_position
		stand = _in_sight_of(watcher, at)
	_watch_point = stand
	_watch_seen = 0.0
	_unseen = 0.0
	stage.appear(stand, gaze)


## A place in the direction of `point` where this player will see her when he turns: near enough, with nothing in between,
## and at this moment in nobody's view.
func _in_sight_of(player: Player, point: Vector3) -> Vector3:
	var eye: Vector3 = player.global_position + Vector3.UP * 1.6
	var way: Vector3 = (point - player.global_position) * Vector3(1.0, 0.0, 1.0)
	if way.length() <= WATCH_DISTANCES[0]:
		return point
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var skip: Array[RID] = [cow.get_rid()]
	for one: Player in Graybox.players(get_tree()):
		skip.append(one.get_rid())
	for distance: float in WATCH_DISTANCES:
		for turn: float in WATCH_TURNS:
			var at: Vector3 = player.global_position + way.normalized().rotated(Vector3.UP, turn) * distance
			var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 25.0, at + Vector3.DOWN * 25.0, 1)
			down.exclude = skip
			var ground: Dictionary = space.intersect_ray(down)
			if ground.is_empty() or (ground["normal"] as Vector3).y < 0.8:
				continue
			var stand: Vector3 = ground["position"]
			# The thicket of the limb is not solid, but it hides her all the same.
			if Geometry3D.get_closest_point_to_segment(taking.mouth, eye, stand).distance_to(taking.mouth) < THICKET_HIDES:
				continue
			if CowSight.is_clear(space, eye, stand + Vector3.UP, skip) and not stage.is_watched(Graybox.players(get_tree()), stand):
				return stand
	return point


## True the moment she is gone: she was seen, and for a moment nobody looked.
func _watch_over(team: Array[Player], delta: float) -> bool:
	if not _watch_point.is_finite():
		return false
	if not stage.phase in [CowStage.Phase.COMING, CowStage.Phase.SHOWN]:
		# Looks at her as she leaves the last place do not count for this one.
		_watch_seen = 0.0
		_unseen = 0.0
		return false
	var in_view: bool = stage.is_watched(team, cow.global_position)
	var looked: bool = in_view and team.any(func(player: Player) -> bool: return _is_looking(player, cow.global_position))
	# Only the time somebody really looks at her counts: she never vanishes unseen. At the edge of a view she is seen too.
	_watch_seen += delta if looked else 0.0
	_unseen = 0.0 if in_view else _unseen + delta
	if _watch_seen >= SEEN_AT_LEAST and _unseen >= GONE_AFTER:
		_let_her_go()
		return true
	if _watch_seen >= HerdScatter.FLICKER_AFTER and in_view:
		# Looked at for too long she does not walk off: she flickers out before their eyes.
		_watch_point = Vector3.INF
		scatter.flicker_away()
		return true
	return false


## Whether the view of a player is on the point (where the eyes look, up and down too).
func _is_looking(player: Player, point: Vector3) -> bool:
	var view: Transform3D = player.view_transform()
	var to_point: Vector3 = point + Vector3.UP * 1.2 - view.origin
	var forward: Vector3 = -view.basis.z
	return to_point.length() < LOOK_RANGE and forward.angle_to(to_point) <= LOOK_HALF_ANGLE


## The herd in the way: whoever steps in among them, one of the cows is no cow any more. The one that is she stands where
## nobody looks; when every one of them is watched she comes running from behind them.
func _herd_kills(team: Array[Player]) -> void:
	var victim: Player = _nearest(team, _marks["trigger_herd_kill"])
	if _bursting:
		if stage.phase in [CowStage.Phase.COMING, CowStage.Phase.SHOWN]:
			_bursting = false
			_begin_charge(victim)
		return
	if cow.visible and stage.is_watched(team, cow.global_position):
		_begin_charge(victim)
		return
	var she: HerdCow = _one_of_the_herd(team)
	if she == null:
		_bursting = true
		stage.appear(_marks["marker_herd_transform"], victim.global_position, CowStage.RUN)
		return
	_hide_herd_cow.rpc(she.get_path())
	stage.cut_to(she.global_position, victim.global_position)
	_begin_charge(victim)


## The herd cow nearest to the burst that nobody sees now; null when there is none.
func _one_of_the_herd(team: Array[Player]) -> HerdCow:
	var spot: Vector3 = _marks["marker_herd_transform"]
	var best: HerdCow = null
	for one: HerdCow in herd:
		var gap: float = one.global_position.distance_to(spot)
		if not one.visible or gap > HERD_REACH or best != null and gap > best.global_position.distance_to(spot):
			continue
		if _any_within(team, one.global_position, HERD_GAP) or stage.is_watched(team, one.global_position):
			continue
		best = one
	return best


@rpc("authority", "call_local", "reliable")
func _hide_herd_cow(path: NodePath) -> void:
	_set_herd_cow(path, false)


func _begin_charge(player: Player) -> void:
	_charging = true
	_charge_clock = 0.0
	stage.let_go()
	cow.collision_layer = 1 << 3
	cow.voice.speak(&"cow_roar")
	cow.drive_to(player.global_position, COW_SPEED)


func _charge_step(team: Array[Player], delta: float) -> void:
	if not _charging:
		return
	_charge_clock += delta
	if _charge_clock >= CHARGE_LIMIT:
		_forget_the_hunt()
		_rest = CHARGE_REST
		_show_silhouette()
		return
	var victim: Player = _nearest(team, cow.global_position)
	if victim == null:
		return
	cow.drive_to(victim.global_position, COW_SPEED)
	var apart: Vector3 = victim.global_position - cow.global_position
	if Vector2(apart.x, apart.z).length() < CATCH_REACH and absf(apart.y) < 2.0:
		_caught(victim)


## She has him. The kill scene plays when the session has a director; else the card alone.
func _caught(player: Player) -> void:
	_charging = false
	_restarting = true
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
	if deaths != null and victim_peer != 0:
		deaths.fall(victim_peer)
	if _level.has_method(&"card"):
		_level.card.rpc("MSG_CAUGHT", false)
	await get_tree().create_timer(RETRY_AFTER).timeout
	if not is_inside_tree():
		return
	_hide_cow()
	var was_chased: bool = chase.phase != SteppeChase.Phase.READY
	chase.reset()
	for one: HerdCow in herd:
		_show_herd_cow.rpc(one.get_path())
	if deaths != null:
		deaths.revive_all(_retry_at + Vector3.UP * 0.3)
	_level.call(&"back_to", _retry_at)
	_resisted = false
	_warned = false
	_restarting = false
	_calm = CALM_AFTER_RETRY
	if was_chased:
		# Back at the bikes: they get on again and she comes again.
		_park_the_bikes()
		_enter(Phase.WALK)
	if phase == Phase.WALK:
		# The card is still black.
		_show_cow(_marks["marker_cow_silhouette"], _marks["marker_bikes_parked"])


## Host: the bikes stand in a file at the parking place again, ahead of where the team stands (a retry of the chase).
func _park_the_bikes() -> void:
	var spot: Vector3 = _marks["marker_bikes_parked"]
	var bikes: Array[Vehicle] = _bikes()
	for index: int in bikes.size():
		bikes[index].return_to(spot + Vector3(BIKES_AHEAD + index * BIKE_SPACING, 0.4, 0.0))


@rpc("authority", "call_local", "reliable")
func _show_herd_cow(path: NodePath) -> void:
	_set_herd_cow(path, true)


## One of the herd is there, or is neither seen nor bumped into.
func _set_herd_cow(path: NodePath, there: bool) -> void:
	var one: HerdCow = get_node_or_null(path) as HerdCow
	if one == null:
		return
	one.visible = there
	for node: Node in one.find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred(&"disabled", not there)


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


func _any_below(team: Array[Player], x: float) -> bool:
	return team.any(func(player: Player) -> bool: return player.global_position.x <= x)


func _nearest(team: Array[Player], at: Vector3) -> Player:
	var best: Player = null
	for player: Player in team:
		if best == null or player.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = player
	return best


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
