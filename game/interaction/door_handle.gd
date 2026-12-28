class_name DoorHandle
extends Node3D
## What a hand takes a door by: a lever, a pull bar, or a bar of a cage that is already there. The node sits in the middle
## of the bar, +Z out of the door towards whoever uses it, +Y up; a door has one on each side. Found by its group, so
## every peer sees the same hand on the same handle without anything being sent. Whatever else moves under a hand has one
## too: a drawer, a bolt, a grate, a pump's lever (BAR and RAIL are bars that are there already, upright and level).

enum Kind { LEVER, PULL, BAR, RAIL }

const GROUP: StringName = &"door_handles"
## The baked grips (HandGrip) of a level and an upright bar of this radius.
const LEVEL_BAR: StringName = &"bar_level"
const UPRIGHT_BAR: StringName = &"bar_upright"
const BAR_RADIUS: float = 0.011
const BAR_SIDES: int = 6
## The bar's middle stands this far off the door: room for the fingers behind it.
const STAND_OFF: float = 0.055
const LEVER_LENGTH: float = 0.125
const PULL_LENGTH: float = 0.24
## A lever is pressed down by this much while a hand works it.
const LEVER_TURN: float = deg_to_rad(28.0)
const METAL: Color = Color(0.34, 0.32, 0.3)
const RUST: Color = Color(0.3, 0.21, 0.16)
## Further from the point a player used, or behind the door, it is not this handle.
const NEAR: float = 1.1

var kind: Kind = Kind.LEVER
## It can be taken from behind as well: the door of a cupboard that stands open.
var from_behind: bool = false

var _lever: Node3D
var _tween: Tween


## `to_hinge` (+1 or -1): which way along the node's own X the hinge is.
static func make(handle_kind: Kind, to_hinge: float = -1.0) -> DoorHandle:
	var handle: DoorHandle = DoorHandle.new()
	handle.kind = handle_kind
	handle.add_to_group(GROUP)
	if handle_kind == Kind.LEVER or handle_kind == Kind.PULL:
		handle._build(to_hinge)
	return handle


## A bar of a thing that moves, `at` in the space of `thing`.
static func on(thing: Node3D, handle_kind: Kind, at: Transform3D, takes_from_behind: bool = false) -> DoorHandle:
	var handle: DoorHandle = make(handle_kind)
	handle.name = "Handle"
	handle.from_behind = takes_from_behind
	handle.transform = at
	thing.add_child(handle)
	return handle


## The handle a player means who used a door at `point` from `from`: the nearest one that faces them.
static func nearest(tree: SceneTree, point: Vector3, from: Vector3, near: float = NEAR) -> DoorHandle:
	var best: DoorHandle = null
	var best_distance: float = near
	for node: Node in tree.get_nodes_in_group(GROUP):
		var handle: DoorHandle = node as DoorHandle
		if handle == null or not handle.is_visible_in_tree():
			continue
		var distance: float = handle.global_position.distance_to(point)
		if distance < best_distance and (handle.from_behind or handle.global_basis.z.dot(from - handle.global_position) > 0.0):
			best_distance = distance
			best = handle
	return best


func grip(side: int) -> HandGrip:
	return HandGrip.of(LEVEL_BAR if kind == Kind.LEVER or kind == Kind.RAIL else UPRIGHT_BAR, side)


## The lever goes down under the hand and springs back.
func press() -> void:
	if _lever == null or not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	var down: float = LEVER_TURN * signf(_lever.position.x + 0.0001)
	_tween = create_tween()
	_tween.tween_property(_lever, "rotation:z", -down, 0.1)
	_tween.tween_interval(0.16)
	_tween.tween_property(_lever, "rotation:z", 0.0, 0.14)


func _build(to_hinge: float) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plate: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = METAL if kind == Kind.LEVER else RUST
	material.roughness = 0.7
	if kind == Kind.LEVER:
		# The spindle stands at the far end from the hinge; the bar runs from it towards the hinge.
		var spindle: Vector3 = Vector3(-to_hinge * LEVER_LENGTH / 2.0, 0.0, 0.0)
		_lever = Node3D.new()
		_lever.position = spindle
		add_child(_lever)
		var along: Vector3 = Vector3(to_hinge * (LEVER_LENGTH / 2.0 + 0.012), 0.0, 0.0)
		add_bar(tool, Vector3(0.0, 0.0, -STAND_OFF), Vector3(0.0, 0.0, BAR_RADIUS * 0.8), BAR_RADIUS)
		add_bar(tool, Vector3(-to_hinge * 0.008, 0.0, 0.0), along * 2.0, BAR_RADIUS)
		box.size = Vector3(0.042, 0.19, 0.01)
		plate.position = spindle + Vector3(0.0, -0.03, -STAND_OFF + 0.004)
	else:
		for end: float in [-1.0, 1.0]:
			var at: Vector3 = Vector3(0.0, end * PULL_LENGTH / 2.0, 0.0)
			add_bar(tool, at + Vector3(0.0, 0.0, -STAND_OFF), at + Vector3(0.0, 0.0, BAR_RADIUS * 0.6), BAR_RADIUS * 0.9)
		add_bar(tool, Vector3(0.0, -PULL_LENGTH / 2.0, 0.0), Vector3(0.0, PULL_LENGTH / 2.0, 0.0), BAR_RADIUS)
		box.size = Vector3(0.045, PULL_LENGTH + 0.07, 0.008)
		plate.position = Vector3(0.0, 0.0, -STAND_OFF + 0.003)
	tool.generate_normals()
	var bar: MeshInstance3D = MeshInstance3D.new()
	bar.mesh = tool.commit()
	bar.material_override = material
	plate.mesh = box
	plate.material_override = material
	(_lever if _lever != null else self as Node3D).add_child(bar)
	add_child(plate)
	for mesh: MeshInstance3D in [bar, plate]:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A six-sided bar between two points, its ends closed.
static func add_bar(tool: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var way: Vector3 = (to - from).normalized()
	var across: Vector3 = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var other: Vector3 = way.cross(across)
	tool.set_smooth_group(-1)
	for i: int in BAR_SIDES:
		var a: Vector3 = (across * cos(TAU * i / BAR_SIDES) + other * sin(TAU * i / BAR_SIDES)) * radius
		var b: Vector3 = (across * cos(TAU * (i + 1) / BAR_SIDES) + other * sin(TAU * (i + 1) / BAR_SIDES)) * radius
		for corner: Vector3 in [from + a, to + b, from + b, from + a, to + a, to + b, from, from + a, from + b, to, to + b, to + a]:
			tool.add_vertex(corner)
