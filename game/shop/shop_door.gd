class_name ShopDoor
extends Node
## The glass door of the petrol station's shop with the OPEN / CLOSED plate on it (map set v15). It gives way by itself
## to whoever walks up to it, away from them, and falls shut behind the last one; E works it like any door. While it is
## locked (the cashier stands in it) nobody gets through. The plate swings after every move. The host opens and shuts it.

const LEAF: String = "azs_door_shop"
const SIGN: String = "azs_door_sign"
## Somebody this near its middle opens it; it shuts when nobody is this near any more (metres).
const OPENS_AT: float = 1.5
const STAYS_TO: float = 2.0
const HEIGHT: float = 2.0
## The little bell over the door.
const BELL_UP: float = 2.1
## The plate: how far it swings after a move (after a slam), and how it dies down.
const SWING: float = 0.5
const SWING_SLAM: float = 1.0

var door: Door
## Host: whom it does not give way to by itself just now (func(player: Player) -> bool): they read what hangs on it.
var stays_shut_for: Callable

var _plate: Node3D
var _plate_from: Vector3
var _swing: float = 0.0
var _clock: float = 0.0
var _was_open: bool = false
var _is_near: bool = false
var _middle: Vector3


## Hangs the map's leaf in `station` as a working door named "DoorShop", its plate on it.
static func create(station: Node3D) -> ShopDoor:
	var made: ShopDoor = ShopDoor.new()
	made.name = "ShopDoor"
	var plate: Node3D = station.find_child(SIGN, true, false) as Node3D
	var at: Transform3D = plate.transform
	plate.get_parent().remove_child(plate)
	plate.owner = null
	made.door = MapDoors.hang(station, LEAF, "DoorShop")
	made.door.breakable_by_monsters = false
	var panel: Node3D = made.door.get_node(^"Panel") as Node3D
	panel.add_child(plate)
	plate.transform = Transform3D(Basis.IDENTITY, -panel.position) * at
	made._plate = plate
	made._plate_from = plate.rotation
	made._middle = Vector3(panel.position.x, 0.0, 0.0)
	station.add_child(made)
	return made


## The plate OPEN on the leaf: what hangs beside it goes along with the door.
func plate() -> Node3D:
	return _plate


func _ready() -> void:
	_middle = door.to_global(_middle)


func _process(delta: float) -> void:
	_clock += delta
	if door.is_open != _was_open:
		_was_open = door.is_open
		_swing = SWING_SLAM if door.is_locked else SWING
		if door.is_open:
			WorldSfx.play_at(self, "shop_bell", _middle + Vector3.UP * BELL_UP, -6.0, 1.0, 20.0)
	if _swing <= 0.002:
		return
	_swing = maxf(0.0, _swing - delta * (0.12 + _swing * 0.45))
	_plate.rotation = _plate_from + Vector3(sin(_clock * 7.0) * 0.5 * _swing, 0.0, sin(_clock * 5.3) * 0.22 * _swing)


## Host: opens for whoever has just come near, shuts behind the last one.
func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or door.is_locked:
		_is_near = false
		return
	var who: Vector3 = _who_is_near(STAYS_TO if _is_near else OPENS_AT)
	var near: bool = who.is_finite()
	if near == _is_near:
		return
	_is_near = near
	door.swing(near, who if near else _middle)


func _who_is_near(reach: float) -> Vector3:
	for player: Player in Graybox.players(get_tree()):
		if player.vehicle == null and _is_within(player.global_position, reach) and not (stays_shut_for.is_valid() and stays_shut_for.call(player)):
			return player.global_position
	for node: Node in get_tree().get_nodes_in_group(RoadFriend.GROUP):
		if not (node as RoadFriend).is_riding and _is_within((node as RoadFriend).global_position, reach):
			return (node as RoadFriend).global_position
	return Vector3.INF


func _is_within(at: Vector3, reach: float) -> bool:
	return absf(at.y - _middle.y) < HEIGHT and Vector2(at.x - _middle.x, at.z - _middle.z).length() < reach
