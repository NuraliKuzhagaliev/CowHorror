class_name LookLock
extends Node
## For a few seconds nobody can look away: every peer turns the eyes of its own player to a point and holds them there
## (the cow under her lamp, chapter 1). The mouse pulls against it and loses. The host says where and how long.

const NODE_NAME: String = "LookLock"
## How quickly the view is drawn to the point (share of the way per second) and the longest hold.
const PULL: float = 5.0
const LONGEST: float = 10.0

var _point: Vector3 = Vector3.INF
var _left: float = 0.0


static func create(level: Node) -> LookLock:
	var made: LookLock = LookLock.new()
	made.name = NODE_NAME
	level.add_child(made)
	return made


func is_on() -> bool:
	return _left > 0.0


## Host: every living player looks at `point` for `seconds`.
func hold_on(point: Vector3, seconds: float) -> void:
	if multiplayer.is_server():
		_apply_hold.rpc(point, seconds)


@rpc("authority", "call_local", "reliable")
func _apply_hold(point: Vector3, seconds: float) -> void:
	if point.is_finite() and is_finite(seconds):
		_point = point
		_left = clampf(seconds, 0.0, LONGEST)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			_turn(player, clampf(delta * PULL, 0.0, 1.0))


## Through the player's own `look`, so that a rider's and a carried player's limits hold as with the mouse.
func _turn(player: Player, share: float) -> void:
	var view: Transform3D = player.view_transform()
	var to: Vector3 = _point - view.origin
	var ahead: Vector3 = -view.basis.z
	var yaw: float = wrapf(PathWalker.yaw_of(to) - PathWalker.yaw_of(ahead), -PI, PI)
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	player.turn_view(yaw * share, (pitch - player.get_pitch()) * share)
