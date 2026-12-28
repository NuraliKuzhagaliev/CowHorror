class_name SwingLamp
extends Node
## A bare bulb on its wire that swings when something heavy goes overhead, and every shadow of the room walks round the
## walls with it. The bulb is a mesh of the artist's map with its light hanging under it: the mesh turns about the point
## where the wire is fixed. A damped pendulum, still most of the time (it costs nothing then). Every peer swings its own.

## Radians a second, how fast it calms down (a second), the widest swing.
const RATE: float = 4.2
const CALMS: float = 0.78
const WIDEST: float = deg_to_rad(16.0)
## Below this (radians, radians a second) it hangs still.
const STILL: float = deg_to_rad(0.25)
const GROUP: StringName = &"swinging_lamps"
const WIRE_SOUND: String = "bulb_wire"
const WIRE_DB: float = -20.0
const WIRE_REACH: float = 6.0
## The wire creaks at the end of a swing wider than this.
const CREAKS_FROM: float = deg_to_rad(4.0)

## Lean about the world's Z (x) and X (y).
var lean: Vector2 = Vector2.ZERO
var speed: Vector2 = Vector2.ZERO

var _bulb: Node3D
var _rest: Transform3D
var _pivot: Vector3
var _was_going_out: bool = false


## `bulb` is the mesh of the lamp in the map; null when the map has none of this name.
static func hang(holder: Node3D, called: String) -> SwingLamp:
	var mesh: MeshInstance3D = holder.find_child(called, true, false) as MeshInstance3D
	if mesh == null or mesh.mesh == null:
		push_warning("SwingLamp: no lamp '%s' on this map" % called)
		return null
	var made: SwingLamp = SwingLamp.new()
	made.name = "Swing"
	made._bulb = mesh
	made._rest = mesh.transform
	var box: AABB = mesh.get_aabb()
	made._pivot = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh.add_child(made)
	return made


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)


## Where the wire is fixed (world).
func top() -> Vector3:
	return _bulb.get_parent_node_3d().global_transform * _rest * _pivot


## Something pushes it: `push` is how far it would swing (radians), `way` where to (world, only its direction counts).
func kick(push: float, way: Vector3 = Vector3.RIGHT) -> void:
	var flat: Vector2 = Vector2(way.x, way.z)
	speed += (flat.normalized() if flat.length() > 0.01 else Vector2.RIGHT) * push * RATE
	set_process(true)


func _process(delta: float) -> void:
	# In small steps: a slow frame must not throw it over the ceiling.
	var left: float = minf(delta, 0.25)
	while left > 0.0:
		var step: float = minf(left, 1.0 / 60.0)
		speed += (-lean * RATE * RATE - speed * CALMS) * step
		lean = (lean + speed * step).limit_length(WIDEST)
		left -= step
	if lean.length() < STILL and speed.length() < STILL * RATE:
		lean = Vector2.ZERO
		speed = Vector2.ZERO
		set_process(false)
	_creak()
	_bulb.transform = _rest * Transform3D(Basis.IDENTITY, _pivot) * Transform3D(_turned(), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -_pivot)


func _turned() -> Basis:
	return Basis.from_euler(Vector3(-lean.y, 0.0, lean.x))


## At the end of a wide swing the wire gives a thin creak.
func _creak() -> void:
	var goes_out: bool = lean.dot(speed) > 0.0
	if _was_going_out and not goes_out and lean.length() > CREAKS_FROM:
		AiSfx.play_at(_bulb, WIRE_SOUND, top(), WIRE_DB, WIRE_REACH)
	_was_going_out = goes_out


func _exit_tree() -> void:
	if is_instance_valid(_bulb):
		_bulb.transform = _rest
