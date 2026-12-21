class_name N4Story
extends Node
## The host's beat machine of chapter 4 "The Forest" (docs/story/NEW_STORY_SPEC.md 4.2, docs/chapters/n4_mechanics.md).
## One phase at a time; every peer builds the same world, only the host decides and tells the others through the narrator
## and a few rpcs. `tick()` is what `_physics_process` calls (tests call it directly with a step).
## It codes against the contracts of WP-B (`TapeScreen.upload_done`) and WP-D (`LineSync`, `TowerPower`, `WalkieNet`,
## `LightFearZone`, `Zorka.patrol_ring`); see "Needs" in the mechanics note.

signal phase_changed(new_phase: Phase)
## The chapter is over; `ending` is SIGNAL or STATIC (just before `ChapterDirector.finish_game`).
signal ended(ending: StringName)

enum Phase {
	TRAIL, ARRIVE, CCTV, WORKER, RADIO_TRY, POWER_CUT, WAIT, PANELS, POWER_ON, MILITARY, UPLOAD, VERDICT, FILM_MORE, WIPE, DONE,
}

const OBJECTIVES: Dictionary[int, String] = {
	Phase.TRAIL: "N4_OBJ_TRAIL", Phase.ARRIVE: "N4_OBJ_TOWER", Phase.WORKER: "N4_OBJ_RADIO", Phase.POWER_CUT: "N4_OBJ_WAIT",
	Phase.PANELS: "N4_OBJ_PANELS", Phase.POWER_ON: "N4_OBJ_RETURN", Phase.FILM_MORE: "N4_OBJ_FILM",
}
const SPEAKER_STEPANYCH: String = "N4_SPK_STEPANYCH"
const SPEAKER_KORDON: String = "N4_SPK_KORDON"
const SPEAKER_HINT: String = "N4_SPK_HINT"
const STEPANYCH_COLOUR: Color = Color(0.85, 0.8, 0.55)
const KORDON_COLOUR: Color = Color(0.6, 0.8, 0.9)
const HINT_COLOUR: Color = Color(0.8, 0.8, 0.85)
const BELL: String = "res://assets/audio/sfx/cow_bell.wav"
## How long after the verdict the closing scene starts.
const ENDING_DELAY: float = 5.0
const WIPE_DELAY: float = 2.5
## Without a scene player the ending follows after this long.
const SCENE_TIMEOUT: float = 40.0
const CALL_STEPS: Array = [[0.0, &"kordon_1"], [4.5, &"player"], [9.5, &"kordon_2"], [14.0, &"open"]]
const CCTV_STEPS: Array = [
	[N4Rules.CCTV_WHIRR, &"whirr"], [N4Rules.CCTV_SILHOUETTE, &"silhouette"], [N4Rules.CCTV_DOOR, &"door"],
	[N4Rules.CCTV_GREETING, &"greeting"], [N4Rules.WORKER_SCARED, &"scared"],
]
const WORKER_STEPS: Array = [[0.0, &"tea"], [5.0, &"radio_offer"]]

var phase: Phase = Phase.TRAIL
var phase_time: float = 0.0
## Seconds since the lights went out (the WAIT clock).
var cut_clock: float = 0.0
## Seconds without a panel throw since the panels opened (the hint ladder).
var sync_clock: float = 0.0
var film_clock: float = 0.0
var narrator: StoryNarrator
## Every scripted transmission sent so far as `[channel, line_id]` (a record for tests; the sound is `WalkieNet`'s).
var transmitted: Array[Array] = []
## Every edge patrol requested so far (a record for tests; the walking is `Zorka.patrol_ring`).
var rings: Array[float] = []
var body_found: bool = false
var diagram_read: bool = false
var transmission_heard: bool = false
var worker_gone: bool = false
var sync_rung: int = 0
var zorka_active: bool = false
var military_convinced: bool = false

var _level: Node3D
var _station: N4Station
var _zorka: Zorka
var _worker: N4Worker
var _body: N4Worker
var _line_sync: LineSync
var _cp_cabin: GatedCheckpoint
var _cp_clearing: GatedCheckpoint
var _timeline: StoryTimeline
var _coffee_done: Array[int] = []
var _far_bell_done: bool = false
var _started: bool = false
var _nudged_radio: bool = false
var _ending: StringName = &""
var _ending_clock: float = -1.0


## Wires the story to the nodes of the level (all built by the level script with fixed names).
func setup(level: Node3D, story_narrator: StoryNarrator) -> void:
	_level = level
	narrator = story_narrator
	_station = level.get_node(^"Station") as N4Station
	_zorka = level.get_node(^"Zorka") as Zorka
	_worker = level.get_node(^"Stepanych") as N4Worker
	_body = level.get_node(^"StepanychBody") as N4Worker
	_line_sync = level.get_node(^"LineSync") as LineSync
	_cp_cabin = level.get_node(^"Checkpoint1") as GatedCheckpoint
	_cp_clearing = level.get_node(^"Checkpoint2") as GatedCheckpoint
	_station.radio_used.connect(_on_radio_used)
	_station.coffee_used.connect(_on_coffee_used)
	_station.monitor_used.connect(_on_monitor_used)
	_line_sync.success.connect(_on_sync_success)
	_line_sync.tripped.connect(_on_sync_tripped)
	_station.pc.upload_done.connect(_on_upload_done)
	(level.get_node(^"BodyProp") as StoryProp).inspected.connect(_on_body_inspected)
	if DeathDirector.current != null:
		DeathDirector.current.team_wiped.connect(_on_team_wiped)
	add_to_group(&"stateful")


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


# ---- the host clock --------------------------------------------------------------------------------

## Host: advances the story by `delta` seconds. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	if not multiplayer.is_server() or phase == Phase.DONE:
		return
	if Graybox.players(get_tree()).is_empty() and phase != Phase.WIPE:
		return
	if CutscenePlayer.is_any_running():
		return
	if not _started:
		_started = true
		_enter(Phase.TRAIL)
	phase_time += delta
	_tick_ending(delta)
	match phase:
		Phase.TRAIL:
			_tick_trail()
		Phase.ARRIVE:
			_tick_arrive()
		Phase.CCTV:
			_tick_cctv(delta)
		Phase.WORKER:
			_tick_worker(delta)
		Phase.RADIO_TRY:
			if phase_time >= N4Rules.POWER_CUT_DELAY:
				_enter(Phase.POWER_CUT)
		Phase.POWER_CUT:
			cut_clock += delta
			if phase_time >= 3.0:
				_enter(Phase.WAIT)
		Phase.WAIT:
			cut_clock += delta
			_tick_wait()
		Phase.PANELS:
			_tick_panels(delta)
		Phase.POWER_ON, Phase.MILITARY, Phase.UPLOAD, Phase.VERDICT, Phase.FILM_MORE:
			_tick_final(delta)


func _tick_trail() -> void:
	if not _far_bell_done and phase_time >= 30.0:
		_far_bell_done = true
		narrator.cue(BELL, N4Rules.TOWER + Vector3(120.0, 1.0, -120.0), -4.0, 0.9, 400.0)
	if _someone_within(N4Rules.TOWER, N4Rules.NEAR_TOWER):
		_enter(Phase.ARRIVE)


func _tick_arrive() -> void:
	for player: Player in Graybox.players(get_tree()):
		if N4Rules.in_cabin(player.global_position):
			_enter(Phase.CCTV)
			return


## Runs the CCTV timeline; its last step (the players' reaction) begins the WORKER phase.
func _tick_cctv(delta: float) -> void:
	for step: StringName in _timeline.advance(delta):
		_run_cctv_step(step)


func _tick_worker(delta: float) -> void:
	for step: StringName in _timeline.advance(delta):
		match step:
			&"tea":
				narrator.player_line("N4_GRP_002", _worker.global_position)
				narrator.say(SPEAKER_STEPANYCH, "N4_STE_003", STEPANYCH_COLOUR)
			&"radio_offer":
				narrator.say(SPEAKER_STEPANYCH, "N4_STE_004", STEPANYCH_COLOUR)
	# He tries the radio himself when nobody does.
	if phase_time >= N4Rules.RADIO_NUDGE_SECONDS and not _nudged_radio:
		_nudged_radio = true
		_enter(Phase.RADIO_TRY)


func _tick_wait() -> void:
	var far: bool = false
	for player: Player in Graybox.players(get_tree()):
		if Vector2(player.global_position.x - N4Rules.TOWER.x, player.global_position.z - N4Rules.TOWER.z).length() > N4Rules.WAIT_FAR_DISTANCE:
			far = true
	if cut_clock >= N4Rules.WAIT_SECONDS or far:
		_enter(Phase.PANELS)


func _tick_panels(delta: float) -> void:
	sync_clock += delta
	for rung: int in N4Rules.SYNC_HINT_SECONDS.size():
		if sync_rung <= rung and sync_clock >= N4Rules.SYNC_HINT_SECONDS[rung]:
			sync_rung = rung + 1
			_say_sync_hint(rung)
	_check_body()
	_check_diagram()


func _tick_final(delta: float) -> void:
	if (phase == Phase.MILITARY or phase == Phase.FILM_MORE) and _station.pc.is_busy():
		_enter(Phase.UPLOAD)
	if phase == Phase.MILITARY or phase == Phase.UPLOAD or phase == Phase.FILM_MORE:
		_tick_call_steps(delta)
	if phase == Phase.FILM_MORE:
		film_clock += delta
		if film_clock >= N4Rules.ZOOM_HINT_SECONDS and film_clock - delta < N4Rules.ZOOM_HINT_SECONDS:
			narrator.say(SPEAKER_HINT, "N4_HINT_ZOOM", HINT_COLOUR)


func _tick_call_steps(delta: float) -> void:
	if _timeline == null:
		return
	for step: StringName in _timeline.advance(delta):
		match step:
			&"kordon_1":
				narrator.say(SPEAKER_KORDON, "N4_KOR_001", KORDON_COLOUR)
			&"player":
				narrator.player_line("N4_GRP_030", N4Rules.TOWER)
			&"kordon_2":
				narrator.say(SPEAKER_KORDON, "N4_KOR_002", KORDON_COLOUR)
			&"open":
				_station.set_upload_open(true)
				if Notebook.current != null:
					Notebook.current.set_objective("N4_OBJ_UPLOAD")


func _tick_ending(delta: float) -> void:
	if _ending_clock < 0.0:
		return
	_ending_clock -= delta
	if _ending_clock <= 0.0:
		_ending_clock = -1.0
		_play_ending_scene()


# ---- phases -------------------------------------------------------------------------------------------

func _enter(next: Phase, silent: bool = false) -> void:
	phase = next
	phase_time = 0.0
	_set_objective(next)
	if not silent:
		_run_entry(next)
	phase_changed.emit(next)


func _set_objective(for_phase: Phase) -> void:
	if OBJECTIVES.has(for_phase) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[for_phase])


## What happens the moment a phase begins (skipped when a save is put back).
func _run_entry(next: Phase) -> void:
	match next:
		Phase.TRAIL:
			_go_dormant()
		Phase.CCTV:
			_cp_cabin.arm(true)
			_timeline = _make_timeline(CCTV_STEPS)
		Phase.WORKER:
			_timeline = _make_timeline(WORKER_STEPS)
		Phase.RADIO_TRY:
			_station_radio_static()
			narrator.say(SPEAKER_STEPANYCH, "N4_STE_005", STEPANYCH_COLOUR)
		Phase.POWER_CUT:
			_cut_power()
		Phase.PANELS:
			_start_panels()
		Phase.POWER_ON:
			_after_power_on()
		Phase.MILITARY:
			_timeline = _make_timeline(CALL_STEPS)
			_start_call()
		Phase.VERDICT:
			pass
		Phase.WIPE:
			_ending_clock = WIPE_DELAY
			_ending = Chapters.ENDING_STATIC


func _make_timeline(steps: Array) -> StoryTimeline:
	var line: StoryTimeline = StoryTimeline.new()
	for step: Array in steps:
		line.add(float(step[0]), step[1] as StringName)
	return line


func _run_cctv_step(step: StringName) -> void:
	match step:
		&"whirr":
			narrator.cue("synth:dial", N4Rules.TOWER + Vector3(-5.3, 2.0, -1.3), -6.0, 0.6, 14.0, 1.5)
			_apply_cctv_pan.rpc()
		&"silhouette":
			_apply_silhouette.rpc(true)
		&"door":
			_apply_silhouette.rpc(false)
			_worker_enters()
		&"greeting":
			narrator.say(SPEAKER_STEPANYCH, "N4_STE_001", STEPANYCH_COLOUR)
		&"scared":
			narrator.player_line("N4_GRP_001", N4Rules.TOWER)
			_enter(Phase.WORKER)


## The door opens inward; Stepanych comes in and stops beside the radio table.
func _worker_enters() -> void:
	var outside: Vector3 = Vector3(0.0, 0.0, -256.6)
	_worker.place(outside, PI)
	_worker.show_to_all(true)
	_station.door.monster_open(Vector3(0.0, 0.0, -250.0), false)
	_worker.walk(PackedVector3Array([outside, Vector3(0.0, 0.0, -258.0), Vector3(0.5, 0.0, -262.0)]), N4Rules.WORKER_WALK_SPEED)


func _station_radio_static() -> void:
	narrator.cue("synth:static", Vector3(-1.5, 1.2, -265.5), -8.0, 1.0, 20.0, 3.0)


## The line trips: every light, the PC, the CCTV and the radio die, and Stepanych goes out to the panel.
func _cut_power() -> void:
	_station.power.cut()
	cut_clock = 0.0
	narrator.say(SPEAKER_STEPANYCH, "N4_STE_010", STEPANYCH_COLOUR)
	var spoke: Vector3 = N4Rules.PANELS[0]
	_worker.walk(PackedVector3Array([_worker.position, Vector3(0.0, 0.0, -258.0), Vector3(0.0, 0.0, -254.0), spoke]), N4Rules.WORKER_WALK_SPEED)


## The transmission from the dock handset; he is gone; the cow comes in from the forest's edge.
func _start_panels() -> void:
	if not transmission_heard:
		transmission_heard = true
		_worker.halt()
		_worker.show_to_all(false)
		worker_gone = true
		_place_body()
		_broadcast(2, "N4_STE_RADIO")
		narrator.say(SPEAKER_STEPANYCH, "N4_STE_RADIO", STEPANYCH_COLOUR)
		narrator.cue(BELL, N4Rules.PANELS[0] + Vector3(-12.0, 1.0, 6.0), 0.0, 0.8, 200.0)
	_wake_zorka()
	sync_clock = 0.0
	sync_rung = 0
	if Notebook.current != null:
		Notebook.current.set_objective("N4_OBJ_PANELS")


func _place_body() -> void:
	var at: Vector3 = N4Rules.PANELS[0] + N4Rules.BODY_OFFSET
	_body.place(at, 1.2)
	_body.show_to_all(true)
	_apply_body.rpc()


func _after_power_on() -> void:
	if Notebook.current != null:
		Notebook.current.set_objective("N4_OBJ_RETURN")
	narrator.say(SPEAKER_HINT, "N4_BARK_POWER", HINT_COLOUR)
	_cp_clearing.arm(true)


func _start_call() -> void:
	narrator.cue("synth:static", Vector3(-1.5, 1.2, -265.5), -10.0, 0.9, 20.0, 5.0)
	rings.append(N4Rules.EDGE_RING)
	if _zorka != null:
		_zorka.patrol_ring(N4Rules.TOWER, N4Rules.EDGE_RING)


# ---- the beats the players trigger ------------------------------------------------------------------

func _on_radio_used(player: Player) -> void:
	if not multiplayer.is_server() or player.is_dead:
		return
	if not _station.is_powered():
		player.show_message("N4_MSG_DEAD")
		return
	match phase:
		Phase.WORKER:
			_enter(Phase.RADIO_TRY)
		Phase.POWER_ON:
			_enter(Phase.MILITARY)
		Phase.MILITARY, Phase.UPLOAD, Phase.FILM_MORE:
			player.show_message("N4_MSG_LINE_OPEN")
		_:
			_station_radio_static()
			player.show_message("N4_MSG_STATIC")


func _on_monitor_used(player: Player) -> void:
	if multiplayer.is_server():
		player.show_message("N4_MSG_CCTV" if _station.is_powered() else "N4_MSG_DEAD")


func _on_coffee_used(player: Player) -> void:
	if not multiplayer.is_server() or player.is_dead or _coffee_done.has(player.character):
		return
	_coffee_done.append(player.character)
	_apply_coffee.rpc(player.get_multiplayer_authority())


func _on_body_inspected(prop: StoryProp) -> void:
	if multiplayer.is_server():
		_found_body(prop.global_position)


func _check_body() -> void:
	if body_found or not _body.visible:
		return
	for player: Player in Graybox.players(get_tree()):
		if player.global_position.distance_to(_body.global_position) <= N4Rules.BODY_FIND_RANGE:
			_found_body(player.global_position)
			return


func _found_body(at: Vector3) -> void:
	if body_found:
		return
	body_found = true
	narrator.player_line("N4_GRP_020", at)


## The wall diagram counts as read once its note is in the notebook: the objective turns to the sync.
func _check_diagram() -> void:
	if diagram_read or Notebook.current == null or not Notebook.current.has_note("N4_DOC_LINE"):
		return
	diagram_read = true
	Notebook.current.set_objective("N4_OBJ_SYNC")


func _say_sync_hint(rung: int) -> void:
	match rung:
		0:
			narrator.say(SPEAKER_HINT, "N4_HINT_SYNC_1", HINT_COLOUR)
		1:
			if Notebook.current != null:
				Notebook.current.add_hint("NOTE_HINT_TITLE", "N4_HINT_SYNC_2")
		2:
			if Notebook.current != null:
				Notebook.current.add_hint("NOTE_HINT_TITLE", "N4_HINT_SYNC_3")
			_broadcast(2, "N4_HINT_COUNTDOWN")


func _on_sync_success() -> void:
	if not multiplayer.is_server() or phase != Phase.PANELS and phase != Phase.WAIT:
		return
	_station.power.restore()
	_enter(Phase.POWER_ON)


func _on_sync_tripped() -> void:
	# The throw failed: the hint clock starts again (it is progress, the team tried) and the cow comes to look.
	sync_clock = 0.0
	sync_rung = 0
	if _zorka != null and zorka_active and multiplayer.is_server():
		_zorka.investigate(N4Rules.PANELS[1])


func _on_upload_done(_uids: Array[String], convinced: bool) -> void:
	if not multiplayer.is_server() or phase == Phase.DONE or phase == Phase.WIPE:
		return
	_enter(Phase.VERDICT)
	if convinced:
		narrator.say(SPEAKER_KORDON, "N4_KOR_010", KORDON_COLOUR)
		military_convinced = true
		ChapterDirector.current.set_flag(&"military_convinced", true)
		_ending = Chapters.ENDING_SIGNAL
		_ending_clock = ENDING_DELAY
	else:
		narrator.say(SPEAKER_KORDON, "N4_KOR_020", KORDON_COLOUR)
		film_clock = 0.0
		_enter(Phase.FILM_MORE)


func _on_team_wiped() -> void:
	if multiplayer.is_server() and phase != Phase.DONE and _ending != Chapters.ENDING_SIGNAL:
		_enter(Phase.WIPE)


# ---- the monster -------------------------------------------------------------------------------------

## Every peer, at level build: before WAIT she is not in the world (hidden, parked, her physics off).
static func park(cow: Zorka) -> void:
	cow.visible = false
	cow.collision_layer = 0
	cow.position = Vector3(0.0, -60.0, -700.0)
	# A client places her by the host's poses every frame: this is where she is now, not where the last pose was.
	cow._target_pose = cow.global_transform if cow.is_inside_tree() else cow.transform
	cow.set_physics_process(false)


func _go_dormant() -> void:
	zorka_active = false
	park(_zorka)
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = true


## She comes in from the backstage corner farthest from the players, a normal hunter from then on.
func _wake_zorka(at: Vector3 = Vector3.INF) -> void:
	if zorka_active:
		return
	zorka_active = true
	var spot: Vector3 = at if at != Vector3.INF else _farthest_corner()
	_zorka.set_physics_process(true)
	_zorka.set_state({"pos": [spot.x, 0.0, spot.z], "yaw": 0.0, "state": "PATROL"})
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = false


func _farthest_corner() -> Vector3:
	var best: Vector3 = Vector3(N4Rules.BACKSTAGE_CORNERS[0].x, 0.0, N4Rules.BACKSTAGE_CORNERS[0].y)
	var best_gap: float = -1.0
	for corner: Vector2 in N4Rules.BACKSTAGE_CORNERS:
		var spot: Vector3 = Vector3(corner.x, 0.0, corner.y)
		var gap: float = INF
		for player: Player in Graybox.players(get_tree()):
			gap = minf(gap, player.global_position.distance_to(spot))
		if gap > best_gap:
			best_gap = gap
			best = spot
	return best


# ---- the ending ------------------------------------------------------------------------------------

func _play_ending_scene() -> void:
	var scene: StringName = N4Scenes.END_SIGNAL if _ending == Chapters.ENDING_SIGNAL else N4Scenes.END_STATIC
	var player: CutscenePlayer = CutscenePlayer.play_story_scene(_level, scene, {"origin": N4Rules.TOWER})
	if player == null:
		_finish.call_deferred()
		return
	player.finished.connect(func(_id: StringName, _skipped: bool) -> void: _finish(), CONNECT_ONE_SHOT)
	player.cancelled.connect(func(_id: StringName) -> void: _finish(), CONNECT_ONE_SHOT)


## Deferred: changing the world inside a physics callback is not allowed.
func _finish() -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	ended.emit(_ending)
	if ChapterDirector.current != null:
		ChapterDirector.current.finish_game(_ending)


# ---- helpers --------------------------------------------------------------------------------------

func _broadcast(channel: int, line_id: String) -> void:
	transmitted.append([channel, line_id])
	WalkieNet.broadcast(get_tree(), channel, line_id)


func _someone_within(point: Vector3, radius: float) -> bool:
	for player: Player in Graybox.players(get_tree()):
		if Vector2(player.global_position.x - point.x, player.global_position.z - point.z).length() <= radius:
			return true
	return false


# ---- save ---------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	var spot: Vector3 = _zorka.global_position if _zorka != null else Vector3.ZERO
	return {
		"phase": int(phase), "coffee": _coffee_done.duplicate(), "body_found": body_found, "diagram": diagram_read,
		"heard": transmission_heard, "zorka": zorka_active, "zorka_at": [spot.x, spot.z],
	}


## A restored save (docs/story/NEW_STORY_SPEC.md 4.4): the early phases restart where the worker is inside, the dark
## phases restart at PANELS (the transmission already heard), POWER_ON restarts at POWER_ON.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: int = int(state.get("phase", 0)) if state.get("phase") is int or state.get("phase") is float else 0
	saved = clampi(saved, 0, int(Phase.DONE))
	_coffee_done.clear()
	var drunk: Variant = state.get("coffee", [])
	if drunk is Array:
		for entry: Variant in drunk as Array:
			if entry is int or entry is float:
				_coffee_done.append(int(entry))
	body_found = str(state.get("body_found", false)) == "true"
	diagram_read = str(state.get("diagram", false)) == "true"
	_started = true
	_nudged_radio = false
	_ending_clock = -1.0
	var target: Phase = _restart_phase(saved)
	_restore_world(target, state)
	_enter(target, true)
	if target == Phase.WORKER:
		_timeline = _make_timeline([])
	if target == Phase.POWER_ON:
		_station.set_upload_open(false)


## Where a saved phase restarts.
static func restart_phase(saved: int) -> Phase:
	if saved <= int(Phase.RADIO_TRY):
		return Phase.TRAIL if saved <= int(Phase.ARRIVE) else Phase.WORKER
	if saved <= int(Phase.PANELS):
		return Phase.PANELS
	return Phase.POWER_ON


func _restart_phase(saved: int) -> Phase:
	return restart_phase(saved)


func _restore_world(target: Phase, state: Dictionary) -> void:
	transmission_heard = target >= Phase.PANELS
	if target == Phase.TRAIL or target == Phase.ARRIVE:
		_go_dormant()
		return
	if target == Phase.WORKER:
		_worker.place(Vector3(0.5, 0.0, -262.0), PI)
		_worker.show_to_all(true)
		_cp_cabin.arm(true)
		_go_dormant()
		return
	_station.power.cut()
	worker_gone = true
	_worker.show_to_all(false)
	_place_body()
	if target == Phase.POWER_ON:
		_station.power.restore()
	var at: Variant = state.get("zorka_at", [])
	var spot: Vector3 = Vector3.INF
	if at is Array and (at as Array).size() == 2 and ((at as Array)[0] is float or (at as Array)[0] is int):
		spot = Vector3(float((at as Array)[0]), 0.0, float((at as Array)[1]))
	zorka_active = false
	_wake_zorka(spot if spot.is_finite() and spot.y > -1.0 and spot.length() < 900.0 else Vector3.INF)
	_cp_cabin.arm(true)
	if target == Phase.POWER_ON:
		_cp_clearing.arm(true)


# ---- every peer ---------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_cctv_pan() -> void:
	_station.pan_camera()


@rpc("authority", "call_local", "reliable")
func _apply_silhouette(on: bool) -> void:
	_station.show_silhouette(on)


@rpc("authority", "call_local", "reliable")
func _apply_body() -> void:
	_body.set_lying(true)
	_body.set_torch(true)


## The coffee warms one player: +30 stamina, once per character (the owner's peer changes its own stamina).
@rpc("authority", "call_local", "reliable")
func _apply_coffee(peer_id: int) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.get_multiplayer_authority() != peer_id or not player.is_multiplayer_authority():
			continue
		var stamina: Stamina = player.get_node_or_null(^"%Stamina") as Stamina
		if stamina != null:
			stamina.add(N4Rules.COFFEE_STAMINA)
		player.show_message("N4_MSG_COFFEE")
