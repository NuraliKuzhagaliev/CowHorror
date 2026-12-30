class_name TruckBody
extends Node3D
## The look of the old pickup and what moves on it: the body on its springs, four wheels that follow the ground, roll and
## steer, the steering wheel, the pedals, the doors, the bonnet, the tail gate, and the parts that get put in. Every peer
## works it out from how the truck moves there, so none of it is sent. The collision body stays level; the riders sit on
## `frame()`, the sprung body, and so go along with every bump and lean of it.

const MODEL: PackedScene = preload("res://assets/models/vehicles/pickup/pickup.glb")
const JACK_MODEL: PackedScene = preload("res://assets/models/vehicles/pickup/jack.glb")

enum Corner { FRONT_LEFT, FRONT_RIGHT, REAR_LEFT, REAR_RIGHT }
const WHEEL_NODES: Array[String] = ["wheel_front_left", "wheel_front_right", "wheel_rear_left", "installed_spare_wheel"]
const DOOR_NODES: Array[String] = ["door_front_left", "door_front_right", "door_rear_left", "door_rear_right"]
const RADIUS: float = 0.355
const HUBS: Array[Vector3] = [
	Vector3(-0.805, RADIUS, -1.82), Vector3(0.805, RADIUS, -1.82), Vector3(-0.805, RADIUS, 1.77), Vector3(0.805, RADIUS, 1.77),
]
const WHEELBASE: float = 3.59
const HALF_TRACK: float = 0.805
## The artist's hinges: how far each of them opens (radians).
const DOOR_OPEN: float = 1.12
const HOOD_OPEN: float = 0.89
const GATE_OPEN: float = PI / 2.0
const DOOR_SPEED: float = 1.0 / 0.35
const HOOD_SPEED: float = 2.0
const KEY_TURN: float = 0.9
## Radians a second.
const KEY_TURNS: float = 7.0
const PEDAL_TURN: float = 0.22

## The springs: how fast the body swings (rad/s), how soon that dies down, how far it can go.
const STIFFNESS: float = 130.0
const DAMPING: float = 9.5
const TRAVEL: float = 0.11
const PROBE_UP: float = 0.6
const PROBE_DOWN: float = 0.6
const FEELS_STANDING: int = 10
## Wheels drop into a hole and climb out of it no faster than this (metres a second).
const WHEEL_SPEED: float = 2.5
## Leaning back when it pulls away, down on its nose when it brakes, outwards in a bend (radians per m/s²).
const SQUAT: float = 0.0085
const SWAY: float = 0.011
const MAX_SQUAT: float = 0.045
const MAX_SWAY: float = 0.06
## With no wheel the corner hangs; on the jack it stands a little higher than on the wheel.
const SAG: float = -0.13
const JACKED: float = 0.045
const CORNER_SPEED: float = 0.12
const SHAKE: float = 0.0022
const MAX_STEER: float = 0.56
## The steering wheel turns this much of what other cars have: a hand that goes over its top would meet the windscreen.
const RIM_SHARE: float = 0.45

var sprung: Node3D
var steer_marker: Marker3D
## The angle of the front wheels, left positive (radians), and 0 to 1 for each pedal; set by the truck every tick.
var steer: float = 0.0
var gas: float = 0.0
var brake: float = 0.0
var engine_on: bool = false
var key_turned: bool = false
## Where each door, the bonnet and the gate are going (0 shut, 1 open), and where they are.
var door_wanted: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var door_now: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var hood_wanted: float = 0.0
var hood_now: float = 0.0
## False while the rear right corner has no wheel, true while the jack carries it.
var has_wheel: bool = true
var on_jack: bool:
	get:
		return jack_share >= 1.0
## How far the jack has lifted it: 0 it only stands there, 1 all the way.
var jack_share: float = 0.0

var _model: Node3D
var _jack: Node3D
var _pivots: Array[Node3D] = []
var _wheel_rest: Array[Basis] = []
var _doors: Array[Node3D] = []
var _gate: Node3D
var _hood: Node3D
var _rim: Node3D
var _key: Node3D
var _key_angle: float = 0.0
var _pedals: Array[Node3D] = []
var _parts: Dictionary[StringName, Node3D] = {}
var _part_rest: Dictionary[StringName, Transform3D] = {}
var _ground: Array[float] = [0.0, 0.0, 0.0, 0.0]
## How high the ground was under each wheel when it was felt for last, and how many ticks ago that was.
var _under: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _felt_ago: int = FEELS_STANDING
var _corner: float = 0.0
var _roll_angle: float = 0.0
## Height, pitch (nose up positive) and roll (left side up positive) of the sprung body, and their speeds.
var _pose: Vector3 = Vector3.ZERO
var _pace: Vector3 = Vector3.ZERO
var _last_speed: float = 0.0
var _push: float = 0.0
var _side_push: float = 0.0
var _last_yaw: float = 0.0
var _clock: float = 0.0
var _was_open: Array[bool] = [false, false, false, false, false]


static func create() -> TruckBody:
	var body: TruckBody = TruckBody.new()
	body.name = "TruckBody"
	body._build()
	return body


func _build() -> void:
	sprung = Node3D.new()
	sprung.name = "Sprung"
	add_child(sprung)
	_model = MODEL.instantiate() as Node3D
	_prepare(_model)
	PsxMaterial.apply_to(_model)
	_see_sheets_from_inside()
	# The artist's nose is +Z, a vehicle's is -Z.
	_model.rotation.y = PI
	sprung.add_child(_model)
	for door_name: String in DOOR_NODES:
		_doors.append(_node(door_name))
	_gate = _node("tailgate")
	_hood = _node("hood")
	_key = _node("ignition_key")
	_pedals = [_node("pedal_gas"), _node("pedal_brake")]
	_parts = {&"battery": _node("installed_battery"), &"belt": _node("installed_belt"), &"keys": _key}
	for index: int in WHEEL_NODES.size():
		_take_wheel(index)
	_take_steering_wheel()
	_jack = JACK_MODEL.instantiate() as Node3D
	_prepare(_jack)
	PsxMaterial.apply_to(_jack)
	_jack.name = "Jack"
	_jack.position = Vector3(0.51, 0.0, 1.77)
	_jack.rotation.y = PI / 2.0
	add_child(_jack)
	_jack.hide()


func _node(node_name: String) -> Node3D:
	var found: Node3D = _model.find_child(node_name, true, false) as Node3D
	if found == null:
		push_error("The pickup model has no %s." % node_name)
	return found


## The sheet metal is a single layer: an open bonnet and the insides of the mudguards show their backs.
func _see_sheets_from_inside() -> void:
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var painted: ShaderMaterial = mesh.get_surface_override_material(surface) as ShaderMaterial
			if painted != null:
				mesh.set_surface_override_material(surface, PsxMaterial.two_sided(painted))


## Pixels stay pixels, rust stays rust; the dusty glass is see-through from both sides.
static func _prepare(model: Node) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var own: StandardMaterial3D = _owned(source)
			mesh.set_surface_override_material(surface, own)


static var _own_materials: Dictionary[int, StandardMaterial3D] = {}


## One copy for all meshes that share a material.
static func _owned(source: StandardMaterial3D) -> StandardMaterial3D:
	var id: int = source.get_instance_id()
	if not _own_materials.has(id):
		var own: StandardMaterial3D = source.duplicate() as StandardMaterial3D
		own.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		if own.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			own.cull_mode = BaseMaterial3D.CULL_BACK
		else:
			own.cull_mode = BaseMaterial3D.CULL_DISABLED
			own.roughness = 1.0
			own.metallic_specular = 0.1
		_own_materials[id] = own
	return _own_materials[id]


## A wheel leaves the sprung body: it stands on the ground, under a pivot that steers and rolls it.
func _take_wheel(index: int) -> void:
	var wheel: Node3D = _node(WHEEL_NODES[index])
	var pivot: Node3D = Node3D.new()
	pivot.name = "Hub%d" % index
	pivot.position = HUBS[index]
	add_child(pivot)
	var rest: Basis = Basis(Vector3.UP, PI) * wheel.basis
	wheel.get_parent().remove_child(wheel)
	wheel.owner = null
	pivot.add_child(wheel)
	wheel.transform = Transform3D(rest, Vector3.ZERO)
	_pivots.append(pivot)


## The hands hold on to the marker's frame (+Y up along the wheel, +Z to the driver); the wheel itself turns under it.
func _take_steering_wheel() -> void:
	var wheel: Node3D = _node("steering_wheel")
	steer_marker = Marker3D.new()
	steer_marker.name = RideMarkers.WHEEL
	var parent: Node = wheel.get_parent()
	parent.add_child(steer_marker)
	steer_marker.transform = wheel.transform
	parent.remove_child(wheel)
	wheel.owner = null
	steer_marker.add_child(wheel)
	wheel.name = RideMarkers.WHEEL_RIM
	wheel.transform = Transform3D.IDENTITY
	_rim = wheel


## The sprung body in the world, its nose to -Z: what a rider's model stands on.
func frame() -> Transform3D:
	return sprung.global_transform


## Shows a part once it is in. The wheel and the jack have their own switches: the truck stands on them.
func show_part(part: StringName, on: bool) -> void:
	if _part_rest.has(part):
		_parts[part].transform = _part_rest[part]
	_parts[part].visible = on


func set_corner(wheel_on: bool, jack_under: bool) -> void:
	has_wheel = wheel_on
	_pivots[Corner.REAR_RIGHT].visible = wheel_on
	work_the_jack(1.0 if jack_under else 0.0, jack_under)


## The jack under it, lifting or letting down.
func work_the_jack(share: float, is_there: bool = true) -> void:
	jack_share = share
	_jack.visible = is_there


## A part on its way in: so far from its place (the truck's own space, nose to -Z), turned by so much there.
func bring_part(part: StringName, is_seen: bool, off: Vector3, turn: Vector3 = Vector3.ZERO) -> void:
	var node: Node3D = _parts[part]
	if not _part_rest.has(part):
		_part_rest[part] = node.transform
	var rest: Transform3D = _part_rest[part]
	# The artist's nose is +Z.
	node.transform = Transform3D(rest.basis * Basis.from_euler(turn), rest.origin + Vector3(-off.x, off.y, -off.z))
	node.visible = is_seen


## Where a part that is in stands (world): the middle of it.
func part_middle(part: StringName) -> Vector3:
	var mesh: MeshInstance3D = _parts[part] as MeshInstance3D
	var rest: Transform3D = _part_rest.get(part, mesh.transform)
	return (mesh.get_parent() as Node3D).global_transform * rest * mesh.mesh.get_aabb().get_center()


## Everything where it ends up, without the way there (a checkpoint, a truck just built).
func settle() -> void:
	_corner = _corner_wanted()
	hood_now = hood_wanted
	_pose = _pose_wanted()
	_pace = Vector3.ZERO
	_show()


## One physics tick, after the truck has moved. `speed` is along its nose.
func tick(delta: float, speed: float, exclude: Array[RID]) -> void:
	_clock += delta
	var yaw: float = global_rotation.y
	var turned: float = angle_difference(_last_yaw, yaw) / delta
	_last_yaw = yaw
	var pull: float = clampf((speed - _last_speed) / delta, -25.0, 25.0)
	_last_speed = speed
	_push = lerpf(_push, pull, clampf(delta * 8.0, 0.0, 1.0))
	_side_push = lerpf(_side_push, clampf(turned * speed, -12.0, 12.0), clampf(delta * 8.0, 0.0, 1.0))
	_feel_the_ground(delta, exclude)
	_corner = move_toward(_corner, _corner_wanted(), CORNER_SPEED * delta)
	var wanted: Vector3 = _pose_wanted()
	_pace += ((wanted - _pose) * STIFFNESS - _pace * DAMPING) * delta
	_pose += _pace * delta
	_pose.x = clampf(_pose.x, wanted.x - TRAVEL, wanted.x + TRAVEL)
	_roll_angle = wrapf(_roll_angle - speed * delta / RADIUS, -PI, PI)
	for index: int in door_now.size():
		door_now[index] = move_toward(door_now[index], door_wanted[index], DOOR_SPEED * delta)
		_hear_door(index)
	hood_now = move_toward(hood_now, hood_wanted, HOOD_SPEED * delta)
	_key_angle = move_toward(_key_angle, KEY_TURN if key_turned else 0.0, KEY_TURNS * delta)
	_show()


## Where the driver's fingers take the key (world).
func key_place() -> Vector3:
	return _key.global_position


## The way the body's wheels stand on the ground right now, as height, pitch and roll.
func _pose_wanted() -> Vector3:
	var heights: Array[float] = _ground.duplicate()
	heights[Corner.REAR_RIGHT] += _corner
	var front: float = (heights[0] + heights[1]) / 2.0
	var rear: float = (heights[2] + heights[3]) / 2.0
	var left: float = (heights[0] + heights[2]) / 2.0
	var right: float = (heights[1] + heights[3]) / 2.0
	var pitch: float = (front - rear) / WHEELBASE + clampf(_push * SQUAT, -MAX_SQUAT, MAX_SQUAT)
	# Turning left (positive) throws it to the right: the left side comes up.
	var roll: float = (left - right) / (2.0 * HALF_TRACK) + clampf(_side_push * SWAY, -MAX_SWAY, MAX_SWAY)
	return Vector3((front + rear) / 2.0, pitch, roll)


func _corner_wanted() -> float:
	return lerpf(0.0 if has_wheel else SAG, JACKED, jack_share)


## A truck that stands feels for it only now and then.
func _feel_the_ground(delta: float, exclude: Array[RID]) -> void:
	_felt_ago += 1
	if _last_speed == 0.0 and _felt_ago < FEELS_STANDING:
		for index: int in _ground.size():
			_ground[index] = move_toward(_ground[index], _under[index], WHEEL_SPEED * delta)
		return
	_felt_ago = 0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for index: int in HUBS.size():
		var hub: Vector3 = global_transform * Vector3(HUBS[index].x, 0.0, HUBS[index].z)
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(hub + Vector3.UP * PROBE_UP, hub + Vector3.DOWN * PROBE_DOWN, 1)
		ray.exclude = exclude
		var hit: Dictionary = space.intersect_ray(ray)
		var height: float = 0.0
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.5:
			height = (hit["position"] as Vector3).y - hub.y
		_under[index] = height
		_ground[index] = move_toward(_ground[index], height, WHEEL_SPEED * delta)


func _show() -> void:
	var shake: float = sin(_clock * 71.0) * SHAKE if engine_on else 0.0
	sprung.transform = Transform3D(Basis.from_euler(Vector3(_pose.y, 0.0, -_pose.z)), Vector3(0.0, _pose.x + shake, 0.0))
	for index: int in _pivots.size():
		var rolling: Basis = Basis(Vector3.RIGHT, _roll_angle)
		_pivots[index].basis = Basis(Vector3.UP, steer) * rolling if index < Corner.REAR_LEFT else rolling
		_pivots[index].position.y = RADIUS + _ground[index] + (_corner if index == Corner.REAR_RIGHT else 0.0)
	for index: int in _doors.size():
		_doors[index].rotation.y = smoothstep(0.0, 1.0, door_now[index]) * DOOR_OPEN * (-1.0 if index % 2 == 0 else 1.0)
	_gate.rotation.x = -smoothstep(0.0, 1.0, door_now[TruckLayout.GATE]) * GATE_OPEN
	_hood.rotation.x = -smoothstep(0.0, 1.0, hood_now) * HOOD_OPEN
	_rim.basis = Basis(Vector3.BACK, steer_share() * PosePlanner.WHEEL_LOCK)
	_key.rotation.z = _key_angle
	_pedals[0].rotation.x = _pedal_rest - gas * PEDAL_TURN
	_pedals[1].rotation.x = _pedal_rest - brake * PEDAL_TURN


var _pedal_rest: float = 0.5


## How far the steering wheel is round, -1 to 1 (left positive).
func steer_share() -> float:
	return clampf(steer / MAX_STEER, -1.0, 1.0) * RIM_SHARE


func _hear_door(index: int) -> void:
	var open: bool = door_now[index] > 0.02
	if open == _was_open[index]:
		return
	_was_open[index] = open
	var at: Vector3 = global_transform * (TruckLayout.SEATS[index] if index < TruckLayout.GATE else Vector3(0.0, 0.8, TruckLayout.TAIL))
	if open:
		Sfx.play_at(self, "door_open", at, -8.0, 1.15, 18.0)
	else:
		Sfx.play_at(self, "slam_metal", at, -12.0, 1.35, 22.0)
