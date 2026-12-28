class_name ArrivalChase
extends RefCounted
## The way in through the corn at the start of chapter 2 (docs/story/SCRIPT_2026-12-22.md, "Arrival"): the chase of the
## steppe goes on. The cow is behind the last of the team, never nearer than some metres; at the fence she stops as if at a
## wall and listens; a man whistles near by, once, and she goes off into the corn; two seconds later her bell rings behind them. Whoever dawdles on the way so that she has to wait
## is hers after a while and a warning (the owner's change 8 of 2026-12-23); whoever is at the gap already is the business
## of `FarmGapRule`. Host only, ticked by `FarmsteadStory`.

## Her bell, from the corn behind them.
signal rang(at: Vector3)

enum State { WAIT, CHASE, STAND, LEAVING, DONE }

const PATH: Array[String] = ["path_cow_arrive_01", "path_cow_arrive_02", "path_cow_arrive_03", "path_cow_arrive_04", "path_cow_arrive_05", "trigger_cow_stop_fence"]
## She stands so far behind the last one at the start, and comes on when the first has gone this far or after so long.
const BEHIND: float = 17.0
## The invisible walls behind the start end the map for players; she comes out of the steppe through them.
const EDGES: Array[String] = ["env_farm_bounds", "Walls"]
## The last stretch before the fence is hers: she is not here before the last of them has come so far (z).
const FIELD_ENDS: float = 112.0
const SETS_OUT_AFTER: float = 9.0
const MOVED: float = 4.0
## She closes up at a run to this distance; nearer than that she only creeps, and this near she waits.
const KEEPS: float = 13.0
const NEAREST: float = 9.0
const CREEP: float = 1.4
## She waits behind somebody who does not go on (all in all, so long): then she roars, and then she runs. A walker is at
## the fence in 25 seconds, a rider in 15.
const WARNS_AFTER: float = 14.0
const TAKES_AFTER: float = 20.0
const WARNING: String = "FR_CLOSE"
const ARRIVED: float = 2.0
## At the fence: she stands high over the light and listens. So long after, on the other side of the fence, the farmer's
## tune; she goes, and the bell rings so long after.
const WHISTLE_AFTER: float = 1.6
const STANDS: float = 4.6
const BELL_AFTER: float = 2.0
const ROAR_EVERY: float = 7.0

var state: State = State.WAIT
## The ride through the field: her claws, and the whistle, on every peer.
var ride: FieldRide

var _hunters: FarmHunters
var _points: Array[Vector3] = []
var _next: int = 0
var _clock: float = 0.0
var _roar_in: float = 2.0
var _start: float = 0.0
var _is_placed: bool = false
var _has_long_legs: bool = false
## Seconds she had to wait so far, and whether she has said so.
var _held_up: float = 0.0
var _warned: bool = false
var _is_whistled: bool = false


func _init(hunters: FarmHunters, farm: Node3D) -> void:
	_hunters = hunters
	for mark: String in PATH:
		_points.append(SteppeKit.marker(farm, mark))


## The level begins (again). `is_over`: a checkpoint from after the arrival.
func restart(is_over: bool) -> void:
	state = State.DONE if is_over else State.WAIT
	_clock = 0.0
	_next = 0
	_roar_in = 2.0
	_is_placed = false
	_held_up = 0.0
	_warned = false
	_is_whistled = false
	_on_long_legs(false)


## Host: she comes out of the field behind them, on her long legs already (`FieldRide`): the chase goes on as she runs.
func take_over() -> void:
	_is_placed = true
	_has_long_legs = true
	_let_through()
	_enter(State.CHASE)


func tick(delta: float, team: Array[Player]) -> void:
	if _has_long_legs and state in [State.LEAVING, State.DONE] and not _hunters.cow.visible:
		_on_long_legs(false)
	if state == State.DONE:
		return
	if _hunters.is_hunting():
		# The minute at the gap is over: she is the rule's now.
		state = State.DONE
		return
	var behind: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead and not FarmFence.is_inside(player.global_position))
	_clock += delta
	match state:
		State.WAIT:
			_wait(team, behind)
		State.CHASE:
			_chase(delta, behind)
		State.STAND:
			if not _is_whistled and _clock >= WHISTLE_AFTER:
				_is_whistled = true
				if ride != null:
					ride.whistle_near()
			if _clock >= STANDS:
				_go_off()
		State.LEAVING:
			if _clock >= BELL_AFTER:
				state = State.DONE
				rang.emit(_points[_points.size() - 1] + Vector3(7.0, 1.0, 8.0))


func _wait(team: Array[Player], behind: Array[Player]) -> void:
	if behind.is_empty():
		# Nobody is left outside to run after: she must not stand on the track for ever.
		if _is_placed:
			_hunters.stage.cut()
		state = State.DONE
		return
	if not _is_placed:
		if _last_z(behind) > FIELD_ENDS:
			return
		_clock = 0.0
		_start = _last_z(team)
		_is_placed = _place(behind)
		return
	var first: float = behind.reduce(func(least: float, player: Player) -> float: return minf(least, player.global_position.z), INF)
	if _clock >= SETS_OUT_AFTER or _start - first > MOVED:
		_hunters.stage.let_go()
		_hunters.cow.voice.speak(&"cow_roar")
		_enter(State.CHASE)


## Behind the screen of the loading: on the trampled track, behind the last one.
func _place(behind: Array[Player]) -> bool:
	var last: float = _last_z(behind)
	if last < _points[1].z:
		# Not the start of the level (a test, a restart at the fence): she is not here.
		state = State.DONE
		return true
	var at: Vector3 = _hunters.stage.ground_at(Vector3(_points[0].x, 1.5, last + BEHIND))
	if not at.is_finite():
		return false
	_let_through()
	_hunters.stage.cut_to(at, behind[0].global_position)
	_on_long_legs(true)
	return true


func _let_through() -> void:
	for edge: String in EDGES:
		for body: Node in _hunters.get_parent().find_children(edge, "StaticBody3D", true, false):
			_hunters.cow.add_collision_exception_with(body)


static func _last_z(players: Array[Player]) -> float:
	return players.reduce(func(most: float, player: Player) -> float: return maxf(most, player.global_position.z), -INF)


func _chase(delta: float, outside: Array[Player]) -> void:
	var cow: N1Zorka = _hunters.cow
	# Whoever got up at the start again when she had passed is behind her back: she runs after those before her.
	var behind: Array[Player] = outside.filter(func(player: Player) -> bool: return player.global_position.z < cow.global_position.z + 1.0)
	while _next < _points.size() and cow.global_position.z < _points[_next].z + ARRIVED:
		_next += 1
	if _next >= _points.size() or outside.is_empty():
		cow.hold()
		_enter(State.STAND)
		return
	_roar_in -= delta
	if _roar_in <= 0.0:
		_roar_in = ROAR_EVERY
		cow.voice.speak(&"cow_roar")
	var gap: float = INF
	for player: Player in behind:
		gap = minf(gap, Vector2(player.global_position.x - cow.global_position.x, player.global_position.z - cow.global_position.z).length())
	if gap < NEAREST:
		cow.hold()
		_lose_patience(delta, behind)
	else:
		cow.drive_to(_points[_next], pace(gap))


## Host: she stands behind one who does not go on. A roar and a line, and some seconds later she runs at the nearest one
## who is not at the gap yet.
func _lose_patience(delta: float, behind: Array[Player]) -> void:
	var slow: Array[Player] = behind.filter(func(player: Player) -> bool: return not FarmFence.is_near_gap(player.global_position))
	if slow.is_empty():
		return
	_held_up += delta
	var cow_at: Vector3 = _hunters.cow.global_position
	var nearest: Player = slow.reduce(func(best: Player, player: Player) -> Player:
		return player if player.global_position.distance_to(cow_at) < best.global_position.distance_to(cow_at) else best)
	if not _warned and _held_up >= WARNS_AFTER:
		_warned = true
		_hunters.cow.voice.speak(&"cow_roar")
		nearest.show_message(WARNING)
	elif _held_up >= TAKES_AFTER:
		_hunters.hunt_down(nearest, behind)


## How fast she comes on with the nearest of them so far ahead: she closes up, she does not catch.
static func pace(gap: float) -> float:
	return clampf(remap(gap, KEEPS, KEEPS + 8.0, CREEP, FarmHunters.COW_SPEED), CREEP, FarmHunters.COW_SPEED)


## The same body as on the steppe road: high up on the five metre legs, until she has gone out of everybody's sight, however
## this chase ended (at the gate, over the last one, or with a hunt). After that she is the cow of the farm again.
func _on_long_legs(on: bool) -> void:
	if on == _has_long_legs:
		return
	_has_long_legs = on
	var cow: N1Zorka = _hunters.cow
	if ride != null:
		ride.wear(on)
		return
	if on:
		cow.set_combat(true, false)
		cow.set_leg_length(Zorka.GIANT_LEGS, 0.05)
	else:
		cow.set_leg_length(0.0, 0.05)
		cow.set_combat(false, false)


func _go_off() -> void:
	_hunters.stage.leave()
	_enter(State.LEAVING)


func _enter(next: State) -> void:
	state = next
	_clock = 0.0
