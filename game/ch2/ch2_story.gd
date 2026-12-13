class_name Ch2Story
extends Node
## The host's story for chapter 2 (docs/chapters/ch2_mechanics.md). Unlike chapter 1 it is a set of
## independent threads (the tape, the radio, the locker, the scares) that all lead to the visitor and then
## to the ride out. `tick()` is what _physics_process calls; tests call it with big steps.

signal chapter_completed
signal tape_finished
signal event_done

const KEEP_EVERY: float = 1.0
const HOOF_HITS: int = 8
const HOOF_SPAN: float = 4.0

var elapsed: float = 0.0
var tape_playing: bool = false
var tape_heard: bool = false
var hoof_done: bool = false
var phone_decided: bool = false
var phone_ringing: bool = false
var phone_answered: bool = false
var arrival_said: bool = false
var is_event_done: bool = false
var is_finished: bool = false
var event: HideEvent
var narrator: StoryNarrator

var _level: Node3D
var _desk: KeyLock
var _padlock: KeyLock
var _radio: RadioSet
var _locker: DutyLocker
var _logger: StoryProp
var _landline: StoryProp
var _payphone: StoryProp
var _fridge: StoryProp
var _cell_bell: StoryProp
var _duty_log: NoteSheet
var _hall_zone: Area3D
var _leave_zone: Area3D
var _tape: StoryTimeline
var _delayed: Array[Dictionary] = []
var _armed: bool = false
var _quiet: float = 0.0
var _ring_left: float = 0.0
var _leave_clock: float = -1.0
var _blocked_clock: float = 0.0
var _keep_clock: float = 0.0
var _seen_seed: int = -1
var _notes: Dictionary[StringName, NoteSheet] = {}


func setup(level: Node3D, story_narrator: StoryNarrator, hide_event: HideEvent) -> void:
	_level = level
	narrator = story_narrator
	event = hide_event
	_desk = level.get_node(^"DeskLock") as KeyLock
	_padlock = level.get_node(^"Padlock") as KeyLock
	_radio = level.get_node(^"Radio") as RadioSet
	_locker = level.get_node(^"Locker") as DutyLocker
	_logger = level.get_node(^"Logger") as StoryProp
	_landline = level.get_node(^"Landline") as StoryProp
	_payphone = level.get_node(^"Payphone") as StoryProp
	_fridge = level.get_node(^"Fridge") as StoryProp
	_cell_bell = level.get_node(^"CellBell") as StoryProp
	_duty_log = level.get_node(^"DutyLog") as NoteSheet
	_hall_zone = level.get_node(^"HallZone") as Area3D
	_leave_zone = level.get_node(^"LeaveZone") as Area3D
	for note_name: StringName in [&"LockerNote", &"Roster"]:
		_notes[note_name] = level.get_node(NodePath(String(note_name))) as NoteSheet
	_logger.inspected.connect(_on_logger)
	_landline.inspected.connect(_on_landline)
	_payphone.inspected.connect(_on_payphone)
	_fridge.inspected.connect(_on_fridge)
	_cell_bell.inspected.connect(_on_cell_bell)
	_radio.heard_completed.connect(_on_radio_heard)
	_radio.sequence_step.connect(_on_radio_step)
	_radio.setup(narrator)
	_locker.solved_changed.connect(_on_locker)
	_desk.unlocked.connect(_on_desk)
	event.finished.connect(_on_event_finished)
	add_to_group(&"stateful")
	ItemKeeper.remember_homes(get_tree(), level)


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


func _process(_delta: float) -> void:
	_reveal_drawer()
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()


## What the desk drawer holds is seen and usable only when the desk is open.
func _reveal_drawer() -> void:
	for node: Node3D in [_logger, _duty_log]:
		node.visible = _desk.is_solved
		(node as CollisionObject3D).collision_layer = 1 if _desk.is_solved else 0


## The words that come from the seed: the channel in the log, the initial on the locker note, the key's place.
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	_duty_log.extra_codes = {"freq": Ch2Rules.frequency_text(Ch2Rules.radio_frequency(_seen_seed))}
	(_notes[&"LockerNote"] as NoteSheet).extra_codes = {"initial": Ch2Rules.note_initial(_seen_seed)}
	var key: WorldItem = _level.get_node_or_null(^"DeskKey") as WorldItem
	if key != null and key.state == WorldItem.State.IN_WORLD:
		var home: Vector3 = key.get_meta(ItemKeeper.HOME_META, key.global_position) as Vector3
		if key.global_position.distance_to(home) < 0.5:
			key.global_position = Ch2Rules.KEY_SPOTS[Ch2Rules.key_spot(_seen_seed)]
			key.set_meta(ItemKeeper.HOME_META, key.global_position)


# ---- the host clock -----------------------------------------------------------------------

func tick(delta: float) -> void:
	if not multiplayer.is_server() or Graybox.players(get_tree()).is_empty():
		return
	elapsed += delta
	_quiet += delta
	_tick_delayed(delta)
	_tick_arrival()
	_tick_tape(delta)
	_tick_scares(delta)
	_tick_event_trigger()
	event.tick(delta)
	_tick_leave(delta)
	_keep_clock += delta
	if _keep_clock >= KEEP_EVERY:
		_keep_clock = 0.0
		ItemKeeper.return_strays(get_tree(), _level)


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


func _objective(key: String) -> void:
	if Notebook.current != null:
		Notebook.current.set_objective(key)


func _someone_inside() -> bool:
	for player: Player in Graybox.players(get_tree()):
		if Ch2Rules.inside_post(player.global_position):
			return true
	return false


# ---- 2.1 arrival and the landline ---------------------------------------------------------

func _tick_arrival() -> void:
	if arrival_said:
		return
	for player: Player in Graybox.players(get_tree()):
		if Graybox.inside(_hall_zone, player.global_position):
			arrival_said = true
			narrator.player_line("C2_GRP_001", player.global_position)
			_later(3.0, func() -> void: narrator.bark("C2_BARK_EMPTY_PLACE", player.global_position))
			_objective("C2_OBJ_PHONE")
			return


func _on_landline(_prop: StoryProp) -> void:
	narrator.message("C2_MSG_LINE_DEAD")
	if Notebook.current != null and Notebook.current.objective_key == "C2_OBJ_PHONE":
		_objective("C2_OBJ_TAPE")


# ---- 2.2 the tape -------------------------------------------------------------------------

func _on_desk() -> void:
	_quiet = 0.0
	if multiplayer.is_server() and not tape_heard:
		_objective("C2_OBJ_TAPE")


func _on_logger(_prop: StoryProp) -> void:
	if not multiplayer.is_server() or not _desk.is_solved:
		return
	if tape_playing:
		narrator.message("C2_MSG_TAPE_PLAYING")
		return
	tape_playing = true
	_tape = StoryTimeline.new()
	for step: Array in Ch2Rules.TAPE_STEPS:
		_tape.add(float(step[0]), step[1] as StringName)


func _tick_tape(delta: float) -> void:
	if not tape_playing:
		return
	for step: StringName in _tape.advance(delta):
		_do_tape_step(step)


func _do_tape_step(step: StringName) -> void:
	var at: Vector3 = _logger.global_position
	match step:
		&"click":
			narrator.cue("click", at, 0.0, 1.0, 15.0)
		&"stamp_1":
			narrator.say("C2_SPK_LOGGER", "C2_LOG_1", StoryNarrator.NARRATOR_COLOUR)
		&"stamp_2":
			narrator.say("C2_SPK_LOGGER", "C2_LOG_2", StoryNarrator.NARRATOR_COLOUR)
		&"stamp_3":
			narrator.say("C2_SPK_LOGGER", "C2_LOG_3", StoryNarrator.NARRATOR_COLOUR)
		&"bek_1":
			narrator.say("C2_SPK_BEKOV", "C2_BEK_001", StoryNarrator.BEKOV_COLOUR)
		&"bek_2":
			narrator.say("C2_SPK_BEKOV", "C2_BEK_002", StoryNarrator.BEKOV_COLOUR)
		&"bek_3":
			narrator.say("C2_SPK_BEKOV", "C2_BEK_003", StoryNarrator.BEKOV_COLOUR)
		&"hiss":
			narrator.cue("synth:static", at, -8.0, 1.0, 15.0, 2.0)
		&"moo":
			narrator.cue(StoryNarrator.MOO, at, -6.0, 0.6, 25.0)
			narrator.say("C2_SPK_RADIO", "C2_CAP_MOO", StoryNarrator.NARRATOR_COLOUR)
		&"end":
			tape_playing = false
			_quiet = 0.0
			if not tape_heard:
				tape_heard = true
				_objective("C2_OBJ_RADIO")
				_later(8.0, func() -> void: narrator.bark("C2_BARK_AFTER_TAPE", at))
			tape_finished.emit()


# ---- 2.3 radio, 2.4 locker ----------------------------------------------------------------

func _on_radio_heard() -> void:
	_quiet = 0.0
	_objective("C2_OBJ_SEARCH")


func _on_radio_step(step: StringName) -> void:
	if step == &"after" and multiplayer.is_server():
		narrator.bark("C2_BARK_AFTER_RADIO", _radio.global_position)


func _on_locker(is_open: bool) -> void:
	if not is_open or not multiplayer.is_server():
		return
	_quiet = 0.0
	narrator.message("C2_HINT_PISTOL")
	_later(4.0, func() -> void: narrator.message("C2_HINT_WALKIE"))


# ---- 2.5 scares ---------------------------------------------------------------------------

func _tick_scares(delta: float) -> void:
	var calm: bool = not _armed and not event.is_running() and not is_event_done
	if calm and not hoof_done and elapsed >= Ch2Rules.HOOF_AFTER and _someone_inside() and not _radio.has_ui_open():
		hoof_done = true
		_hoofbeats()
	if calm and not phone_decided and elapsed >= Ch2Rules.PHONE_AFTER and _someone_inside():
		phone_decided = true
		if Ch2Rules.payphone_rings(SeedService.seed_value, narrator.team_size()):
			phone_ringing = true
			_ring_left = Ch2Rules.PHONE_RING_SECONDS
			_apply_ring.rpc(true)
	if phone_ringing:
		_ring_left -= delta
		if _ring_left <= 0.0:
			phone_ringing = false
			_apply_ring.rpc(false)


func _hoofbeats() -> void:
	for hit: int in HOOF_HITS:
		var fraction: float = float(hit) / (HOOF_HITS - 1)
		var at: Vector3 = Vector3(lerpf(-9.0, 9.0, fraction), 3.6, -2.0)
		_later(HOOF_SPAN * fraction + 0.01, func() -> void: narrator.cue("hit_metal", at, 6.0, 0.5, 45.0))
	narrator.say("C2_SPK_RADIO", "C2_CAP_HOOVES", StoryNarrator.NARRATOR_COLOUR)
	_later(2.0, func() -> void: narrator.bark("C2_BARK_IMPOSSIBLE", Vector3(0.0, 0.0, 3.0)))


func _on_payphone(prop: StoryProp) -> void:
	if not multiplayer.is_server():
		return
	if not phone_ringing:
		narrator.message("C2_MSG_LINE_DEAD")
		return
	phone_ringing = false
	phone_answered = true
	_apply_ring.rpc(false)
	narrator.cue("synth:chew", prop.global_position, 3.0, 1.0, 20.0, 3.0)
	_later(3.0, func() -> void: narrator.cue("synth:dial", prop.global_position, -6.0, 1.0, 20.0, 2.0))
	if narrator.is_solo():
		_later(5.5, func() -> void: narrator.bark("C1_BARK_ALONE", prop.global_position))


func _on_fridge(_prop: StoryProp) -> void:
	(_level.get_node(^"Meat") as Node3D).visible = not event.bags_taken


func _on_cell_bell(prop: StoryProp) -> void:
	narrator.cue(StoryNarrator.BELL, prop.global_position, -10.0, 1.6, 20.0, 2.0)


# ---- 2.6 the visitor ----------------------------------------------------------------------

func _tick_event_trigger() -> void:
	if event.state != HideEvent.State.IDLE or is_event_done:
		return
	if not _armed and ((_radio.is_solved and _locker.is_solved) or elapsed >= Ch2Rules.EVENT_FALLBACK):
		_armed = true
		_quiet = 0.0
	if _armed and _quiet >= Ch2Rules.EVENT_QUIET and not tape_playing and not _someone_in_a_menu():
		event.begin()


func _someone_in_a_menu() -> bool:
	for player: Player in Graybox.players(get_tree()):
		# Only the host's own body shows its menu state; remote bodies never set it.
		if player.is_multiplayer_authority() and player.input_locked and player.vehicle == null:
			return true
	return false


func _on_event_finished() -> void:
	if not multiplayer.is_server() or is_event_done:
		return
	is_event_done = true
	_armed = false
	_later(2.0, func() -> void: narrator.player_line("C2_SOLO_041" if narrator.is_solo() else "C2_GRP_040", Vector3(0.0, 0.0, 3.0)))
	if not narrator.is_solo():
		_later(7.0, func() -> void: narrator.player_line("C2_GRP_041", Vector3(0.0, 0.0, 3.0)))
	_later(7.0, func() -> void: _objective("C2_OBJ_FARM"))
	event_done.emit()


# ---- the ride out -------------------------------------------------------------------------

func _tick_leave(delta: float) -> void:
	_blocked_clock = maxf(_blocked_clock - delta, 0.0)
	var riders: int = 0
	var living: Array[Player] = Graybox.players(get_tree())
	for player: Player in living:
		if Graybox.inside(_leave_zone, player.global_position) and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null:
			riders += 1
	if riders == 0:
		_leave_clock = -1.0
		return
	if not is_event_done:
		if _blocked_clock <= 0.0:
			_blocked_clock = 8.0
			narrator.message("C2_MSG_NOT_YET")
		return
	_leave_clock = 0.0 if _leave_clock < 0.0 else _leave_clock + delta
	if riders >= living.size() or _leave_clock >= Ch2Rules.LEAVE_COUNTDOWN:
		_finish()


func _finish() -> void:
	if is_finished:
		return
	is_finished = true
	chapter_completed.emit()
	# Riding out past the pole with the cut wire: a fade to black, then the hunt (SCRIPT 2.6).
	var origin: Vector3 = Vector3.ZERO
	for player: Player in Graybox.players(get_tree()):
		origin = player.global_position
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, CutsceneLibrary.CH2_TO_CH3, {"origin": origin})
	if scene == null:
		_complete_chapter()
		return
	scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _complete_chapter(), CONNECT_ONE_SHOT)


func _complete_chapter() -> void:
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(2)


# ---- save ---------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {
		"elapsed": elapsed, "tape": tape_heard, "hoof": hoof_done, "phone": phone_decided,
		"arrival": arrival_said, "event_done": is_event_done,
	}


## A restored save: a tape or an event that was running is cancelled, everything else comes back.
func set_state(state: Dictionary) -> void:
	elapsed = float(state.get("elapsed", 0.0)) if state.get("elapsed") is float or state.get("elapsed") is int else 0.0
	tape_heard = str(state.get("tape", false)) == "true"
	hoof_done = str(state.get("hoof", false)) == "true"
	phone_decided = str(state.get("phone", false)) == "true"
	arrival_said = str(state.get("arrival", false)) == "true"
	is_event_done = str(state.get("event_done", false)) == "true"
	tape_playing = false
	phone_ringing = false
	phone_answered = false
	is_finished = false
	_armed = false
	_delayed.clear()
	_leave_clock = -1.0
	if multiplayer.is_server():
		event.cancel()
		_apply_ring.rpc(false)


@rpc("authority", "call_local", "reliable")
func _apply_ring(on: bool) -> void:
	var ring: AudioStreamPlayer3D = _level.get_node(^"Payphone/Ring") as AudioStreamPlayer3D
	if on:
		ring.play()
	else:
		ring.stop()
