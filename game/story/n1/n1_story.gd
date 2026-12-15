class_name N1Story
extends Node
## The host's beat machine for chapter 1 "The Station" (docs/story/NEW_STORY_SPEC.md 1.2, docs/chapters/n1_mechanics.md):
## one phase at a time, each ending on a condition or a clock. Every peer builds the same world in the level's
## `_ready()`; only the host decides and tells the others through the narrator and a few rpcs. `tick(delta)` is
## what _physics_process calls, so a test can drive the whole chapter by hand.

signal phase_changed(new_phase: Phase)
## The chapter is over (just before ChapterDirector.complete_chapter()).
signal chapter_completed

enum Phase {
	OPENING, RIDE, STATION, TOILET, SCARED, CHECK, TREE, SCREAM, FIND, TAPE, COW, CHASE_ROAD, CHASE_CORN, EDGE, DONE,
}

const OBJECTIVES: Dictionary[int, String] = {
	Phase.RIDE: "N1_OBJ_RIDE", Phase.STATION: "N1_OBJ_STATION", Phase.SCARED: "N1_OBJ_TOILET", Phase.TREE: "N1_OBJ_WAIT",
	Phase.SCREAM: "N1_OBJ_FIND", Phase.TAPE: "N1_OBJ_TAPE", Phase.COW: "N1_OBJ_FLEE", Phase.CHASE_CORN: "N1_OBJ_CORN",
	Phase.EDGE: "N1_OBJ_FARM",
}
const CAMCORDER_PATH: String = "res://game/items/data/camcorder.tres"
const IDLE_LINES: int = 6
## How long his hands talk while a line is spoken.
const RIDE_TALK_SECONDS: float = 4.0
## Where the camcorder lies, a step from the abduction point (in the grass, blinking).
const CAMCORDER_SPOT: Vector3 = Vector3(102.2, 0.12, -987.0)
const JACKET_SPOT: Vector3 = Vector3(100.4, 0.08, -989.2)
const SCREAM_STEPS: Array = [
	[0.0, &"scream"], [0.5, &"snarl"], [1.5, &"thud"], [2.2, &"drag"], [3.0, &"drag"], [3.8, &"drag"], [5.0, &"over"],
]
const COW_STEPS: Array = [[3.0, &"tear"], [3.6, &"bell"], [4.0, &"appear"], [5.0, &"line_30"], [8.0, &"line_31"], [12.0, &"line_32"]]

var phase: Phase = Phase.OPENING
var phase_time: float = 0.0
var narrator: StoryNarrator
var chase: N1Chase
## Arman has walked to the second spot behind the tree (the abduction rule's move-on).
var moved_on: bool = false
## How many times the team talked to Arman (picks the idle line).
var talks: int = 0

var _level: Node3D
var _arman: ScriptedMover
var _arman_body: ArmanNpc
var _arman_bike: Node3D
var _talk: StoryProp
var _outhouse: N1Outhouse
var _shop: N1Shop
var _jacket: StoryProp
var _trail: Node3D
var _camcorder: WorldItem
var _cow: N1Zorka
var _bikes: Array[Vehicle] = []
var _forecourt_checkpoint: Checkpoint
var _farm_zone: Area3D
var _delayed: Array[Dictionary] = []
var _sequence: StoryTimeline
var _cow_timeline: StoryTimeline
var _ride_line: int = 0
var _started: bool = false
var _opening_played: bool = false
var _tree_total: float = 0.0
var _tree_spot: float = 0.0
var _tree_arrived: bool = false
## Seconds since he set off for the tree: the first ones are the walk-away clip (1.02 m/s).
var _walk_away_clock: float = 0.0
var _hover_clock: float = 0.0
var _occupied_clock: float = -100.0
var _scared_nudged: bool = false
var _find_hinted: bool = false
var _beep_clock: float = 0.0
var _tape_started: bool = false
var _tape_wait: float = 0.0
var _end_clock: float = -1.0
var _keep_clock: float = 0.0
var _wreck_clock: Dictionary[int, float] = {}
var _tape_clip: String = ""
var _tape_forced: bool = false


## Wires the story to the nodes the level built (all with fixed names).
func setup(level: Node3D, story_narrator: StoryNarrator) -> void:
	_level = level
	narrator = story_narrator
	_arman = level.get_node(^"Arman") as ScriptedMover
	_arman_body = _arman.get_node(^"Body") as ArmanNpc
	_arman_bike = _arman.get_node(^"BikeModel") as Node3D
	_talk = _arman.get_node(^"Talk") as StoryProp
	_outhouse = level.get_node(^"Outhouse") as N1Outhouse
	_shop = level.get_node(^"Shop") as N1Shop
	_jacket = level.get_node(^"PropJacket") as StoryProp
	_trail = level.get_node(^"BloodTrail") as Node3D
	_camcorder = level.get_node(^"Camcorder") as WorldItem
	_cow = level.get_node(^"Cow") as N1Zorka
	_forecourt_checkpoint = level.get_node(^"Checkpoint1") as Checkpoint
	_farm_zone = level.get_node(^"FarmZone") as Area3D
	for index: int in 5:
		_bikes.append(level.get_node(NodePath("Bike%d" % index)) as Vehicle)
	chase = N1Chase.new()
	chase.name = "Chase"
	add_child(chase)
	chase.setup(_cow)
	chase.hint.connect(_on_chase_hint)
	chase.chase_started.connect(_on_chase_started)
	chase.corn_entered.connect(_on_corn_entered)
	chase.edge_reached.connect(_on_edge_reached)
	_arman.arrived.connect(_on_arman_arrived)
	_outhouse.knocked.connect(_on_knocked)
	_outhouse.opened_by.connect(_on_outhouse_opened)
	_jacket.inspected.connect(_on_jacket)
	_talk.inspected.connect(_on_talk)
	add_to_group(&"stateful")
	ItemKeeper.remember_homes(get_tree(), level)


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


## Arman can be talked to only while he stands still and can be seen (a moving solid box would push a player).
func _process(_delta: float) -> void:
	if _talk != null:
		_talk.collision_layer = 1 if _arman_body.visible and not _arman.is_moving else 0


## The camcorder of the story: WP-B's item when its file exists, else a plain key item (STUB: no tool handler).
static func camcorder_data() -> ItemData:
	if ResourceLoader.exists(CAMCORDER_PATH):
		return load(CAMCORDER_PATH) as ItemData
	# STUB: WP-B's camcorder.tres has not landed in this copy; the item still carries Tool.CAMCORDER.
	var stub: ItemData = ItemData.new()
	stub.name_key = "N1_ITEM_CAMCORDER"
	stub.tool = ItemData.Tool.CAMCORDER
	stub.is_key = true
	stub.is_throwable = false
	stub.size = Vector3(0.25, 0.12, 0.1)
	stub.model_height = 0.12
	var box: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = stub.size
	box.mesh = mesh
	box.material_override = Graybox.material(Color(0.08, 0.08, 0.1))
	var model: PackedScene = PackedScene.new()
	model.pack(box)
	box.free()
	stub.model = model
	return stub


## The phase a saved phase restarts at (SPEC 1.4): long scenes restart at their beginning.
static func restore_phase(saved: int) -> Phase:
	var clamped: int = clampi(saved, 0, int(Phase.DONE))
	if clamped <= int(Phase.RIDE):
		return Phase.RIDE
	if clamped <= int(Phase.TREE):
		return Phase.STATION
	if clamped <= int(Phase.FIND):
		return Phase.FIND
	if clamped == int(Phase.TAPE):
		return Phase.TAPE
	return Phase.COW


# ---- the host clock -----------------------------------------------------------------------

## Host: advances the story by `delta` seconds. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	if not multiplayer.is_server() or Graybox.players(get_tree()).is_empty():
		return
	# The story waits while a scripted scene plays: nobody can act, nobody sees the HUD.
	if CutscenePlayer.is_any_running():
		return
	if not _started:
		if not _opening_played:
			_opening_played = true
			if CutscenePlayer.play_story_scene(_level, N1Scenes.OPENING) != null:
				return
		_started = true
		_enter(Phase.RIDE)
	phase_time += delta
	_tick_delayed(delta)
	_tick_phase(delta)
	if phase >= Phase.COW:
		chase.tick(delta)
	_keep_clock += delta
	if _keep_clock >= N1Rules.KEEP_EVERY:
		_keep_clock = 0.0
		_keep_things()


func _tick_phase(delta: float) -> void:
	match phase:
		Phase.RIDE:
			_tick_ride()
		Phase.STATION:
			_tick_station()
		Phase.TOILET:
			if phase_time >= N1Rules.TOILET_SECONDS:
				_enter(Phase.SCARED)
		Phase.SCARED:
			_tick_scared()
		Phase.CHECK:
			if phase_time >= N1Rules.CHECK_LINE_DELAY:
				narrator.player_line("N1_GRP_013", _outhouse.global_position)
				_enter(Phase.TREE)
		Phase.TREE:
			_tick_tree(delta)
		Phase.SCREAM:
			_tick_scream(delta)
		Phase.FIND:
			_tick_find(delta)
		Phase.TAPE:
			_tick_tape(delta)
		Phase.COW, Phase.CHASE_ROAD, Phase.CHASE_CORN:
			_tick_cow(delta)
		Phase.EDGE:
			_tick_cow(delta)
			_tick_end(delta)


func _enter(next: Phase, silent: bool = false) -> void:
	phase = next
	phase_time = 0.0
	if OBJECTIVES.has(int(next)) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[int(next)])
	_started = true
	if not silent:
		_run_entry(next)
	phase_changed.emit(next)


## What happens the moment a phase begins (skipped by a silent entry when a save is put back).
func _run_entry(next: Phase) -> void:
	match next:
		Phase.RIDE:
			_start_ride()
		Phase.STATION:
			_start_station()
		Phase.TOILET:
			_start_toilet()
		Phase.SCARED:
			_start_scared()
		Phase.TREE:
			_start_tree()
		Phase.SCREAM:
			_sequence = _timeline(SCREAM_STEPS)
		Phase.FIND:
			_find_hinted = false
			_beep_clock = 0.0
		Phase.TAPE:
			_tape_started = false
			_tape_wait = 0.0
			narrator.player_line("N1_GRP_022", _camcorder.global_position)
			narrator.message("N1_HINT_PLAY_TAPE")
		Phase.COW:
			_start_cow()
		Phase.DONE:
			_finish()


func _timeline(steps: Array) -> StoryTimeline:
	var made: StoryTimeline = StoryTimeline.new()
	for step: Array in steps:
		made.add(float(step[0]), step[1] as StringName)
	return made


func _later(seconds: float, action: Callable) -> void:
	_delayed.append({"left": seconds, "do": action})


func _tick_delayed(delta: float) -> void:
	var due: Array[Callable] = []
	for entry: Dictionary in _delayed:
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			due.append(entry["do"] as Callable)
	_delayed = _delayed.filter(func(entry: Dictionary) -> bool: return float(entry["left"]) > 0.0)
	for action: Callable in due:
		action.call()


# ---- 1. the ride ----------------------------------------------------------------------------

func _start_ride() -> void:
	_ride_line = 0
	_arman_body.position = Vector3(0.0, 0.1, 0.0)
	_arman.start(N1Rules.arman_route(), Ch1Rules.ARMAN_SPEED)
	_apply_undismount.rpc()
	_later(1.0, func() -> void: narrator.message("N1_HINT_RIDE_E"))
	_later(7.0, func() -> void: narrator.message("N1_HINT_RIDE_W"))


func _tick_ride() -> void:
	_arman.speed = Ch1Rules.arman_speed(_lag_of_rearmost())
	while _ride_line < N1Rules.RIDE_LINES.size() and _ride_line_due(N1Rules.RIDE_LINES[_ride_line]):
		var id: String = N1Rules.RIDE_LINES[_ride_line]["id"]
		_ride_line += 1
		if N1Rules.ride_line_applies(id, _characters()):
			narrator.say("N1_SPK_ARMAN", id)
			_apply_talk.rpc(RIDE_TALK_SECONDS)
	if phase_time >= N1Rules.RIDE_LIMIT:
		# Watchdog: nobody can keep Arman from the station for ever.
		_arman.distance = N1Rules.ride_length()


func _ride_line_due(line: Dictionary) -> bool:
	return _arman.distance >= float(line["at"]) and phase_time >= float(line.get("after", 0.0))


## How far the player furthest behind is behind Arman along the route (negative: all are ahead).
func _lag_of_rearmost() -> float:
	var lag: float = -INF
	for player: Player in Graybox.players(get_tree()):
		lag = maxf(lag, _arman.distance - PathWalker.project(N1Rules.arman_route(), player.global_position))
	return 0.0 if lag == -INF else lag


func _on_arman_arrived() -> void:
	if phase == Phase.RIDE:
		_enter(Phase.STATION)


# ---- 2. the station -------------------------------------------------------------------------

func _start_station() -> void:
	_apply_dismount.rpc()
	_arman.facing_override = NAN
	_arman.start(PackedVector3Array([N1Rules.RIDE_END, N1Rules.OUTHOUSE_FRONT]), N1Rules.ARMAN_WALK_SPEED)
	_apply_anim.rpc(&"walk")
	_forecourt_checkpoint.monitoring = true
	_park_bikes()
	narrator.say("N1_SPK_ARMAN", "N1_ARM_010")
	_apply_talk.rpc(RIDE_TALK_SECONDS)


func _tick_station() -> void:
	if not _arman.is_moving:
		_enter(Phase.TOILET)


## Arman goes in: the door swings, he is gone, the door shuts, and the shed answers for him for 20 s.
func _start_toilet() -> void:
	_apply_anim.rpc(&"idle")
	_outhouse.set_occupied(true)
	_outhouse.script_door(true)
	_later(0.8, func() -> void:
		_apply_arman_visible.rpc(false)
		_outhouse.script_door(false))


func _on_knocked(_player: Player) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _occupied_clock >= N1Rules.OCCUPIED_COOLDOWN:
		_occupied_clock = now
		narrator.say("N1_SPK_ARMAN", "N1_ARM_011")


func _start_scared() -> void:
	_scared_nudged = false
	_outhouse.set_occupied(false)
	_outhouse.script_door(true)
	_arman.place(N1Rules.OUTHOUSE_FRONT, 0.0)
	_apply_arman_visible.rpc(true)
	_apply_anim.rpc(&"run")
	narrator.say("N1_SPK_ARMAN", "N1_ARM_012")
	_arman.start(PackedVector3Array([N1Rules.OUTHOUSE_FRONT, N1Rules.SCARED_SPOT]), N1Rules.ARMAN_RUN_SPEED)
	_later(2.0, func() -> void: _outhouse.script_door(false))


func _tick_scared() -> void:
	if not _arman.is_moving:
		_apply_anim.rpc(&"idle")
	if not _scared_nudged and phase_time >= N1Rules.SCARED_NUDGE:
		_scared_nudged = true
		narrator.say("N1_SPK_ARMAN", "N1_ARM_012b")
	if phase_time >= N1Rules.CHECK_FALLBACK:
		# Nobody went: Arman checks it himself, and the crow still bursts for the nearest player.
		_outhouse.script_door(true)
		_outhouse.fire_crow(_nearest_player(_outhouse.global_position))
		_enter(Phase.CHECK)


## A player opened the door by hand: the crow, then the check is done.
func _on_outhouse_opened(player: Player, first: bool) -> void:
	if phase != Phase.SCARED or not first:
		return
	_outhouse.fire_crow(player)
	_enter(Phase.CHECK)


# ---- 3. the tree and the scream --------------------------------------------------------------

func _start_tree() -> void:
	_tree_total = 0.0
	_tree_spot = 0.0
	_tree_arrived = false
	moved_on = false
	_hover_clock = 0.0
	_walk_away_clock = 0.0
	_apply_walk_away.rpc()
	_apply_talk.rpc(3.0)
	_later(1.5, func() -> void: narrator.say("N1_SPK_ARMAN", "N1_ARM_014"))
	_arman.start(PackedVector3Array([_arman.global_position, N1Rules.ABDUCTION]), ArmanNpc.WALK_AWAY_SPEED)


func _tick_tree(delta: float) -> void:
	if _arman.is_moving and not moved_on:
		_walk_away_clock += delta
		_arman.speed = ArmanNpc.WALK_AWAY_SPEED if _walk_away_clock < ArmanNpc.WALK_AWAY_SECONDS else N1Rules.ARMAN_WALK_SPEED
	if not _arman.is_moving and not _tree_arrived:
		_tree_arrived = true
		_apply_anim.rpc(ArmanNpc.CLIP_AT_TREE)
	if not _tree_arrived:
		return
	_tree_total += delta
	_tree_spot += delta
	_hover_clock = maxf(_hover_clock - delta, 0.0)
	var spot: Vector3 = N1Rules.abduction_spot(moved_on)
	var step: StringName = N1Rules.abduction_step(_tree_spot, _tree_total, _nearest_distance(spot), moved_on)
	match step:
		&"hover":
			if _hover_clock <= 0.0:
				_hover_clock = N1Rules.HOVER_LINE_EVERY
				narrator.say("N1_SPK_ARMAN", "N1_ARM_015")
		&"move_on":
			moved_on = true
			_tree_spot = 0.0
			_tree_arrived = false
			narrator.say("N1_SPK_ARMAN", "N1_ARM_016")
			_apply_anim.rpc(&"walk")
			_arman.start(PackedVector3Array([_arman.global_position, N1Rules.ABDUCTION_2]), N1Rules.ARMAN_WALK_SPEED)
		&"fire":
			_enter(Phase.SCREAM)


func _tick_scream(delta: float) -> void:
	var at: Vector3 = N1Rules.abduction_spot(moved_on)
	for step: StringName in _sequence.advance(delta):
		match step:
			&"scream":
				_arman.halt()
				narrator.cue("hurt", at + Vector3(0.0, 1.4, 0.0), 4.0, 1.5, 120.0, 2.0)
				narrator.player_line("N1_GRP_020", at)
			&"snarl":
				narrator.cue("monster_snarl", at + Vector3(2.0, 1.0, 0.0), 0.0, 0.6, 90.0, 2.5)
			&"thud":
				_apply_arman_visible.rpc(false)
				narrator.cue("slam_wood", at, 2.0, 0.7, 80.0)
			&"drag":
				narrator.cue("hit_wood", at + Vector3(_sequence.clock * 2.5, 0.2, -0.5), -4.0, 0.5, 50.0)
			&"over":
				_apply_reveal.rpc(true)
				_enter(Phase.FIND)


func _on_jacket(_prop: StoryProp) -> void:
	if multiplayer.is_server():
		narrator.player_line("N1_GRP_021", _jacket.global_position)


func _tick_find(delta: float) -> void:
	_beep_clock += delta
	if _beep_clock >= 3.0 and _camcorder.state == WorldItem.State.IN_WORLD:
		_beep_clock = 0.0
		narrator.cue("click", _camcorder.global_position, -4.0, 2.2, 15.0)
	if not _find_hinted and phase_time >= N1Rules.FIND_HINT_AFTER:
		_find_hinted = true
		narrator.player_line("N1_GRP_023", N1Rules.ABDUCTION)
	if _camcorder.state == WorldItem.State.HELD:
		_enter(Phase.TAPE)


# ---- 4. the last recording ---------------------------------------------------------------------

func _tick_tape(delta: float) -> void:
	if _tape_started:
		return
	_tape_wait += delta
	if _tape_wait < N1Rules.TAPE_AUTOPLAY and not _tape_forced:
		return
	_tape_started = true
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, N1Scenes.LAST_RECORDING)
	if scene == null:
		_tape_over()
		return
	scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _tape_over(), CONNECT_ONE_SHOT)


## Starts the recording at once (the holder asked for it; also what a restored TAPE phase does).
func play_recording_now() -> void:
	_tape_forced = true


## The recording is over: its clip joins the tape, the bikes stand at the rack, and the cow phase opens the save.
func _tape_over() -> void:
	if TapeLog.current != null and _tape_clip == "":
		var stills: Array[Image] = []
		_tape_clip = TapeLog.current.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 35, stills)
	elif TapeLog.current == null:
		push_warning("N1Story: no TapeLog, the last recording is not kept")
	_park_bikes()
	_enter(Phase.COW)
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, "cp1_2", N1Rules.CHECKPOINT_SPAWN, Chapters.level_index(1))


# ---- 5. the cow and the chase ---------------------------------------------------------------------

func _start_cow() -> void:
	chase.reset()
	_cow_timeline = _timeline(COW_STEPS)
	_apply_arman_visible.rpc(false)


func _tick_cow(delta: float) -> void:
	if _cow_timeline != null:
		for step: StringName in _cow_timeline.advance(delta):
			_do_cow_step(step)


func _do_cow_step(step: StringName) -> void:
	match step:
		&"tear":
			narrator.cue("monster_snarl", N1Rules.COW_START + Vector3(0.0, 1.0, 0.0), -6.0, 0.4, 250.0, 2.5)
		&"bell":
			narrator.cue(StoryNarrator.BELL, N1Rules.COW_START, 0.0, 0.9, 250.0)
		&"appear":
			chase.start()
		&"line_30":
			narrator.player_line("N1_GRP_030", N1Rules.COW_START)
		&"line_31":
			narrator.player_line("N1_GRP_031", N1Rules.COW_START)
		&"line_32":
			if chase.stage == N1Chase.Stage.APPROACH:
				narrator.player_line("N1_GRP_032", N1Rules.RIDE_END)


func _on_chase_started() -> void:
	if phase == Phase.COW:
		_enter(Phase.CHASE_ROAD)


func _on_corn_entered() -> void:
	if phase <= Phase.CHASE_ROAD and phase >= Phase.COW:
		_enter(Phase.CHASE_CORN)


func _on_edge_reached() -> void:
	if phase >= Phase.COW and phase < Phase.EDGE:
		_enter(Phase.EDGE)


func _on_chase_hint(key: String) -> void:
	narrator.message(key)


# ---- 6. the farm ------------------------------------------------------------------------------------

func _tick_end(delta: float) -> void:
	var inside: int = 0
	var living: Array[Player] = Graybox.players(get_tree())
	for player: Player in living:
		if Graybox.inside(_farm_zone, player.global_position):
			inside += 1
	if inside == 0:
		_end_clock = -1.0
		return
	_end_clock = 0.0 if _end_clock < 0.0 else _end_clock + delta
	if inside >= living.size() or _end_clock >= N1Rules.END_COUNTDOWN:
		_enter(Phase.DONE)


func _finish() -> void:
	chapter_completed.emit()
	var origin: Vector3 = N1Rules.FARM_ZONE_CENTRE
	for player: Player in Graybox.players(get_tree()):
		origin = player.global_position
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, N1Scenes.TO_N2, {"origin": origin})
	if scene == null:
		_complete_chapter()
		return
	scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _complete_chapter(), CONNECT_ONE_SHOT)


func _complete_chapter() -> void:
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(1)


# ---- talking to Arman ---------------------------------------------------------------------------

func _on_talk(_prop: StoryProp) -> void:
	if not multiplayer.is_server():
		return
	talks += 1
	narrator.say("N1_SPK_ARMAN", "N1_ARM_IDLE_%d" % ((talks - 1) % IDLE_LINES + 1))
	_apply_talk.rpc(RIDE_TALK_SECONDS)


# ---- keeping things playable ------------------------------------------------------------------------

## Items that fell out of the world go home; a wrecked bike is repaired after a few seconds; a player in the creek
## is put back at the barrier.
func _keep_things() -> void:
	ItemKeeper.return_strays(get_tree(), _level)
	for index: int in _bikes.size():
		var bike: Vehicle = _bikes[index]
		if not bike.is_wrecked:
			_wreck_clock.erase(index)
			continue
		_wreck_clock[index] = float(_wreck_clock.get(index, 0.0)) + N1Rules.KEEP_EVERY
		if float(_wreck_clock[index]) >= N1Rules.BIKE_REPAIR_SECONDS:
			_wreck_clock.erase(index)
			_apply_repair.rpc(index)
	for player: Player in Graybox.players(get_tree()):
		if player.global_position.y < -1.5:
			player.respawn.rpc_id(player.get_multiplayer_authority(), N1World.CREEK_SAFE_SPOT)


## Every bike that nobody sits on stands in the rack at the forecourt (also Arman's, the fifth).
func _park_bikes() -> void:
	var index: int = 0
	for bike: Vehicle in _bikes:
		if index >= 4 or not bike.occupants.is_empty():
			continue
		if bike.name == &"Bike4":
			continue
		_apply_park.rpc(_bikes.find(bike), N1Rules.rack_spot(index))
		index += 1


func _characters() -> Array[int]:
	var found: Array[int] = []
	for player: Player in Graybox.players(get_tree()):
		found.append(player.character)
	return found


func _nearest_player(point: Vector3) -> Player:
	var best: Player = null
	var best_gap: float = INF
	for player: Player in Graybox.players(get_tree()):
		var gap: float = player.global_position.distance_to(point)
		if gap < best_gap:
			best_gap = gap
			best = player
	return best


## Distance of the closest living player to a point (INF with nobody alive).
func _nearest_distance(point: Vector3) -> float:
	var player: Player = _nearest_player(point)
	return player.global_position.distance_to(point) if player != null else INF


# ---- save ---------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase), "moved_on": moved_on, "talks": talks}


## A restored save (SPEC 1.4): the world's own nodes come back by themselves; the story sets Arman and the props.
func set_state(state: Dictionary) -> void:
	var raw: Variant = state.get("phase", 0)
	var saved: Phase = restore_phase(int(raw) if raw is int or raw is float else 0)
	var talked: Variant = state.get("talks", 0)
	talks = int(talked) if talked is int or talked is float else 0
	moved_on = false
	_delayed.clear()
	_tape_clip = ""
	_tape_forced = false
	_tape_started = false
	_end_clock = -1.0
	chase.reset()
	if not multiplayer.is_server():
		return
	_restore_scene(saved)
	_enter(saved, saved != Phase.RIDE and saved != Phase.COW and saved != Phase.TAPE)
	if saved == Phase.TAPE:
		_tape_forced = true


func _restore_scene(saved: Phase) -> void:
	if saved == Phase.RIDE:
		_apply_undismount.rpc()
		_apply_reveal.rpc(false)
		return
	_apply_dismount.rpc()
	if saved == Phase.STATION:
		_apply_reveal.rpc(false)
		_outhouse.set_state({"open": false, "occupied": false, "crow": false})
		_arman.place(N1Rules.OUTHOUSE_FRONT, 0.0)
		_apply_arman_visible.rpc(true)
		_apply_anim.rpc(&"idle")
		return
	_apply_arman_visible.rpc(false)
	_apply_reveal.rpc(true)
	_outhouse.set_state({"open": false, "occupied": false, "crow": true})


# ---- every peer ---------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_dismount() -> void:
	_arman_bike.visible = false
	_arman_body.position = Vector3.ZERO


@rpc("authority", "call_local", "reliable")
func _apply_undismount() -> void:
	_arman_bike.visible = true
	_arman_body.position = Vector3(0.0, 0.1, 0.0)
	_apply_arman_visible(true)


@rpc("authority", "call_local", "reliable")
func _apply_anim(animation: StringName) -> void:
	_arman_body.play(animation)


@rpc("authority", "call_local", "reliable")
func _apply_walk_away() -> void:
	_arman_body.walk_away()


## His hands talk for a few seconds (on the bike or standing).
@rpc("authority", "call_local", "reliable")
func _apply_talk(seconds: float) -> void:
	_arman_body.talk_for(seconds)


@rpc("authority", "call_local", "reliable")
func _apply_arman_visible(on: bool) -> void:
	_arman_body.visible = on


## The jacket, the blood trail and the camcorder appear after the scream (before it they are shut away).
@rpc("authority", "call_local", "reliable")
func _apply_reveal(on: bool) -> void:
	_jacket.visible = on
	_jacket.collision_layer = 1 if on else 0
	_trail.visible = on
	_camcorder.set_dormant(not on)


@rpc("authority", "call_local", "reliable")
func _apply_repair(index: int) -> void:
	var bike: Vehicle = _bikes[index]
	bike.is_wrecked = false
	bike.health = bike.max_health
	bike.speed = 0.0


@rpc("authority", "call_local", "reliable")
func _apply_park(index: int, at: Vector3) -> void:
	var bike: Vehicle = _bikes[index]
	bike.global_position = at
	bike.global_rotation = Vector3.ZERO
	bike.speed = 0.0
