class_name HideEvent
extends Node
## The visitor (docs/chapters/ch2_mechanics.md section 6, SCRIPT 2.6): the power dies, something huge
## walks through the police post, takes the meat from the fridge, may stop beside a hidden player,
## and leaves. Scripted and harmless: a dark shape that follows a route by the clock, no physics, no
## AI, not a monster of the Director. Players cannot break it; a watchdog ends it in 120 s.

signal finished
signal power_changed(is_on: bool)
## Someone was exposed at a check point and the visitor stopped to look at them.
signal mercy_given(peer_id: int)

enum State { IDLE, PREP, DARK, WALK_IN, AT_FRIDGE, WALK_TO_SPOT, AT_SPOT, WALK_OUT, LIGHTS, DONE }

const FOOTSTEP_EVERY: float = 0.9

var state: State = State.IDLE
var elapsed: float = 0.0
var mercies: int = 0
var stood_at_spot: String = ""
var hidden_at_stop: int = 0
var bags_taken: bool = false

var _level: Node3D
var _narrator: StoryNarrator
var _visitor: ScriptedMover
var _lamps: Array[FlickeringLamp] = []
var _clock: float = 0.0
var _pause_left: float = 0.0
var _checked_in: bool = false
var _checked_out: bool = false
var _checked_fridge: bool = false
var _step_clock: float = 0.0
var _spot_name: String = ""
var _door_opened: bool = false


func setup(level: Node3D, narrator: StoryNarrator, lamps: Array[FlickeringLamp]) -> void:
	_level = level
	_narrator = narrator
	_lamps = lamps
	_visitor = level.get_node(^"Visitor") as ScriptedMover
	_visitor.arrived.connect(_on_arrived)


func is_running() -> bool:
	return state != State.IDLE and state != State.DONE


## Host: starts the event.
func begin() -> void:
	if state != State.IDLE:
		return
	elapsed = 0.0
	mercies = 0
	bags_taken = false
	_door_opened = false
	_enter(State.PREP)


## Host: a restored save puts the event back to the start, with the lights on.
func cancel() -> void:
	if state == State.IDLE:
		return
	_visitor.halt()
	_pause_left = 0.0
	_apply_visible.rpc(false)
	_apply_fridge.rpc(false)
	_set_power(true)
	state = State.IDLE


## Host: advances the event by `delta` seconds.
func tick(delta: float) -> void:
	if not multiplayer.is_server() or not is_running():
		return
	elapsed += delta
	_clock += delta
	if elapsed >= Ch2Rules.EVENT_MAX + Ch2Rules.EVENT_PREP:
		force_finish()
		return
	_tick_footsteps(delta)
	_open_doors_near()
	if _pause_left > 0.0:
		_pause_left -= delta
		if _pause_left <= 0.0:
			_visitor.is_moving = _visitor.remaining() > 0.01
		return
	match state:
		State.PREP:
			if _clock >= Ch2Rules.EVENT_PREP:
				_enter(State.DARK)
		State.DARK:
			_tick_dark()
		State.WALK_IN, State.WALK_TO_SPOT, State.WALK_OUT:
			_check_points()
		State.AT_FRIDGE:
			_tick_fridge()
		State.AT_SPOT:
			if _clock >= Ch2Rules.SPOT_DWELL:
				_leave_from(_visitor.position, _spot_name)
		State.LIGHTS:
			if _clock >= Ch2Rules.LIGHTS_BACK:
				_enter(State.DONE)


func _enter(next: State) -> void:
	state = next
	_clock = 0.0
	match next:
		State.DARK:
			_set_power(false)
			_narrator.message("C2_HINT_HIDE")
		State.LIGHTS:
			_apply_visible.rpc(false)
			_set_power(true)
		State.DONE:
			finished.emit()


# ---- the walk -----------------------------------------------------------------------------

func _tick_dark() -> void:
	if _clock >= 3.0 and not _door_opened:
		_door_opened = true
		var door: Door = _level.get_node(^"BackDoor") as Door
		door.monster_open(Ch2Rules.BACK_DOOR_POINT + Vector3(5.0, 0.0, 0.0), true)
		_narrator.cue("door_creak_open", Vector3(10.0, 1.2, -1.0), 4.0, 0.7, 40.0)
	if _clock >= 6.0:
		_apply_visible.rpc(true)
		_checked_in = false
		_checked_fridge = false
		_checked_out = false
		_visitor.facing_override = NAN
		_visitor.start(Ch2Rules.approach_route(), Ch2Rules.VISITOR_SPEED)
		_enter(State.WALK_IN)


## At the back door (going in and out) and at the fridge: is someone in sight who is not hiding?
func _check_points() -> void:
	var route: PackedVector3Array = _visitor.path
	var at_door: float = Ch2Rules.door_distance(route)
	if state == State.WALK_IN and not _checked_in and _visitor.distance >= at_door:
		_checked_in = true
		_look_for_exposed()
	elif state == State.WALK_OUT and not _checked_out and _visitor.distance >= at_door:
		_checked_out = true
		_look_for_exposed()


func _on_arrived() -> void:
	if not multiplayer.is_server():
		return
	match state:
		State.WALK_IN:
			_enter(State.AT_FRIDGE)
			_open_fridge()
			if not _look_for_exposed():
				_checked_fridge = true
		State.WALK_TO_SPOT:
			_enter(State.AT_SPOT)
			_narrator.message("C2_HINT_BREATH")
			hidden_at_stop = _hidden_players().size()
			stood_at_spot = _spot_name
		State.WALK_OUT:
			_enter(State.LIGHTS)


func _open_fridge() -> void:
	_apply_fridge.rpc(true)


func _tick_fridge() -> void:
	if _clock >= 3.0 and not bags_taken:
		bags_taken = true
		_apply_bags.rpc(false)
	if _clock >= Ch2Rules.FRIDGE_DWELL:
		_apply_fridge.rpc(false)
		var hidden: Array[Player] = _hidden_players()
		var spot: HideSpot = _nearest_spot(hidden)
		if spot == null:
			_leave_from(Ch2Rules.FRIDGE_POINT, "")
		else:
			_spot_name = String(spot.name)
			_visitor.start(Ch2Rules.to_spot_route(_spot_name), Ch2Rules.VISITOR_SPEED)
			_enter(State.WALK_TO_SPOT)


func _leave_from(from: Vector3, spot_name: String) -> void:
	_checked_out = false
	_visitor.start(Ch2Rules.leave_route(from, spot_name), Ch2Rules.VISITOR_SPEED)
	_enter(State.WALK_OUT)


# ---- who is in sight ----------------------------------------------------------------------

func _hidden_players() -> Array[Player]:
	var found: Array[Player] = []
	for player: Player in Graybox.players(get_tree()):
		if player.hiding.is_in_spot() and player.hiding.spot != null and Ch2Rules.SPOT_TAILS.has(String(player.hiding.spot.name)):
			found.append(player)
	return found


## The spot of the hidden player nearest to the fridge (ties go to the lower peer id).
func _nearest_spot(hidden: Array[Player]) -> HideSpot:
	var best: Player = null
	for player: Player in hidden:
		if best == null:
			best = player
			continue
		var gap: float = player.hiding.spot.global_position.distance_to(Ch2Rules.FRIDGE_POINT)
		var best_gap: float = best.hiding.spot.global_position.distance_to(Ch2Rules.FRIDGE_POINT)
		if gap < best_gap - 0.01 or (is_equal_approx(gap, best_gap) and player.get_multiplayer_authority() < best.get_multiplayer_authority()):
			best = player
	return best.hiding.spot if best != null else null


## If somebody not hidden is in sight, the visitor stops and looks at them (once or twice per event).
## Returns whether he stopped.
func _look_for_exposed() -> bool:
	if mercies >= Ch2Rules.MERCY_LIMIT:
		return false
	var nearest: Player = null
	for player: Player in Graybox.players(get_tree()):
		if Ch2Rules.is_exposed(player.global_position, _visitor.global_position, player.hiding.is_in_spot()):
			if nearest == null or player.global_position.distance_to(_visitor.global_position) < nearest.global_position.distance_to(_visitor.global_position):
				nearest = player
	if nearest == null:
		return false
	mercies += 1
	_visitor.halt()
	var toward: Vector3 = nearest.global_position - _visitor.global_position
	_visitor.rotation.y = PathWalker.yaw_of(Vector3(toward.x, 0.0, toward.z).normalized())
	_pause_left = Ch2Rules.MERCY_SECONDS
	_flicker()
	mercy_given.emit(nearest.get_multiplayer_authority())
	return true


func _flicker() -> void:
	_apply_flicker.rpc()


## The visitor opens every closed door he walks up to, locked or not.
func _open_doors_near() -> void:
	for door_name: String in Ch2Rules.ROUTE_DOORS:
		var point: Vector3 = Ch2Rules.ROUTE_DOORS[door_name] as Vector3
		if _visitor.global_position.distance_to(point) <= 2.5:
			var door: Door = _level.get_node(NodePath(door_name)) as Door
			if door != null and not door.is_wide():
				door.monster_open(_visitor.global_position, true)


func _tick_footsteps(delta: float) -> void:
	if not _visitor.is_moving:
		return
	_step_clock -= delta
	if _step_clock <= 0.0:
		_step_clock = FOOTSTEP_EVERY
		_narrator.cue("hit_wood", _visitor.global_position, 4.0, 0.45, 30.0)


func _set_power(on: bool) -> void:
	_apply_power.rpc(on)
	power_changed.emit(on)


## Ends the event at once: the shape is gone, the lights are back.
func force_finish() -> void:
	if state == State.DONE or state == State.IDLE:
		return
	_visitor.halt()
	_apply_visible.rpc(false)
	_apply_fridge.rpc(false)
	if not bags_taken:
		bags_taken = true
		_apply_bags.rpc(false)
	_set_power(true)
	state = State.DONE
	finished.emit()


# ---- every peer ---------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_visible(on: bool) -> void:
	_visitor.visible = on


@rpc("authority", "call_local", "reliable")
func _apply_power(on: bool) -> void:
	for lamp: FlickeringLamp in _lamps:
		lamp.lit = on
	for node: Node in _level.get_tree().get_nodes_in_group(&"powered_loops"):
		var loop: AudioStreamPlayer3D = node as AudioStreamPlayer3D
		if on and not loop.playing:
			loop.play()
		elif not on:
			loop.stop()
	var radio: RadioSet = _level.get_node(^"Radio") as RadioSet
	radio.has_power = on


@rpc("authority", "call_local", "reliable")
func _apply_fridge(open: bool) -> void:
	(_level.get_node(^"FridgeLight") as Light3D).visible = open
	(_level.get_node(^"FridgeArm") as Node3D).visible = open


@rpc("authority", "call_local", "reliable")
func _apply_bags(present: bool) -> void:
	(_level.get_node(^"Meat") as Node3D).visible = present and (_level.get_node(^"Fridge") as StoryProp).found


## The lights stutter: on, off, on, off (they were off before and stay off).
@rpc("authority", "call_local", "reliable")
func _apply_flicker() -> void:
	_set_lamps(true)
	for delay: float in [0.12, 0.3, 0.45]:
		get_tree().create_timer(delay, false).timeout.connect(_toggle_lamps)


func _toggle_lamps() -> void:
	if state == State.DARK or state == State.WALK_IN or state == State.AT_FRIDGE or state == State.WALK_TO_SPOT or state == State.AT_SPOT or state == State.WALK_OUT:
		_set_lamps(not _lamps[0].lit)


func _set_lamps(on: bool) -> void:
	for lamp: FlickeringLamp in _lamps:
		lamp.lit = on
