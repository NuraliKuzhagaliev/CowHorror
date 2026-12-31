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
## Narrowed already and asked to narrow otherwise: degrees per second.
const NARROW_RATE: float = 14.0
## A soft pull (`hold_on` with `soft`) turns the head as one turns it oneself: slowly, quickly, slowly. It takes the seconds
## asked for, or longer when there is far to turn (degrees per second at the most, on the average).
const TURN_RATE: float = 150.0
const SOFTEST: float = 3.0
## A soft hold lets go of the eyes over its last seconds.
const LETS_GO: float = 0.5

var _point: Vector3 = Vector3.INF
var _left: float = 0.0
var _view: float = 0.0
var _narrowed: float = 0.0
var _seen_view: float = 0.0
## The soft turn: how long it takes and how much of that is over (seconds); 0: the view is drawn there at once.
var _soft: float = 0.0
var _turned: float = 0.0
var _has_feet: bool = false


static func create(level: Node) -> LookLock:
	var made: LookLock = LookLock.new()
	made.name = NODE_NAME
	level.add_child(made)
	return made


func is_on() -> bool:
	return _left > 0.0


## Host: every living player looks at `point` for `seconds`; the view narrows to `view` degrees meanwhile (0: it does not).
## With `soft` seconds the head is turned there gently and let go gently. With `feet` nobody walks meanwhile: who runs on
## while the head is turned round runs the wrong way.
func hold_on(point: Vector3, seconds: float, view: float = 0.0, soft: float = 0.0, feet: bool = false) -> void:
	if multiplayer.is_server():
		_apply_hold.rpc(point, seconds, view, soft, feet)


## Host: the same for these players only; the others keep their eyes and their feet (what is behind a hill for them is no
## sight).
func hold_those(who: Array[Player], point: Vector3, seconds: float, view: float = 0.0, soft: float = 0.0, feet: bool = false) -> void:
	if not multiplayer.is_server():
		return
	for player: Player in who:
		var peer: int = player.get_multiplayer_authority()
		if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
			_apply_hold.rpc_id(peer, point, seconds, view, soft, feet)


## This peer alone: the own player's eyes go to `point` (somebody has found something small to read).
func hold_own(point: Vector3, seconds: float, view: float = 0.0, soft: float = 0.0) -> void:
	_apply_hold(point, seconds, view, soft)


@rpc("authority", "call_local", "reliable")
func _apply_hold(point: Vector3, seconds: float, view: float = 0.0, soft: float = 0.0, feet: bool = false) -> void:
	if not point.is_finite() or not is_finite(seconds) or not is_finite(view) or not is_finite(soft):
		return
	_point = point
	_view = maxf(view, NARROWEST) if view > 0.0 else 0.0
	if _narrowed <= 0.0:
		_seen_view = _view
	_left = clampf(seconds, 0.0, LONGEST)
	_hold_feet(feet and _left > 0.0)
	_turned = 0.0
	_soft = 0.0
	if soft > 0.0:
		_soft = maxf(clampf(soft, 0.0, SOFTEST), rad_to_deg(_far_to_turn()) / TURN_RATE)


## Every peer lets go of its own player by itself, when its own time is over.
func _hold_feet(on: bool) -> void:
	if on == _has_feet:
		return
	_has_feet = on
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.feet_locked = on


## The angle between the own player's eyes and the point.
func _far_to_turn() -> float:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			var view: Transform3D = player.view_transform()
			var to: Vector3 = _point - view.origin
			return (-view.basis.z).angle_to(to) if to.length() > 0.01 else 0.0
	return 0.0


## How much of the way to the point the view goes in this step.
func _share(delta: float) -> float:
	var pull: float = clampf(delta * PULL, 0.0, 1.0)
	if _soft <= 0.0:
		return pull
	var before: float = 1.0 - smoothstep(0.0, 1.0, _turned / _soft)
	_turned += delta
	if _turned >= _soft:
		return pull * clampf(_left / LETS_GO, 0.0, 1.0)
	return clampf(1.0 - (1.0 - smoothstep(0.0, 1.0, _turned / _soft)) / maxf(before, 0.0001), 0.0, 1.0)


func _process(delta: float) -> void:
	if _left <= 0.0 and _narrowed <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_hold_feet(false)
	var before: float = _narrowed
	var narrows: bool = _view > 0.0 and _left > 0.0
	var share: float = _share(delta) if _left > 0.0 else 0.0
	if narrows:
		_seen_view = move_toward(_seen_view, _view, delta * NARROW_RATE)
	_narrowed = move_toward(_narrowed, 1.0 if narrows else 0.0, delta / (NARROW_IN if narrows else NARROW_OUT))
	for player: Player in Graybox.players(get_tree()):
		if not player.is_multiplayer_authority():
			continue
		if _left > 0.0:
			_turn(player, share)
		if _narrowed > 0.0:
			player.fov_override = lerpf(Settings.field_of_view, minf(_seen_view, Settings.field_of_view), smoothstep(0.0, 1.0, _narrowed))
		elif before > 0.0:
			player.fov_override = 0.0


## The level goes while the eyes are narrowed: the player stays, with their own view.
func _exit_tree() -> void:
	_hold_feet(false)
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
	if player.vehicle != null:
		var sits: float = player.vehicle.global_rotation.y + player.vehicle.seat_yaw(player.seat)
		yaw = way_round(wrapf(PathWalker.yaw_of(ahead) - sits, -PI, PI), yaw)
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	player.turn_view(yaw * share, (pitch - player.get_pitch()) * share, RIDER_LIMIT)


## Nobody turns their head round over their own back: when the short way to a point leads there, a rider goes the long way, past the front.
## `now`: how far the head is turned already; `yaw`: the short way (radians).
static func way_round(now: float, yaw: float) -> float:
	var other: float = yaw - signf(yaw) * TAU
	return other if absf(now + yaw) > RIDER_LIMIT and absf(now + other) <= RIDER_LIMIT else yaw
