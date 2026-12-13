class_name Ch3Zorka
extends Zorka
## Zorka in chapter 3. She is the normal cow (`Zorka`) with a script on top: she can stand
## still, run the bike chase on a rubber band along a path, walk the canal lesson route, and walk
## to the barn doors. Outside those modes the normal brain runs (sight, noise, charge). She does not
## teleport in view, never checks hiding spots here, and cannot see a crouching player in tall plants.

enum Mode { AI, HOLD, RUBBER, ROUTE, SLAMMING }

## The rubber-band chase reached the end of its path.
signal chase_arrived
signal route_finished
signal slam_point_reached
## She came out of a charge (the first sidestep or hit).
signal charge_finished

const LOOKAHEAD: float = 3.0
const RUBBER_TURN: float = 6.0
const ARRIVE_DISTANCE: float = 0.6
const WAYPOINT_DISTANCE: float = 1.5
const SLAM_WALK_SPEED: float = 4.0
const UNSEEN_DISTANCE: float = 30.0

var mode: Mode = Mode.AI
var rubber: ChaseRubber = Ch3Rules.make_rubber()
## Hunts a player from anywhere without needing to see them (the barn run, a scripted charge).
var knows_target: bool = false

var _path: PackedVector3Array = PackedVector3Array()
var _stop_at: float = 0.0
var _route: Array[Dictionary] = []
var _route_index: int = 0
var _route_wait: float = 0.0
var _route_stuck: float = 0.0
var _route_stuck_at: Vector3 = Vector3.ZERO
var _slam_goal: Vector3 = Vector3.ZERO
## For tests and the playthrough: how fast she chased the last tick, and the gap she saw.
var last_speed: float = 0.0
var last_gap: float = 0.0


func _ready() -> void:
	checks_enabled = false
	saves_in_checkpoint = false
	super._ready()


# ---- scripts the chapter starts ---------------------------------------------------------

## Stand still here, facing this yaw, listening to nothing.
func hold_at(at: Vector3, yaw: float) -> void:
	mode = Mode.HOLD
	global_position = at
	rotation.y = yaw
	velocity = Vector3.ZERO
	_target_pose = global_transform
	_enter(State.PATROL, 0.0)
	reset_physics_interpolation()


## Lowers her head and bellows (the telegraph). She keeps standing.
func bellow() -> void:
	_enter(State.WINDUP, 1.5)


## Runs `path` behind the riders and stops `stop_at` metres along it.
func start_rubber_chase(path: PackedVector3Array, stop_at: float) -> void:
	mode = Mode.RUBBER
	_path = path
	_stop_at = stop_at
	_enter(State.CHASE, 0.0)


## Walks a list of {at, speed, wait} waypoints; any sight or noise gives her back to the brain.
func start_route(route: Array[Dictionary]) -> void:
	mode = Mode.ROUTE
	_route = route
	_route_index = 0
	_route_wait = 0.0
	_route_stuck = 0.0
	_route_stuck_at = global_position
	_enter(State.PATROL, 0.0)


func start_slam_walk(goal: Vector3) -> void:
	mode = Mode.SLAMMING
	_slam_goal = goal
	_enter(State.PATROL, 0.0)


## Back to the normal brain, patrolling.
func release_to_ai() -> void:
	mode = Mode.AI
	knows_target = false
	_enter(State.PATROL, 0.0)


## Hunts this player now (the barn run). She must be placed out of sight first.
func hunt(target_peer: int) -> void:
	mode = Mode.AI
	knows_target = true
	selector.current = target_peer
	var target: Player = _player_of(target_peer)
	if target != null:
		_last_known = target.global_position
	_enter(State.CHASE, 0.0)


## Put her somewhere, with the physics reset (a level start or a checkpoint reload).
func place(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation.y = yaw
	velocity = Vector3.ZERO
	_target_pose = global_transform
	visible = true
	collision_layer = 1 << 3
	reset_physics_interpolation()


## True when nobody could see this point: far from everyone, or something solid in between.
func is_unseen_from(point: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		if player.global_position.distance_to(point) < UNSEEN_DISTANCE:
			return false
	return true


# ---- senses --------------------------------------------------------------------------------

func _update_sight(candidates: Array[Dictionary], delta: float) -> void:
	if mode in [Mode.HOLD, Mode.RUBBER, Mode.SLAMMING]:
		sight_meter = 0.0
		return
	super._update_sight(candidates, delta)


func _on_noise(at: Vector3, radius: float, kind: int, source_peer: int) -> void:
	if mode in [Mode.HOLD, Mode.RUBBER, Mode.SLAMMING]:
		return
	super._on_noise(at, radius, kind, source_peer)


## A scripted sequence is exempt from the Director's peak rule (docs/GDD.md 9.5).
func go_backstage(seconds: float) -> void:
	if mode != Mode.AI:
		return
	super.go_backstage(seconds)


func _enter(next: State, seconds: float) -> void:
	var before: State = state
	super._enter(next, seconds)
	if before == State.CHARGE and next == State.RECOVER:
		charge_finished.emit()


# ---- the brain ------------------------------------------------------------------------------

func _think(candidates: Array[Dictionary], delta: float) -> void:
	match mode:
		Mode.HOLD:
			_hold()
		Mode.RUBBER:
			_rubber(candidates, delta)
		Mode.ROUTE:
			_walk_route(delta)
		Mode.SLAMMING:
			_walk_to_slam(delta)
		_:
			super._think(candidates, delta)


func _chase(candidates: Array[Dictionary], delta: float) -> void:
	if knows_target:
		var target: Player = _player_of(selector.current)
		if target == null or target.is_dead:
			target = _nearest_living()
			if target != null:
				selector.current = target.get_multiplayer_authority()
		if target != null:
			_last_known = target.global_position
			_lost_for = 0.0
	super._chase(candidates, delta)


func _hold() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _rubber(candidates: Array[Dictionary], delta: float) -> void:
	if state in [State.STUNNED, State.FLEE]:
		# The flare: the normal brain counts the stun and the flight, then she resumes.
		super._think(candidates, delta)
		return
	if state != State.CHASE:
		_enter(State.CHASE, 0.0)
	velocity.x = 0.0
	velocity.z = 0.0
	var riders: Array[Player] = _living()
	var here: float = Ch3Layout.progress(_path, global_position)
	if here >= _stop_at - ARRIVE_DISTANCE:
		mode = Mode.HOLD
		chase_arrived.emit()
		return
	if riders.is_empty():
		return
	var target: Player = _rearmost(riders)
	last_gap = Ch3Layout.progress(_path, target.global_position) - here
	last_speed = Ch3Rules.pursuit_speed(rubber, _speed_of(target), last_gap)
	var goal: Vector3 = Ch3Layout.point_at(_path, minf(here + LOOKAHEAD, _stop_at))
	var direction: Vector3 = (goal - global_position) * Vector3(1.0, 0.0, 1.0)
	if direction.length() > 0.05:
		_face(direction.normalized(), delta, RUBBER_TURN)
		velocity.x = direction.normalized().x * last_speed
		velocity.z = direction.normalized().z * last_speed
	for rider: Player in riders:
		if _can_reach(rider):
			_catch(rider)
			_enter(State.CHASE, 0.0)
			return


func _walk_route(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	# Seeing or hearing somebody (any state but quiet walking) ends the lesson: the brain takes over.
	if state != State.PATROL:
		mode = Mode.AI
		return
	if _route_index >= _route.size():
		mode = Mode.AI
		_enter(State.PATROL, 0.0)
		route_finished.emit()
		return
	if _route_wait > 0.0:
		_route_wait -= delta
		return
	var step: Dictionary = _route[_route_index]
	var goal: Vector3 = step["at"]
	if _flat_distance(goal) <= WAYPOINT_DISTANCE or _route_is_stuck(delta):
		_route_wait = float(step["wait"])
		_route_index += 1
		return
	var direction: Vector3 = (goal - global_position) * Vector3(1.0, 0.0, 1.0)
	_face(direction.normalized(), delta, TURN_RATE * 2.0)
	var forward: Vector3 = -global_basis.z
	velocity.x = forward.x * float(step["speed"])
	velocity.z = forward.z * float(step["speed"])


func _walk_to_slam(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	var direction: Vector3 = (_slam_goal - global_position) * Vector3(1.0, 0.0, 1.0)
	if direction.length() <= ARRIVE_DISTANCE:
		mode = Mode.HOLD
		slam_point_reached.emit()
		return
	_face(direction.normalized(), delta, RUBBER_TURN)
	velocity.x = direction.normalized().x * SLAM_WALK_SPEED
	velocity.z = direction.normalized().z * SLAM_WALK_SPEED


## A waypoint she cannot reach (stuck for 3 s) is skipped.
func _route_is_stuck(delta: float) -> bool:
	_route_stuck += delta
	if _route_stuck < STUCK_SECONDS:
		return false
	var moved: float = global_position.distance_to(_route_stuck_at)
	_route_stuck = 0.0
	_route_stuck_at = global_position
	return moved < STUCK_DISTANCE


# ---- helpers ----------------------------------------------------------------------------------

func _living() -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead:
			list.append(player)
	return list


## The rider nearest to her on the path: the one she can catch first.
func _rearmost(riders: Array[Player]) -> Player:
	var best: Player = riders[0]
	var best_progress: float = INF
	for rider: Player in riders:
		var value: float = Ch3Layout.progress(_path, rider.global_position)
		if value < best_progress:
			best_progress = value
			best = rider
	return best


func _speed_of(player: Player) -> float:
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	return absf(ride.speed) if ride != null else player.walk_speed


func _nearest_living() -> Player:
	var best: Player
	var best_gap: float = INF
	for player: Player in _living():
		var gap: float = _flat_distance(player.global_position)
		if gap < best_gap:
			best_gap = gap
			best = player
	return best
