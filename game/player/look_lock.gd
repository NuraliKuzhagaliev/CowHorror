class_name LookLock
extends Node
## For a few seconds nobody can look away: every peer turns the eyes of its own player to a point and holds them there
## (the cow under her lamp, chapter 1). The mouse pulls against it and loses. The host says where and how long.

const NODE_NAME: String = "LookLock"
## How quickly the view is drawn to the point (share of the way per second) and the longest hold.
const PULL: float = 5.0
const LONGEST: float = 10.0
## The eyes narrow on the point too, when asked for: the narrowest view (degrees) and the time in and out (seconds).
const NARROWEST: float = 20.0
## Whoever sits in a truck is turned further round than they would turn themselves (radians to each side).
const RIDER_LIMIT: float = 2.95
const NARROW_IN: float = 1.4
const NARROW_OUT: float = 0.5

var _point: Vector3 = Vector3.INF
var _left: float = 0.0
var _view: float = 0.0
var _narrowed: float = 0.0


static func create(level: Node) -> LookLock:
	var made: LookLock = LookLock.new()
	made.name = NODE_NAME
	level.add_child(made)
	return made


func is_on() -> bool:
	return _left > 0.0


## Host: every living player looks at `point` for `seconds`; the view narrows to `view` degrees meanwhile (0: it does not).
func hold_on(point: Vector3, seconds: float, view: float = 0.0) -> void:
	if multiplayer.is_server():
		_apply_hold.rpc(point, seconds, view)


## This peer alone: the own player's eyes go to `point` (somebody has found something small to read).
func hold_own(point: Vector3, seconds: float, view: float = 0.0) -> void:
	_apply_hold(point, seconds, view)


@rpc("authority", "call_local", "reliable")
func _apply_hold(point: Vector3, seconds: float, view: float = 0.0) -> void:
	if point.is_finite() and is_finite(seconds) and is_finite(view):
		_point = point
		_view = maxf(view, NARROWEST) if view > 0.0 else 0.0
		_left = clampf(seconds, 0.0, LONGEST)


func _process(delta: float) -> void:
	if _left <= 0.0 and _narrowed <= 0.0:
		return
	_left -= delta
	var before: float = _narrowed
	var narrows: bool = _view > 0.0 and _left > 0.0
	_narrowed = move_toward(_narrowed, 1.0 if narrows else 0.0, delta / (NARROW_IN if narrows else NARROW_OUT))
	for player: Player in Graybox.players(get_tree()):
		if not player.is_multiplayer_authority():
			continue
		if _left > 0.0:
			_turn(player, clampf(delta * PULL, 0.0, 1.0))
		if _narrowed > 0.0:
			player.fov_override = lerpf(Settings.field_of_view, minf(_view, Settings.field_of_view), smoothstep(0.0, 1.0, _narrowed))
		elif before > 0.0:
			player.fov_override = 0.0


## The level goes while the eyes are narrowed: the player stays, with their own view.
func _exit_tree() -> void:
	if _narrowed <= 0.0:
		return
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.fov_override = 0.0


## Through the player's own `look`, so that a rider's and a carried player's limits hold as with the mouse.
func _turn(player: Player, share: float) -> void:
	var view: Transform3D = player.view_transform()
	var to: Vector3 = _point - view.origin
	var ahead: Vector3 = -view.basis.z
	var yaw: float = wrapf(PathWalker.yaw_of(to) - PathWalker.yaw_of(ahead), -PI, PI)
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	player.turn_view(yaw * share, (pitch - player.get_pitch()) * share, RIDER_LIMIT)
