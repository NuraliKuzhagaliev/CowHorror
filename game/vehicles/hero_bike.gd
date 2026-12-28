class_name HeroBike
extends Node3D
## The look of a bicycle: the artist's `veh_bike_hero_*` model (five colours, a pump on the frame, tyres that go flat
## and take a patch), turned from his +X to our forward -Z and hung on the nodes the rest of the game knows:
## `Body`, the steering `Front`, `WheelF` and `WheelR`. It moves nothing by itself; the lamp and the bell are ours.

enum Colour { RED, BLUE, GREEN, YELLOW, ARMAN }
## How its tyres are, in the order of a repair: whole, let down, let down with the tape on, pumped up with the tape on.
enum Tyres { WHOLE, FLAT, TAPED, MENDED }

const MODELS: Array[PackedScene] = [
	preload("res://assets/vehicles/models/veh_bike_hero_red.glb"),
	preload("res://assets/vehicles/models/veh_bike_hero_blue.glb"),
	preload("res://assets/vehicles/models/veh_bike_hero_green.glb"),
	preload("res://assets/vehicles/models/veh_bike_hero_yellow.glb"),
	preload("res://assets/vehicles/models/veh_bike_hero_arman.glb"),
]
## His forward is +X, ours is -Z.
const TURN: Basis = Basis(Vector3(0.0, 0.0, -1.0), Vector3.UP, Vector3(1.0, 0.0, 0.0))
## Points of the model in our space (metres), measured from its sockets.
const PIVOT: Vector3 = Vector3(0.0, 0.72, -0.375)
const AXLE_FRONT: Vector3 = Vector3(0.0, 0.344, -0.526)
const AXLE_REAR: Vector3 = Vector3(0.0, 0.345, 0.53)
## A wheel with no air in it sits this much lower.
const SAG: float = 0.022
## The pump while it is used: its foot on the ground beside the rear wheel, the handle going this far up and down.
const PUMP_AT: Vector3 = Vector3(0.24, 0.2, 0.42)
const PUMP_STROKE: float = 0.07

var tyres: Tyres = Tyres.WHOLE

## Everything seen, so that it can sag without moving the bike itself.
var _look: Node3D
var _model: Node3D
## Between the rear axle and the wheel: a hand turns it here, the road turns the axle.
var _rear_turn: Node3D
var _crank: Node3D
var _pedals: Array[Node3D] = []
var _stand: Node3D
var _pump: Node3D
var _pump_home: Transform3D
var _pump_handle: Node3D
var _handle_home: Vector3
var _pumping: bool = false


## A bike of this colour, ready to add.
static func spawn(colour: Colour) -> HeroBike:
	var bike: HeroBike = HeroBike.new()
	bike._build(MODELS[colour])
	return bike


## The colour of the team's bike with this number (Bike0, Bike1...).
static func colour_of(index: int) -> Colour:
	return (posmod(index, Colour.ARMAN)) as Colour


## The colour by the name of the node that wears it: the number at the end of it, red without one.
static func colour_by_name(node_name: String) -> Colour:
	var digits: String = ""
	for i: int in range(node_name.length() - 1, -1, -1):
		if not node_name[i].is_valid_int():
			break
		digits = node_name[i] + digits
	return colour_of(int(digits))


func _build(scene: PackedScene) -> void:
	_look = Node3D.new()
	_look.name = "Look"
	add_child(_look)
	_model = PsxMaterial.spawn(scene)
	_model.name = "Body"
	_model.basis = TURN
	_look.add_child(_model)
	_hang("Front", PIVOT, _part("*_head"))
	_hang("WheelF", AXLE_FRONT, _part("*_wheel_front"))
	_hang("WheelR", AXLE_REAR, _part("*_wheel_rear"))
	_rear_turn = Node3D.new()
	_rear_turn.name = "ByHand"
	var axle: Node = _look.get_node(^"WheelR")
	var wheel: Node = axle.get_child(0)
	axle.remove_child(wheel)
	axle.add_child(_rear_turn)
	_rear_turn.add_child(wheel)
	_crank = _part("*_crank")
	_pedals = [_part("*_pedal_L"), _part("*_pedal_R")]
	_stand = _part("*_stand")
	_pump = _part("pickup_pump_??")
	_pump_home = _pump.transform
	_pump_handle = _part("pickup_pump_*_handle")
	_handle_home = _pump_handle.position
	set_tyres(Tyres.WHOLE)


func _part(pattern: String) -> Node3D:
	return _look.find_child(pattern, true, false) as Node3D


## A node of ours at `at`, with this part of the model under it exactly where it was.
func _hang(node_name: String, at: Vector3, part: Node3D) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = node_name
	holder.position = at
	var where: Transform3D = _place_of(part)
	part.get_parent().remove_child(part)
	part.owner = null
	_look.add_child(holder)
	holder.add_child(part)
	part.transform = holder.transform.affine_inverse() * where


## Where a part is in the look's space, in the tree or not.
func _place_of(part: Node3D) -> Transform3D:
	var where: Transform3D = part.transform
	var up: Node = part.get_parent()
	while up != _look and up is Node3D:
		where = (up as Node3D).transform * where
		up = up.get_parent()
	return where


## Shows the tyres as they are now (every peer).
func set_tyres(state: Tyres) -> void:
	tyres = state
	var no_air: bool = state == Tyres.FLAT or state == Tyres.TAPED
	var taped: bool = state == Tyres.TAPED or state == Tyres.MENDED
	for end: String in ["front", "rear"]:
		_part("*_tire_" + end).visible = not no_air
		_part("*_tire_%s_flat" % end).visible = no_air
		_part("*_patch_" + end).visible = taped
	_look.position.y = -SAG if no_air else 0.0


## A hand turns the rear wheel on its stand so far (radians, + as if it rolled ahead).
func turn_rear(angle: float) -> void:
	_rear_turn.rotation.x = -angle


## What goes round with the rear wheel, its axle in the middle.
func rear_wheel() -> Node3D:
	return _rear_turn


## The tape as it goes on, one wheel after the other.
func show_patches(rear: bool, front: bool) -> void:
	_part("*_patch_rear").visible = rear
	_part("*_patch_front").visible = front


## The pump off the frame, standing beside the rear wheel, or back in its place.
func set_pumping(on: bool) -> void:
	if on == _pumping:
		return
	_pumping = on
	_pump_handle.position = _handle_home
	_pump.transform = _model.transform.affine_inverse() * Transform3D(Basis(Vector3.BACK, PI / 2.0), PUMP_AT) if on else _pump_home


## So many strokes of it done (a whole number: the handle is up), and how full the tyres are with that (0 to 1): the bike
## comes up on them.
func pump(strokes: float, full: float) -> void:
	_pump_handle.position = _handle_home + Vector3.RIGHT * PUMP_STROKE * (0.5 + 0.5 * cos(strokes * TAU))
	_look.position.y = -SAG * (1.0 - full)


## What a hand takes the pump by: its handle goes up and down with the hand.
func pump_grip() -> DoorHandle:
	return DoorHandle.on(_pump_handle, DoorHandle.Kind.RAIL, Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3.ZERO), true)


## The pedals where a rider's feet are (`BikeCrank.phase`); the footrests stay level.
func turn_crank(phase: float) -> void:
	var angle: float = -PI / 2.0 - phase
	_crank.rotation.z = angle
	for pedal: Node3D in _pedals:
		pedal.rotation.z = -angle


## The stand is down only while nobody rides it.
func set_stand(down: bool) -> void:
	_stand.visible = down
