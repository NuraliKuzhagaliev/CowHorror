class_name DreamFriends
extends Node3D
## The friends who walk ahead at the start of a dream: as many as were in the company, Arman first. They are faster than
## the sleeper and hurry when caught up with, part ways, and are gone only while nobody looks. Who comes to where they
## were finds no one: `realized`.

signal realized
## The lamps must go out: one of them is still in sight at the end of the way.
signal blink_wanted

const WAIT_FOR_SLEEPER: float = 5.0
const KEEP_AHEAD: float = 9.0
const IN_SIGHT_TOO_LONG: float = 6.0
const SMALL_HOURS: float = 14.0

var world: DreamWorld
var is_over: bool = false

var _walkers: Array[Walker] = []
var _gone_for: float = 0.0


class Walker:
	extends RefCounted
	var figure: DreamFigure
	var route: DreamRoute
	var leg: int = 1
	var delay: float = 0.0
	var waited: float = 0.0
	var is_gone: bool = false


static func create(in_world: DreamWorld, characters: Array[int]) -> DreamFriends:
	var friends: DreamFriends = DreamFriends.new()
	friends.name = "Friends"
	friends.world = in_world
	var routes: Array[DreamRoute] = in_world.scenery.routes.duplicate()
	# The fourth follows the second, a little later.
	routes.append(routes[1].followed(1.3, Vector3(0.5, 0.0, 1.2)))
	for index: int in mini(characters.size(), routes.size()):
		var walker: Walker = Walker.new()
		walker.figure = DreamFigure.friend(characters[index])
		walker.route = routes[index]
		walker.delay = routes[index].delay
		walker.figure.position = routes[index].points[0]
		friends.add_child(walker.figure)
		friends._walkers.append(walker)
	return friends


func count_in_sight() -> int:
	return _walkers.filter(func(one: Walker) -> bool: return not one.is_gone).size()


func _physics_process(delta: float) -> void:
	if is_over or world.walker == null:
		return
	var sleeper: Vector3 = world.walker.position
	if count_in_sight() == 0:
		_gone_for += delta
		var near: bool = _flat(sleeper - world.scenery.realize_at) < world.scenery.realize_radius
		if near or sleeper.z < world.scenery.realize_at.z - 1.0 or _gone_for > SMALL_HOURS:
			finish()
		return
	for walker: Walker in _walkers:
		if not walker.is_gone:
			_walk(walker, sleeper, delta)


## They are gone and the sleeper knows.
func finish() -> void:
	if is_over:
		return
	is_over = true
	for walker: Walker in _walkers:
		_vanish(walker)
	realized.emit()


static func _vanish(walker: Walker) -> void:
	walker.is_gone = true
	walker.figure.visible = false


func _walk(walker: Walker, sleeper: Vector3, delta: float) -> void:
	var gap: float = _flat(walker.figure.position - sleeper)
	if walker.delay > 0.0 and gap > WAIT_FOR_SLEEPER:
		walker.delay -= delta
		walker.figure.pace(0.0)
		walker.figure.face(walker.route.points[1] - walker.figure.position, delta * 4.0)
		return
	walker.delay = 0.0
	var last: bool = walker.leg >= walker.route.points.size()
	var goal: Vector3 = walker.route.points[mini(walker.leg, walker.route.points.size() - 1)]
	if last and walker.route.behind_radius > 0.0:
		goal = far_side(walker.route, walker.figure.position, sleeper)
	var to: Vector3 = (goal - walker.figure.position) * Vector3(1.0, 0.0, 1.0)
	var speed: float = walker.route.speed + clampf((KEEP_AHEAD - gap) * 0.55, 0.0, 3.0)
	if to.length() > 0.25:
		walker.figure.position += to.normalized() * minf(speed * delta, to.length())
		walker.figure.face(to, delta * 8.0)
		walker.figure.pace(speed)
	elif not last:
		walker.leg += 1
	else:
		walker.waited += delta
		walker.figure.pace(0.0)
	if _is_lost(walker, last):
		_vanish(walker)


func _is_lost(walker: Walker, last: bool) -> bool:
	if walker.route.into_corn:
		return last
	if walker.leg >= walker.route.points.size() - 1 and not world.sees(walker.figure.position):
		return true
	if walker.waited > IN_SIGHT_TOO_LONG:
		blink_wanted.emit()
		return true
	return false


## Round the pillar or the trunk to the side the sleeper does not see, never through it.
static func far_side(route: DreamRoute, at: Vector3, sleeper: Vector3) -> Vector3:
	var away: Vector3 = (route.behind - sleeper) * Vector3(1.0, 0.0, 1.0)
	var now: Vector3 = (at - route.behind) * Vector3(1.0, 0.0, 1.0)
	if away.length() < 0.01 or now.length() < 0.01:
		return at
	var angle: float = now.signed_angle_to(away, Vector3.UP)
	if absf(angle) > 0.5:
		return route.behind + now.normalized().rotated(Vector3.UP, clampf(angle, -0.5, 0.5)) * route.behind_radius
	return route.behind + away.normalized() * route.behind_radius


static func _flat(way: Vector3) -> float:
	return Vector2(way.x, way.z).length()
