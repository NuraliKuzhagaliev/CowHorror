class_name N1Chase
extends Node
## The cow of chapter 1 from her first step to the edge of the corn (docs/story/NEW_MECHANICS.md M8.2-M8.5): she
## appears on the road, comes towards the team, then hunts the player nearest to her with a rubber band that keeps
## the gap (road numbers, then corn numbers), kills inside her reach, and stops at the corn edge. Host only; the
## story calls `tick(delta)` so one clock drives everything (and a test can drive it by hand).

signal appeared
signal chase_started
signal corn_entered
signal rider_caught(peer: int)
signal edge_reached
## A hint line is due (a translation key, said once).
signal hint(key: String)
## The cow has gone for good.
signal finished

enum Stage { IDLE, APPROACH, WINDUP, CHASE, EDGE, GONE }

var stage: Stage = Stage.IDLE
var stage_time: float = 0.0
var zorka: N1Zorka
## For tests and the playthrough: how fast the target really moves (peer id -> m/s). Empty = read the vehicle.
var speed_override: Dictionary[int, float] = {}
## What she did in the last tick (tests read them).
var last_gap: float = 0.0
var last_speed: float = 0.0
var last_stretch: N1Rules.Stretch = N1Rules.Stretch.ROAD
var target_peer: int = 0

var _since_appeared: float = 0.0
var _bellow_clock: float = 0.0
var _hinted: Dictionary[StringName, bool] = {}
var _stopped_for: float = 0.0
var _off_ruts_for: float = 0.0


func setup(cow: N1Zorka) -> void:
	zorka = cow
	zorka.x_limit = N1Rules.EDGE_X


## Host: she appears at C0 and the approach begins.
func start() -> void:
	reset()
	stage = Stage.APPROACH
	zorka.place(N1Rules.COW_START, 0.0)
	appeared.emit()


## Back to nothing: the cow is away (a restore before the COW phase, a new run).
func reset() -> void:
	stage = Stage.IDLE
	stage_time = 0.0
	_since_appeared = 0.0
	_bellow_clock = 0.0
	_hinted.clear()
	_stopped_for = 0.0
	_off_ruts_for = 0.0
	target_peer = 0
	if zorka != null:
		zorka.go_away()


func tick(delta: float) -> void:
	if not multiplayer.is_server() or zorka == null or stage == Stage.IDLE or stage == Stage.GONE:
		return
	stage_time += delta
	match stage:
		Stage.APPROACH:
			_tick_approach(delta)
		Stage.WINDUP:
			_tick_windup()
		Stage.CHASE:
			_tick_chase(delta)
		Stage.EDGE:
			_tick_edge()


## Living players the cow can get at: not in the shop (she cannot come through the 1 m door).
func hunted() -> Array[Player]:
	var found: Array[Player] = []
	for player: Player in Graybox.players(get_tree()):
		if not N1Rules.in_shop(player.global_position):
			found.append(player)
	return found


## How fast a player is going: the vehicle he sits on, else his own pace.
func speed_of(player: Player) -> float:
	var peer: int = player.get_multiplayer_authority()
	if speed_override.has(peer):
		return speed_override[peer]
	var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
	if ride != null:
		return absf(ride.speed)
	return Vector2(player.velocity.x, player.velocity.z).length()


func nearest_hunted() -> Player:
	var best: Player = null
	var best_gap: float = INF
	for player: Player in hunted():
		var gap: float = _flat_gap(player.global_position)
		if gap < best_gap:
			best_gap = gap
			best = player
	return best


# ---- the approach ---------------------------------------------------------------------------

func _tick_approach(delta: float) -> void:
	_since_appeared += delta
	var target: Player = nearest_hunted()
	var fastest: float = 0.0
	for player: Player in hunted():
		fastest = maxf(fastest, speed_of(player))
	if target != null and N1Rules.chase_triggered(_flat_gap(target.global_position), fastest):
		_begin_windup()
		return
	var mode: StringName = N1Rules.cow_approach(_since_appeared)
	if mode == &"stand":
		zorka.hold()
		return
	if target == null:
		_pace(delta)
		return
	zorka.drive_to(target.global_position, N1Rules.approach_speed(mode))


## Everybody is in the shop: she paces 20 m from the door and bellows now and then (M8.2).
func _pace(delta: float) -> void:
	var spot: Vector3 = N1Rules.SHOP_DOOR + Vector3(-N1Rules.COW_PACE_DISTANCE, 0.0, 0.0)
	if _flat_gap(spot) > 2.0:
		zorka.drive_to(spot, N1Rules.COW_TROT_SPEED)
	else:
		zorka.hold()
	_bellow_clock += delta
	if _bellow_clock >= N1Rules.COW_BELLOW_EVERY:
		_bellow_clock = 0.0
		zorka.bellow()
	if _since_appeared >= N1Rules.COW_STUCK_HINT:
		_say(&"stuck", "N1_HINT_STUCK")


func _begin_windup() -> void:
	stage = Stage.WINDUP
	stage_time = 0.0
	zorka.bellow()


func _tick_windup() -> void:
	if stage_time >= N1Rules.COW_WINDUP:
		stage = Stage.CHASE
		stage_time = 0.0
		chase_started.emit()


# ---- the chase ------------------------------------------------------------------------------

func _tick_chase(delta: float) -> void:
	_note_players(delta)
	for player: Player in Graybox.players(get_tree()):
		if N1Rules.edge_reached(player.global_position.x):
			_begin_edge()
			return
	var target: Player = nearest_hunted()
	if target == null:
		zorka.hold()
		target_peer = 0
		return
	target_peer = target.get_multiplayer_authority()
	var gap: float = _flat_gap(target.global_position)
	var target_speed: float = speed_of(target)
	last_stretch = N1Rules.stretch_at(target.global_position)
	last_gap = gap
	last_speed = N1Rules.pursuit_speed(last_stretch, target_speed, gap)
	zorka.drive_to(target.global_position, last_speed)
	if N1Rules.catches(gap, target.is_riding()) and absf(target.global_position.y - zorka.global_position.y) < Zorka.MAX_HEIGHT_GAP:
		var peer: int = target.get_multiplayer_authority()
		zorka.catch_player(target)
		rider_caught.emit(peer)


## Hints and the corn signal, from what the players do.
func _note_players(delta: float) -> void:
	var slowest_rider: float = INF
	var in_field: bool = false
	var off_ruts: bool = false
	for player: Player in Graybox.players(get_tree()):
		var at: Vector3 = player.global_position
		if at.distance_to(N1Rules.BARRIER) <= N1Rules.BARRIER_HINT_DISTANCE and at.z > N1Rules.BARRIER.z:
			_say(&"detour", "N1_HINT_DETOUR")
		if N1Rules.in_corn(at):
			in_field = true
			if not N1Rules.on_ruts(at):
				off_ruts = true
		slowest_rider = minf(slowest_rider, speed_of(player))
	if in_field and not _hinted.has(&"corn"):
		_hinted[&"corn"] = true
		corn_entered.emit()
	_off_ruts_for = _off_ruts_for + delta if off_ruts else 0.0
	if _off_ruts_for >= 1.0:
		_say(&"ruts", "N1_HINT_RUTS")
	_stopped_for = _stopped_for + delta if slowest_rider < N1Rules.STOPPED_SPEED else 0.0
	if _stopped_for >= 1.5:
		_say(&"keep_moving", "N1_HINT_KEEP_MOVING")


func _say(id: StringName, key: String) -> void:
	if _hinted.has(id):
		return
	_hinted[id] = true
	hint.emit(key)


# ---- the edge -------------------------------------------------------------------------------

func _begin_edge() -> void:
	stage = Stage.EDGE
	stage_time = 0.0
	zorka.bellow()
	edge_reached.emit()


func _tick_edge() -> void:
	if stage_time < N1Rules.COW_WINDUP:
		return
	var back: Vector3 = Vector3(N1Rules.EDGE_X - N1Rules.EDGE_BACK_OFF, 0.0, zorka.global_position.z)
	zorka.drive_to(back, N1Rules.COW_WALK_SPEED * 2.0)
	if stage_time >= N1Rules.EDGE_HIDE_AFTER and not _seen_by_players():
		stage = Stage.GONE
		zorka.go_away()
		finished.emit()


## True if a living player stands within 30 m of her (she is not sent backstage in front of them).
func _seen_by_players() -> bool:
	for player: Player in Graybox.players(get_tree()):
		if _flat_gap(player.global_position) < 30.0:
			return true
	return false


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - zorka.global_position.x, point.z - zorka.global_position.z).length()
