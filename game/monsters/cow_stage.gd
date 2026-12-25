class_name CowStage
extends RefCounted
## Entrances and exits of the story's cow (docs/COW_VOICE.md), on the host. She comes into the world only where nobody
## sees her (`CowSight`) and leaves it the same way. When the place she is wanted at is in somebody's view she starts out
## of sight and walks there; when she must go and is looked at she walks off until nothing of her is seen.
## A place change is an exit and an entrance. Only behind a black screen (`cut`, `cut_to`) is she simply moved.

enum Phase { GONE, WAITING, COMING, SHOWN, LEAVING }

const WALK: float = 4.0
const RUN: float = 13.0
## Unseen for so long (seconds) she is gone: the views of the other peers come a moment late.
const GONE_AFTER: float = 0.4
## She never comes into the world nearer than this to a player, seen or not.
const MIN_GAP: float = 9.0
const ENTRY_RADII: Array[float] = [14.0, 24.0, 38.0, 55.0, 80.0]
const EXIT_RADII: Array[float] = [12.0, 22.0, 36.0, 55.0, 85.0, 130.0]
const DIRECTIONS: int = 16
const THINK_EVERY: float = 0.25
const ARRIVED: float = 1.2
## A player this near makes her run off instead of walking.
const HURRY_FROM: float = 25.0
const STUCK_AFTER: float = 1.5
const STUCK_METRES: float = 0.8
const STEEPEST: float = 0.8
const PATH_STEP: float = 1.5
const TURN: float = 2.0

var phase: Phase = Phase.GONE
var cow: N1Zorka
## What hides her without being solid: Callable(eye, point) -> bool.
var cover: Callable = Callable()

## Callable(shown, at, yaw): shows her, or hides her, on every peer.
var _apply: Callable
var _has_wish: bool = false
var _at: Vector3
var _gaze: Vector3
var _speed: float = WALK
var _exit: Vector3 = Vector3.INF
var _think_in: float = 0.0
var _unseen: float = 0.0
var _stuck_for: float = 0.0
var _stuck_at: Vector3


func _init(the_cow: N1Zorka, apply: Callable) -> void:
	cow = the_cow
	cow.can_vault = true
	_apply = apply


## She is wanted at `at`, facing `gaze`. Walks (or runs) in when the place is watched.
func appear(at: Vector3, gaze: Vector3, speed: float = WALK) -> void:
	_has_wish = true
	_at = at
	_gaze = gaze
	_speed = speed
	_think_in = 0.0
	if is_there():
		_begin_leaving()
	else:
		phase = Phase.WAITING


## She goes: at once when nobody sees her, else on her own legs.
func leave() -> void:
	_has_wish = false
	if is_there():
		_begin_leaving()
	else:
		phase = Phase.GONE


## Behind a black screen: gone.
func cut() -> void:
	_has_wish = false
	_vanish()


## Behind a black screen: there.
func cut_to(at: Vector3, gaze: Vector3) -> void:
	_has_wish = false
	_at = at
	_gaze = gaze
	_put(at, gaze)
	phase = Phase.SHOWN


## The story moves her itself from here on (a charge). She must be there.
func let_go() -> void:
	_has_wish = false
	cow.is_calm = false
	_gaze = Vector3.INF
	phase = Phase.SHOWN


## Gone at once, wherever she is: the story's own effect (a flicker) has shown it. A wish to be somewhere stays.
func vanish() -> void:
	_vanish()


func is_there() -> bool:
	return phase in [Phase.COMING, Phase.SHOWN, Phase.LEAVING]


func tick(delta: float, team: Array[Player]) -> void:
	_think_in -= delta
	match phase:
		Phase.WAITING:
			if _think_in <= 0.0:
				_think_in = THINK_EVERY
				_enter(team)
		Phase.COMING:
			_come(delta)
		Phase.SHOWN:
			if _gaze.is_finite():
				cow.rotation.y = rotate_toward(cow.rotation.y, yaw_to(cow.global_position, _gaze), TURN * delta)
		Phase.LEAVING:
			_go(delta, team)


static func yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


func is_watched(team: Array[Player], at: Vector3) -> bool:
	return CowSight.is_watched(team, at, cover, [cow.get_rid()], cow.leg_length * ZorkaLegGrowth.ROOT_HEIGHT)


# ---- coming -------------------------------------------------------------------------------------------

func _enter(team: Array[Player]) -> void:
	if not is_watched(team, _at) and _gap(team, _at) >= MIN_GAP:
		_put(_at, _gaze)
		phase = Phase.SHOWN
		return
	var from: Vector3 = find_unseen(team, _at, ENTRY_RADII, true)
	if from.is_finite():
		_put(from, _at)
		_stuck_for = 0.0
		_stuck_at = from
		cow.is_calm = _speed <= WALK
		phase = Phase.COMING


func _come(delta: float) -> void:
	cow.drive_to(_at, _speed)
	var left: Vector3 = (_at - cow.global_position) * Vector3(1.0, 0.0, 1.0)
	# Something is in the way: where she stands is as good.
	if left.length() <= ARRIVED or _is_stuck(delta):
		cow.hold()
		phase = Phase.SHOWN
		_has_wish = false


# ---- going --------------------------------------------------------------------------------------------

func _begin_leaving() -> void:
	if phase != Phase.LEAVING:
		_unseen = 0.0
		_exit = Vector3.INF
		_think_in = 0.0
		_stuck_for = 0.0
		_stuck_at = cow.global_position
	cow.is_calm = true
	phase = Phase.LEAVING


func _go(delta: float, team: Array[Player]) -> void:
	_unseen = 0.0 if is_watched(team, cow.global_position) else _unseen + delta
	if _unseen >= GONE_AFTER:
		_vanish()
		return
	var stuck: bool = _is_stuck(delta)
	var arrived: bool = _exit.is_finite() and (_exit - cow.global_position).length() < ARRIVED + 1.0
	if _think_in <= 0.0 and (stuck or arrived or not _exit.is_finite()):
		_think_in = THINK_EVERY
		_exit = find_unseen(team, cow.global_position, EXIT_RADII, true)
		if stuck or not _exit.is_finite():
			_exit = _away_from(team)
	if _exit.is_finite():
		cow.drive_to(_exit, RUN if _gap(team, cow.global_position) < HURRY_FROM else WALK)


## Nowhere near is out of sight: away from them, into the dark (a little to the side when that way is barred).
func _away_from(team: Array[Player]) -> Vector3:
	var nearest: Player = null
	for player: Player in team:
		if nearest == null or player.global_position.distance_to(cow.global_position) < nearest.global_position.distance_to(cow.global_position):
			nearest = player
	if nearest == null:
		return Vector3.INF
	var away: Vector3 = ((cow.global_position - nearest.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
	return cow.global_position + away.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 40.0


func _vanish() -> void:
	cow.hold()
	cow._vault_time = -1.0
	cow.is_calm = false
	_apply.call(false, cow.global_position, cow.rotation.y)
	# Her own body again, now that nobody sees the change.
	cow.set_combat(false, false)
	phase = Phase.WAITING if _has_wish else Phase.GONE
	_think_in = 0.0


func _put(at: Vector3, gaze: Vector3) -> void:
	var yaw: float = yaw_to(at, gaze)
	var stand: Vector3 = at + Vector3.UP * 0.15
	cow.place(stand, yaw)
	_apply.call(true, stand, yaw)


func _is_stuck(delta: float) -> bool:
	_stuck_for += delta
	if _stuck_for < STUCK_AFTER:
		return false
	_stuck_for = 0.0
	var moved: float = cow.global_position.distance_to(_stuck_at)
	_stuck_at = cow.global_position
	return moved < STUCK_METRES


# ---- places -------------------------------------------------------------------------------------------

## The nearest place round `around` where nobody sees her and no player is near; INF when there is none. With `by_foot`
## there must be a way between the two that she can walk in a straight line.
func find_unseen(team: Array[Player], around: Vector3, radii: Array[float], by_foot: bool) -> Vector3:
	for radius: float in radii:
		for index: int in DIRECTIONS:
			var at: Vector3 = ground_at(around + Vector3.FORWARD.rotated(Vector3.UP, TAU * index / DIRECTIONS) * radius)
			if not at.is_finite() or _gap(team, at) < MIN_GAP or is_watched(team, at):
				continue
			if not by_foot or is_walkable(around, at):
				return at
	return Vector3.INF


## The ground under (or a little over) a point, INF where there is none or it is a wall.
func ground_at(point: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * 25.0, point + Vector3.DOWN * 25.0, 1)
	ray.exclude = [cow.get_rid()]
	var hit: Dictionary = cow.get_world_3d().direct_space_state.intersect_ray(ray)
	return Vector3.INF if hit.is_empty() or (hit["normal"] as Vector3).y < 0.75 else hit["position"] as Vector3


## Open ground without a step or a wall between two points.
func is_walkable(from: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = cow.get_world_3d().direct_space_state
	var flat: Vector3 = (to - from) * Vector3(1.0, 0.0, 1.0)
	var steps: int = maxi(ceili(flat.length() / PATH_STEP), 1)
	var last: Vector3 = ground_at(from)
	for step: int in range(1, steps + 1):
		var here: Vector3 = ground_at(from + flat * (float(step) / steps))
		if not here.is_finite() or not last.is_finite() or absf(here.y - last.y) > STEEPEST * flat.length() / steps:
			return false
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(last + Vector3.UP * 1.0, here + Vector3.UP * 1.0, 1)
		ray.exclude = [cow.get_rid()]
		if not space.intersect_ray(ray).is_empty():
			return false
		last = here
	return true


func _gap(team: Array[Player], at: Vector3) -> float:
	var nearest: float = INF
	for player: Player in team:
		nearest = minf(nearest, player.global_position.distance_to(at))
	return nearest
