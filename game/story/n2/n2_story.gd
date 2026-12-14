class_name N2Story
extends Node
## The host's beat machine for chapter 2 "The Farm" (docs/story/NEW_STORY_SPEC.md section 2.2): arrive, explore, the farmer
## wakes, find the UAZ, repair it with the whole team, start it, the cow kills the farmer, the chase (field, then
## asphalt), the fuel runs out at the village sign. One phase at a time; only the host decides. `tick()` is what
## _physics_process calls. Saved as a stateful node: a reload puts the phase back (the escape and the chase restart
## from "repaired, engine off").

signal phase_changed(new_phase: Phase)
signal chapter_completed

enum Phase { ARRIVE, EXPLORE, REVEAL, FIND_CAR, REPAIR, START, ESCAPE, CHASE, ROAD, STALL, DONE }

const OBJECTIVES: Dictionary[int, String] = {
	Phase.REVEAL: "N2_OBJ_HIDE", Phase.FIND_CAR: "N2_OBJ_CAR", Phase.REPAIR: "N2_OBJ_PARTS", Phase.START: "N2_OBJ_START",
	Phase.ESCAPE: "N2_OBJ_GATE", Phase.CHASE: "N2_OBJ_DRIVE", Phase.ROAD: "N2_OBJ_ROAD",
}
const HOUSE_BOX: AABB = AABB(Vector3(24.0, -1.0, -54.0), Vector3(20.0, 6.0, 24.0))
const EXPLORE_AFTER: float = 4.0
const FIND_CAR_RANGE: float = 6.0
const DARK_HINT_AFTER: float = 60.0
const GUN_HINT_AFTER: float = 3.0
const ALL_IN_EVERY: float = 20.0
const GATE_HINT_EVERY: float = 8.0
const STALL_LINE_DELAY: float = 1.0

var phase: Phase = Phase.ARRIVE
var phase_time: float = 0.0
var revealed: bool = false
var found_car: bool = false
var narrator: StoryNarrator
## Seconds the team has stood still on the repair without a step (the hint ladder reads it).
var waited: float = 0.0

var _level: Node3D
var _compound: N2Compound
var _house: N2House
var _repair: N2Repair
var _monsters: N2Monsters
var _escape: N2Escape
var _chase: N2Chase
var _checkpoints: Dictionary[String, GatedCheckpoint] = {}
var _since_start: float = 0.0
var _reveal_clock: float = -1.0
var _awake_for: float = 0.0
var _dark_said: bool = false
var _rung: int = -1
var _farmer_sends: Array[float] = []
var _all_in_clock: float = 0.0
var _gun_clock: float = -1.0
var _gate_hint_clock: float = 0.0
var _stall_clock: float = -1.0
var _done: bool = false
var _stall_said: bool = false
var _arrive_said: bool = false
var _gun_barked: bool = false


func setup(level: Node3D, story_narrator: StoryNarrator, parts: Dictionary) -> void:
	_level = level
	narrator = story_narrator
	_compound = parts["compound"] as N2Compound
	_house = parts["house"] as N2House
	_repair = parts["repair"] as N2Repair
	_monsters = parts["monsters"] as N2Monsters
	_escape = parts["escape"] as N2Escape
	_chase = parts["chase"] as N2Chase
	_checkpoints = parts["checkpoints"] as Dictionary[String, GatedCheckpoint]
	add_to_group(&"stateful")
	_repair.part_installed.connect(_on_part_installed)
	_repair.step_done.connect(_on_step_done)
	_repair.all_parts_installed.connect(_on_all_parts)
	_repair.engine_started.connect(_on_engine_started)
	_repair.engine_stalled.connect(_on_engine_stalled)
	_escape.finished.connect(_on_escape_finished)
	_chase.gave_up.connect(_on_chase_gave_up)
	_arm_checkpoints()


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


## Host: advances the story by `delta` seconds. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	if not multiplayer.is_server() or Graybox.players(get_tree()).is_empty() or _done:
		return
	if CutscenePlayer.is_any_running():
		return
	phase_time += delta
	_since_start += delta
	_tick_phase(delta)
	_tick_reveal(delta)
	_tick_pressure(delta)
	_tick_hints(delta)
	_watch_gate(delta)


func _tick_phase(delta: float) -> void:
	match phase:
		Phase.ARRIVE:
			if phase_time >= 0.3 and not _arrive_said:
				_arrive_said = true
				narrator.player_line("N2_GRP_001", N2Rules.SPAWN)
			if phase_time >= EXPLORE_AFTER:
				_enter(Phase.EXPLORE)
		Phase.EXPLORE, Phase.REVEAL, Phase.FIND_CAR:
			_tick_find_car()
			_tick_reveal_trigger()
		Phase.REPAIR:
			_tick_reveal_trigger()
		Phase.ESCAPE:
			_escape.tick(delta)
			_tick_chase_start(delta)
		Phase.CHASE:
			_tick_chase(delta)
		Phase.ROAD:
			_tick_road()
	if phase >= Phase.CHASE and phase < Phase.STALL:
		_check_stall()
	if phase == Phase.STALL and _stall_clock >= 0.0:
		_stall_clock -= delta
		if _stall_clock <= 0.0 and not _stall_said:
			_stall_said = true
			narrator.player_line("N2_GRP_041", _repair.vehicle.global_position)


func _enter(next: Phase) -> void:
	if next <= phase and next != Phase.ARRIVE:
		return
	phase = next
	phase_time = 0.0
	if OBJECTIVES.has(next) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[next])
	_arm_checkpoints()
	phase_changed.emit(next)


# ---- the farm: reveal and the car found ---------------------------------------------------------------------

func _tick_find_car() -> void:
	if found_car:
		return
	for player: Player in Graybox.players(get_tree()):
		if player.global_position.distance_to(_repair.vehicle.global_position) <= FIND_CAR_RANGE:
			found_car = true
			narrator.player_line("N2_GRP_010", _repair.vehicle.global_position)
			_repair._update_notebook()
			_enter(Phase.FIND_CAR)
			return


func _tick_reveal_trigger() -> void:
	if revealed or _reveal_clock >= 0.0:
		return
	var in_house: bool = false
	for player: Player in Graybox.players(get_tree()):
		in_house = in_house or HOUSE_BOX.has_point(player.global_position)
	if in_house or _since_start >= N2Rules.REVEAL_FALLBACK_SECONDS:
		start_reveal()


## The farmer's reveal (ch4_mechanics 4.2): a creak, the chain snaps at 3 s, he is at the shaft at 4 s.
func start_reveal() -> void:
	if not multiplayer.is_server() or revealed or _reveal_clock >= 0.0:
		return
	_reveal_clock = 0.0
	if phase < Phase.REVEAL:
		_enter(Phase.REVEAL)


func _tick_reveal(delta: float) -> void:
	if _reveal_clock >= 0.0:
		var before: float = _reveal_clock
		_reveal_clock += delta
		if before < 0.01:
			narrator.cue("door_creak_open", N2House.SHAFT_DOOR + Vector3(0.0, 1.0, 0.0), 0.0, 0.7, 40.0)
		if before < 3.0 and _reveal_clock >= 3.0:
			narrator.cue("hit_metal", N2House.SHAFT_DOOR + Vector3(0.0, 1.0, 0.0), 3.0, 0.6, 45.0)
			_house.shaft_door.monster_open(N2House.SHAFT_BOTTOM, true)
		if before < 4.0 and _reveal_clock >= 4.0:
			_wake_farmer()
			_reveal_clock = -1.0
	if revealed and _monsters.farmer_is_awake():
		_awake_for += delta
		if not _dark_said and _awake_for >= DARK_HINT_AFTER:
			_dark_said = true
			narrator.message("N2_HINT_DARK")


func _wake_farmer() -> void:
	revealed = true
	_monsters.wake_farmer(N2House.SHAFT_BOTTOM)
	_monsters.farmer.unfold(1.0)
	narrator.bark("N2_BARK_FARMER", N2House.SHAFT_BOTTOM)


# ---- the repair --------------------------------------------------------------------------------------------

func _on_step_done(_step: int) -> void:
	waited = 0.0
	_rung = -1


func _on_part_installed(_part: StringName) -> void:
	if not multiplayer.is_server():
		return
	narrator.bark("N2_BARK_PART", _repair.vehicle.global_position)
	if phase < Phase.REPAIR:
		_enter(Phase.REPAIR)
	# The farmer is sent to the shed 15 s after every part.
	_farmer_sends.append(N2Rules.FARMER_SENT_AFTER_PART)
	_arm_checkpoints()


func _on_all_parts() -> void:
	if multiplayer.is_server() and phase < Phase.START:
		_enter(Phase.START)


func _tick_pressure(delta: float) -> void:
	if _repair.vehicle.cabin_searched and not _gun_barked:
		_gun_barked = true
		narrator.bark("N2_BARK_GUN", _repair.vehicle.global_position)
	for index: int in range(_farmer_sends.size() - 1, -1, -1):
		_farmer_sends[index] -= delta
		if _farmer_sends[index] <= 0.0:
			_farmer_sends.remove_at(index)
			if _monsters.farmer_is_awake():
				_monsters.farmer.patrol_towards(FarmLayout.MACHINERY_SHED)


func _tick_hints(delta: float) -> void:
	if phase < Phase.FIND_CAR or phase > Phase.START:
		return
	waited += delta
	var rung: int = N2Rules.hint_rung(waited)
	if rung <= _rung:
		return
	_rung = rung
	var missing: Array[StringName] = N2Rules.missing_parts(_repair.done)
	if missing.is_empty():
		if rung == 0:
			narrator.message("N2_HINT_START")
		return
	var part: StringName = missing[0]
	match rung:
		0:
			narrator.message(N2Rules.hint_key(part, 0))
		1:
			if Notebook.current != null:
				Notebook.current.add_hint("N2_HINT_TITLE", N2Rules.hint_key(part, 1))
		2:
			narrator.cue("hit_metal", _nudge_spot(part), 0.0, 0.8, 30.0)


## Where a missing part is, for the 600 s nudge (a sound at the spot).
func _nudge_spot(part: StringName) -> Vector3:
	match part:
		&"wheel":
			return _compound.wheel.global_position
		&"battery":
			return FarmLayout.MACHINERY_SHED + Vector3(-1.9, 1.5, -3.4)
		&"rotor":
			return _house.rotor.global_position
	return _compound.petrol_can.global_position


# ---- start, escape, chase ------------------------------------------------------------------------------------

func _on_engine_started() -> void:
	if not multiplayer.is_server() or phase >= Phase.ESCAPE:
		return
	narrator.player_line("N2_BARK_START2", _repair.vehicle.global_position)
	_enter(Phase.ESCAPE)
	_escape.begin()


func _on_escape_finished() -> void:
	_all_in_clock = ALL_IN_EVERY


func _tick_chase_start(delta: float) -> void:
	if not _escape.is_done():
		return
	var living: Array[Player] = Graybox.players(get_tree())
	var seated: int = 0
	for player: Player in living:
		if player.vehicle == _repair.vehicle:
			seated += 1
	if N2Rules.everyone_aboard(living.size(), seated):
		_start_chase()
		return
	_all_in_clock += delta
	if _all_in_clock >= ALL_IN_EVERY:
		_all_in_clock = 0.0
		narrator.message("N2_MSG_ALL_IN")


func _start_chase() -> void:
	_chase.begin(_repair.vehicle, _monsters.cow)
	_enter(Phase.CHASE)
	_gun_clock = GUN_HINT_AFTER


func _tick_chase(delta: float) -> void:
	if _gun_clock >= 0.0:
		_gun_clock -= delta
		if _gun_clock < 0.0 and not _repair.vehicle.cabin_searched:
			narrator.message("N2_HINT_GUN")
	if _repair.vehicle.surface == &"road":
		_enter(Phase.ROAD)


func _tick_road() -> void:
	var at: Vector3 = _repair.vehicle.global_position
	if at.x >= N2Rules.ROAD_CHECKPOINT_X and N2Rules.surface_at(at) == &"road":
		_reach_road_checkpoint()


func _reach_road_checkpoint() -> void:
	if CheckpointService.current == null or CheckpointService.current.last.get("checkpoint_id", "") == "cp2_4":
		return
	CheckpointService.current.reach(_level, "cp2_4", Vector3(N2Rules.ROAD_CHECKPOINT_X, 0.5, N2Rules.ROAD_Z), Chapters.level_index(N2Rules.CHAPTER))


func _on_chase_gave_up() -> void:
	if multiplayer.is_server() and phase < Phase.STALL:
		narrator.player_line("N2_GRP_030", _repair.vehicle.global_position)
		_enter(Phase.ROAD)


## The vehicle breaks the gate itself (`VehicleBreakable`); this only says so when the car creeps up to a shut one.
func _watch_gate(delta: float) -> void:
	_gate_hint_clock = maxf(_gate_hint_clock - delta, 0.0)
	var car: Vehicle = _repair.vehicle
	if _compound.gate.is_broken or not _repair.running:
		return
	var front: Vector3 = car.global_position + (-car.global_basis.z) * 2.2
	var close: bool = absf(front.x - N2Rules.GATE_AT.x) <= FarmLayout.GATE_WIDTH / 2.0 + 0.5 and absf(front.z - N2Rules.GATE_AT.z) <= 1.6
	if close and absf(car.speed) > 0.5 and absf(car.speed) < _compound.gate.min_speed and _gate_hint_clock <= 0.0:
		_gate_hint_clock = GATE_HINT_EVERY
		narrator.message("N2_HINT_GATE")


# ---- the end -------------------------------------------------------------------------------------------------

## The tank is empty after the chase began, or the car is at the village sign.
func _check_stall() -> void:
	var car: Vehicle = _repair.vehicle
	var at: Vector3 = car.global_position
	var at_sign: bool = absf(at.x - N2Rules.SIGN_AT.x) <= N2Rules.SIGN_ZONE_SIZE.x / 2.0 and absf(at.z - N2Rules.SIGN_AT.z) <= N2Rules.SIGN_ZONE_SIZE.z / 2.0
	var dry: bool = phase >= Phase.ROAD and car.fuel.litres <= car.fuel.floor_litres + 0.0005 and car.fuel.litres < N2Rules.PETROL_LITRES - 0.01
	if at_sign or dry:
		begin_stall()


## Host: the engine sputters and dies (2 s); the chase is over for good.
func begin_stall() -> void:
	if not multiplayer.is_server() or phase >= Phase.STALL:
		return
	_chase.stop()
	_monsters.cow.hide_now()
	_enter(Phase.STALL)
	_stall_clock = STALL_LINE_DELAY
	narrator.player_line("N2_GRP_040", _repair.vehicle.global_position)
	_repair.stall()


func _on_engine_stalled() -> void:
	if multiplayer.is_server() and phase == Phase.STALL:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var director: ChapterDirector = ChapterDirector.current
	if director != null:
		director.set_flag(&"car_health", _repair.vehicle.health)
		director.set_flag(&"has_shotgun", _repair.vehicle.cabin_searched)
		director.set_flag(&"shells", spare_shells())
	_enter(Phase.DONE)
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, N2Scenes.TO_N3, {"origin": _repair.vehicle.global_position})
	if scene != null:
		scene.finished.connect(_complete.unbind(2), CONNECT_ONE_SHOT)
	else:
		_complete()


## The shells for the next chapter: the ones in the gun and the loose ones that were not used up (0 if never found).
func spare_shells() -> int:
	if not _repair.vehicle.cabin_searched:
		return 0
	var count: int = ShotgunState.of(_repair.shotgun).loaded
	for item: WorldItem in _repair.shells:
		if item.state != WorldItem.State.CONSUMED:
			count += 1
	return count


func _complete() -> void:
	chapter_completed.emit()
	if ChapterDirector.current != null:
		_complete_deferred.call_deferred()


func _complete_deferred() -> void:
	ChapterDirector.current.complete_chapter(N2Rules.CHAPTER)


# ---- checkpoints -----------------------------------------------------------------------------------------

## Which checkpoints are open for a phase and the number of parts (a pure rule, also used after a restore).
static func armed_for(story_phase: int, parts: int) -> Dictionary[String, bool]:
	var open: Dictionary[String, bool] = {}
	open["cp2_0"] = true
	open["cp2_1"] = story_phase >= Phase.FIND_CAR
	open["cp2_2"] = parts >= N2Rules.PARTS_FOR_CP2
	open["cp2_3"] = story_phase >= Phase.ESCAPE and story_phase < Phase.ROAD
	return open


func _arm_checkpoints() -> void:
	if _checkpoints.is_empty():
		return
	var open: Dictionary[String, bool] = armed_for(phase, N2Rules.parts_installed(_repair.done).size() if _repair != null else 0)
	for id: String in open:
		if _checkpoints.has(id):
			_checkpoints[id].arm(open[id])


func get_state() -> Dictionary:
	return {"phase": phase, "revealed": revealed, "found_car": found_car, "since": _since_start}


## Host (a checkpoint reload): the phase is put back; the escape and the chase start over from "repaired, engine off".
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: int = clampi(int(state.get("phase", Phase.ARRIVE)), Phase.ARRIVE, Phase.DONE)
	if saved == Phase.ESCAPE or saved == Phase.CHASE:
		saved = Phase.START
	if saved >= Phase.STALL:
		saved = Phase.ROAD
	phase = saved as Phase
	phase_time = 0.0
	revealed = str(state.get("revealed", false)) == "true"
	found_car = str(state.get("found_car", false)) == "true"
	_since_start = float(state.get("since", 0.0))
	_reveal_clock = -1.0
	_awake_for = 0.0
	_farmer_sends.clear()
	_done = false
	_stall_said = false
	_stall_clock = -1.0
	waited = 0.0
	_rung = -1
	_escape.reset()
	_chase.stop()
	_chase.running = false
	_monsters.cow.hide_now()
	if revealed:
		_monsters.wake_farmer(Vector3(31.0, 0.05, -33.0))
	else:
		_monsters.rest_farmer()
	_arm_checkpoints()
	if phase == Phase.ROAD:
		_seat_everyone.call_deferred()


## After a reload on the road everybody sits in the car (the spawn is beside it).
func _seat_everyone() -> void:
	await get_tree().create_timer(0.8).timeout
	var car: Vehicle = _repair.vehicle
	var next: Array[int] = []
	next.resize(car.occupants.size())
	next.fill(0)
	var seat: int = 0
	var peers: Array[int] = []
	for player: Player in Graybox.players(get_tree()):
		peers.append(player.get_multiplayer_authority())
	peers.sort()
	for peer: int in peers:
		if seat < next.size():
			next[seat] = peer
			seat += 1
	car._apply_occupants.rpc(next)
