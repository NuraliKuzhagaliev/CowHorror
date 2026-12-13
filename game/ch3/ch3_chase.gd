class_name Ch3Chase
extends Node
## The road, the encounter, the bike chase, the crash and the canal lesson of chapter 3
## (docs/chapters/ch3_mechanics.md sections 2, 3.1-3.4). The host runs the story; every peer
## runs the hazards of the bike it drives. Stage changes are told to everybody.

signal stage_changed(stage: Ch3Rules.Stage)
signal bike_crashed(bike: Vehicle)

const BIKE_SPEED_CAP_RATE: float = 20.0
const BOARD_DELAY: float = 1.0
const BELL_RINGS: int = 3
const BELL_EVERY: float = 0.5
const BELLOW_AT: float = 1.5
const CHASE_AT: float = 3.0
const EDGE_HOLD_SECONDS: float = 3.0
const WRECK_TRAUMA: float = 0.9
const BIKE_SPACING: float = 1.0
const BIKE_Z: float = -2.5
const FIELD_ZORKA_AT: Vector3 = Vector3(-40.0, 0.0, -1262.0)
const LAMP_RANGE: float = 35.0

var stage: Ch3Rules.Stage = Ch3Rules.Stage.ROAD
var zorka: Ch3Zorka
var bikes: Array[Vehicle] = []
## The wall of fog at the encounter line: shut until the phone is found.
var phone_gate: StaticBody3D

var _boarded: bool = false
var _level_clock: float = 0.0
var _warned_at: float = -100.0
var _stage_clock: float = 0.0
var _rings_done: int = 0
var _bellowed: bool = false
var _chasing: bool = false
var _arrived: bool = false
var _routed: bool = false
var _hazard_wait: Dictionary[Vehicle, float] = {}
var _crashed: Array[Vehicle] = []
var _hazards: Array[Dictionary] = Ch3Layout.hazards()


## Builds the bikes; `parent` is the level.
func setup(parent: Node3D, team: int) -> void:
	add_to_group(&"stateful")
	for index: int in Ch3Rules.bike_count(team):
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.max_speed = Ch3Rules.BIKE_HARD_SPEED
		bike.position = Vector3(BIKE_SPACING * index, 0.05, BIKE_Z)
		parent.add_child(bike)
		bikes.append(bike)
		var lamp: SpotLight3D = SpotLight3D.new()
		lamp.name = "Lamp"
		lamp.position = Vector3(0.0, 1.1, -0.9)
		lamp.spot_range = LAMP_RANGE
		lamp.spot_angle = 32.0
		lamp.light_energy = 3.0
		bike.add_child(lamp)
	_build_gate(parent)
	if zorka != null:
		zorka.chase_arrived.connect(_on_chase_arrived)
		zorka.route_finished.connect(_on_route_finished)


func _build_gate(parent: Node3D) -> void:
	phone_gate = StaticBody3D.new()
	phone_gate.name = "PhoneGate"
	phone_gate.collision_layer = 1
	phone_gate.position = Vector3(0.0, 2.0, Ch3Layout.GATE_Z)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(Ch3Layout.CORRIDOR_HALF_WIDTH * 2.0, 4.0, 1.0)
	shape.shape = box
	phone_gate.add_child(shape)
	parent.add_child(phone_gate)


func has_phone() -> bool:
	return ChapterDirector.current != null and ChapterDirector.current.has_evidence(&"E3")


func _physics_process(delta: float) -> void:
	_level_clock += delta
	_apply_local_hazards(delta)
	_update_gate()
	if not multiplayer.is_server():
		return
	_stage_clock += delta
	_free_dead_seats()
	if not _boarded and _level_clock >= BOARD_DELAY and stage == Ch3Rules.Stage.ROAD:
		board_everyone()
	match stage:
		Ch3Rules.Stage.ROAD:
			_watch_gate()
		Ch3Rules.Stage.ENCOUNTER:
			_run_encounter()
		Ch3Rules.Stage.CHASE:
			_watch_crash_line()
		Ch3Rules.Stage.CANAL:
			_run_lesson()
			_watch_field()


# ---- the gate and the riders ------------------------------------------------------------

func _update_gate() -> void:
	if phone_gate != null:
		phone_gate.collision_layer = 0 if has_phone() else 1


func _players() -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		list.append(node as Player)
	list.sort_custom(func(a: Player, b: Player) -> bool: return a.get_multiplayer_authority() < b.get_multiplayer_authority())
	return list


## Host only: everyone sits on their own bike.
func board_everyone() -> void:
	_boarded = true
	var players: Array[Player] = _players()
	for index: int in mini(players.size(), bikes.size()):
		var next: Array[int] = [players[index].get_multiplayer_authority()]
		bikes[index]._apply_occupants.rpc(next)


func _free_dead_seats() -> void:
	for bike: Vehicle in bikes:
		var peer: int = bike.driver()
		if peer == 0:
			continue
		for player: Player in _players():
			if player.get_multiplayer_authority() == peer and player.is_dead:
				bike._free_seat_of(peer)


## The lead living player is the one who first reaches the line.
func _watch_gate() -> void:
	if not has_phone():
		_warn_at_gate()
		return
	for player: Player in _players():
		if not player.is_dead and player.global_position.z <= Ch3Layout.GATE_Z:
			_begin_encounter()
			return


## A rider at the fog wall without the phone: tell everybody what to do.
func _warn_at_gate() -> void:
	if _level_clock - _warned_at < 8.0:
		return
	for player: Player in _players():
		if player.global_position.z <= Ch3Layout.GATE_Z + 3.0 and not player.is_dead:
			_warned_at = _level_clock
			for other: Player in _players():
				other.show_message("C3_MSG_PHONE_BUZZ")
			if Notebook.current != null:
				Notebook.current.set_objective("C3_OBJ_PHONE")
			return


func _begin_encounter() -> void:
	_rings_done = 0
	_bellowed = false
	_chasing = false
	_set_stage(Ch3Rules.Stage.ENCOUNTER)


func _run_encounter() -> void:
	if _rings_done < BELL_RINGS and _stage_clock >= BELL_EVERY * float(_rings_done):
		_rings_done += 1
		_far_bell.rpc()
	if not _bellowed and _stage_clock >= BELLOW_AT:
		_bellowed = true
		zorka.bellow()
		_bark_near_lead("C3_BARK_SEE_COW")
	if not _chasing and _stage_clock >= CHASE_AT:
		_chasing = true
		var path: PackedVector3Array = Ch3Layout.chase_path()
		zorka.start_rubber_chase(path, Ch3Layout.progress(path, Ch3Layout.EDGE_STOP))
		_set_stage(Ch3Rules.Stage.CHASE)


func _bark_near_lead(base_id: String) -> void:
	var players: Array[Player] = _players()
	if not players.is_empty() and DialogueDirector.current != null:
		DialogueDirector.current.bark(base_id, players[0])


@rpc("authority", "call_local", "reliable")
func _far_bell() -> void:
	if zorka != null:
		zorka._play("bell")


# ---- hazards: each peer for the bike it drives -----------------------------------------

func _apply_local_hazards(delta: float) -> void:
	for bike: Vehicle in bikes:
		if bike.driver() == 0 or not bike.is_multiplayer_authority() or bike.is_wrecked:
			continue
		var wait: float = maxf(_hazard_wait.get(bike, 0.0) - delta, 0.0)
		var cap: float = Ch3Rules.bike_cap(Ch3Layout.is_hard_ground(bike.global_position), Input.is_action_pressed(&"sprint"))
		if bike.speed > cap:
			bike.speed = move_toward(bike.speed, cap, BIKE_SPEED_CAP_RATE * delta)
		if wait <= 0.0:
			var factor: float = hazard_factor_at(bike.global_position)
			if factor < 1.0:
				bike.speed *= factor
				wait = Ch3Rules.HAZARD_COOLDOWN
		_hazard_wait[bike] = wait


## The slowdown a bike takes at this point: 1.0 when it hits nothing.
func hazard_factor_at(at: Vector3) -> float:
	for hazard: Dictionary in _hazards:
		var centre: Vector3 = hazard["at"]
		if Vector2(at.x - centre.x, at.z - centre.z).length() <= float(hazard["radius"]):
			return Ch3Rules.hazard_factor(int(hazard["kind"]))
	return 1.0


# ---- the end of the chase ----------------------------------------------------------------

func _watch_crash_line() -> void:
	for bike: Vehicle in bikes:
		if bike.driver() != 0 and not bike.is_wrecked and bike.global_position.z <= Ch3Layout.CRASH_Z:
			crash_bike(bike)


## Host only: this bike goes off the broken bridge. Nobody is hurt: the riders land in the canal.
func crash_bike(bike: Vehicle) -> void:
	if not multiplayer.is_server() or _crashed.has(bike):
		return
	_crashed.append(bike)
	var riders: Array[int] = []
	for peer: int in bike.occupants:
		if peer != 0:
			riders.append(peer)
	var index: int = _crashed.size() - 1
	bike.hurt(bike.max_health)
	bike.global_position = _wreck_spot(index)
	bike.rotation = Vector3(0.0, 0.5 * float(index), deg_to_rad(70.0))
	bike.velocity = Vector3.ZERO
	bike.reset_physics_interpolation()
	if stage != Ch3Rules.Stage.CANAL:
		_set_stage(Ch3Rules.Stage.CANAL)
	var first: Player
	for peer: int in riders:
		var player: Player = _player_of(peer)
		if player == null:
			continue
		first = first if first != null else player
		player.respawn.rpc_id(peer, Ch3Layout.landing_spot(_crash_slot(peer)))
		_tumble.rpc_id(peer)
	bike_crashed.emit(bike)
	if first != null and DialogueDirector.current != null:
		DialogueDirector.current.bark("C3_CRASH", first)


func _crash_slot(peer: int) -> int:
	var players: Array[Player] = _players()
	for index: int in players.size():
		if players[index].get_multiplayer_authority() == peer:
			return index
	return 0


func _wreck_spot(index: int) -> Vector3:
	return Vector3(Ch3Layout.BRIDGE_X + 3.0 + 1.5 * float(index), Ch3Layout.CANAL_FLOOR_Y + 0.4, Ch3Layout.CANAL_SOUTH_Z - 5.0)


## The owner's camera tumbles for a moment.
@rpc("authority", "call_local", "reliable")
func _tumble() -> void:
	for player: Player in _players():
		if player.is_multiplayer_authority():
			player.get_node(^"%Camera").call(&"add_trauma", WRECK_TRAUMA)


func _on_chase_arrived() -> void:
	_arrived = true
	_stage_clock = 0.0
	# Whoever is still on a bike goes off the edge with the others.
	for bike: Vehicle in bikes:
		if bike.driver() != 0 and not bike.is_wrecked:
			crash_bike(bike)
	if stage != Ch3Rules.Stage.CANAL:
		_set_stage(Ch3Rules.Stage.CANAL)
	zorka.bellow()


## After her arrival she bellows, holds, and then walks the lesson route.
func _run_lesson() -> void:
	if _arrived and not _routed and _stage_clock >= EDGE_HOLD_SECONDS:
		_routed = true
		zorka.start_route(Ch3Rules.teaching_route())
		if Notebook.current != null:
			Notebook.current.set_objective("C3_OBJ_CANAL")
		for player: Player in _players():
			player.show_message("C3_HINT_BELL")


## The first player out of the canal on the north side is in the field.
func _watch_field() -> void:
	for player: Player in _players():
		if not player.is_dead and player.global_position.z <= Ch3Layout.FIELD_NORTH_Z and player.global_position.y > -1.0:
			_set_stage(Ch3Rules.Stage.FIELD)
			return


func _on_route_finished() -> void:
	if stage == Ch3Rules.Stage.CANAL:
		_set_stage(Ch3Rules.Stage.FIELD)


func _player_of(peer: int) -> Player:
	for player: Player in _players():
		if player.get_multiplayer_authority() == peer:
			return player
	return null


# ---- the stage ---------------------------------------------------------------------------

## Host only.
func advance_to(next: Ch3Rules.Stage) -> void:
	if multiplayer.is_server() and next > stage:
		_set_stage(next)


func _set_stage(next: Ch3Rules.Stage) -> void:
	_apply_stage.rpc(next)


@rpc("authority", "call_local", "reliable")
func _apply_stage(next: int) -> void:
	stage = next as Ch3Rules.Stage
	_stage_clock = 0.0
	stage_changed.emit(stage)


func get_state() -> Dictionary:
	return {"stage": int(stage)}


## Host only (a checkpoint reload): puts the bikes and Zorka where the stage says.
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("stage", 0)
	var wanted: int = clampi(int(saved) if saved is int or saved is float else 0, 0, int(Ch3Rules.Stage.FINALE))
	if wanted < int(Ch3Rules.Stage.CANAL) or int(stage) >= wanted:
		return
	_boarded = true
	for bike: Vehicle in bikes:
		if bike.driver() != 0:
			bike._free_seat_of(bike.driver())
		if not _crashed.has(bike):
			_crashed.append(bike)
			bike.hurt(bike.max_health)
			bike.global_position = _wreck_spot(_crashed.size() - 1)
			bike.rotation = Vector3(0.0, 0.5 * float(_crashed.size()), deg_to_rad(70.0))
			bike.reset_physics_interpolation()
	_apply_stage.rpc(wanted)
	if wanted >= int(Ch3Rules.Stage.FIELD):
		_routed = true
		zorka.place(FIELD_ZORKA_AT, 0.0)
		zorka.release_to_ai()
	else:
		_arrived = true
		_routed = false
		zorka.place(Ch3Layout.EDGE_STOP, 0.0)
		zorka.hold_at(Ch3Layout.EDGE_STOP, 0.0)
		zorka.bellow()
