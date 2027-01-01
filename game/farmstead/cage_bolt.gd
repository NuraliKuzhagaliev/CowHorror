class_name CageBolt
extends Node3D
## The bolt of a cage: an iron bar with a knob on the outside of the door, in two loops, its end in the frame while the
## door is locked. It shows how far it is drawn (`draw_out`, 0 shut to 1 free) and hangs on the door, so it swings with it.
## A hand takes it by the knob, from outside, or through the bars from inside.

const IRON: Color = Color(0.3, 0.24, 0.2)
const LOOPS: Color = Color(0.2, 0.18, 0.17)
const RADIUS: float = 0.013
const LENGTH: float = 0.34
## How far it goes to be free, and where its middle is when it is shut, from the free edge of the leaf.
const WAY: float = 0.13
const FROM_EDGE: float = 0.1
const HEIGHT: float = 1.12
const OFF: float = 0.035
## The bars lie behind the front of the lock: the loops go in to them.
const TO_THE_BARS: float = 0.05
const KNOB: float = 0.075

var handle: DoorHandle
var share: float = 0.0

var _bar: Node3D


## On the leaf of `door`, whose free edge is `width` from the hinge and whose outside is at `front` (its own +Z).
static func on(door: Door, width: float, front: float) -> CageBolt:
	var bolt: CageBolt = CageBolt.new()
	bolt.name = "Bolt"
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	bolt.position = Vector3(width - FROM_EDGE, HEIGHT, front + OFF) - panel.position
	panel.add_child(bolt)
	bolt._build()
	bolt.draw_out(0.0 if door.is_locked else 1.0)
	door.locked_changed.connect(func(locked: bool) -> void: bolt.draw_out(0.0 if locked else 1.0))
	return bolt


func draw_out(to: float) -> void:
	share = to
	_bar.position.x = -WAY * to


func _build() -> void:
	_bar = Node3D.new()
	add_child(_bar)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	DoorHandle.add_bar(tool, Vector3(-LENGTH * 0.6, 0.0, 0.0), Vector3(LENGTH * 0.4, 0.0, 0.0), RADIUS)
	# The knob stands out of it, bent down.
	var grip: Vector3 = Vector3(-LENGTH * 0.28, 0.0, 0.0)
	DoorHandle.add_bar(tool, grip, grip + Vector3(0.0, 0.0, KNOB * 0.6), RADIUS * 0.8)
	DoorHandle.add_bar(tool, grip + Vector3(0.0, KNOB * 0.35, KNOB * 0.6), grip + Vector3(0.0, -KNOB, KNOB * 0.6), RADIUS * 0.9)
	_bar.add_child(_mesh(tool, IRON))
	var loops: SurfaceTool = SurfaceTool.new()
	loops.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-LENGTH * 0.45, LENGTH * 0.12]:
		for side: float in [-1.0, 1.0]:
			DoorHandle.add_bar(loops, Vector3(x, side * RADIUS * 1.8, -OFF - TO_THE_BARS), Vector3(x, side * RADIUS * 1.8, RADIUS * 1.6), RADIUS * 0.7)
		DoorHandle.add_bar(loops, Vector3(x, -RADIUS * 2.2, RADIUS * 1.7), Vector3(x, RADIUS * 2.2, RADIUS * 1.7), RADIUS * 0.7)
	# A strap behind them lies on the bars.
	DoorHandle.add_bar(loops, Vector3(-LENGTH * 0.62, 0.0, -OFF - TO_THE_BARS), Vector3(LENGTH * 0.26, 0.0, -OFF - TO_THE_BARS), RADIUS)
	add_child(_mesh(loops, LOOPS))
	handle = DoorHandle.on(_bar, DoorHandle.Kind.BAR, Transform3D(Basis.IDENTITY, grip + Vector3(0.0, -KNOB * 0.35, KNOB * 0.6)), true)


static func _mesh(tool: SurfaceTool, colour: Color) -> MeshInstance3D:
	tool.generate_normals()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.8
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = tool.commit()
	made.material_override = paint
	return made
