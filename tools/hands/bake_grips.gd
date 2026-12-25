extends Node
## Works out how a hand sits on everything a hand holds and writes game/items/grip_book.tres.
## Run it again after changing an item's model, its line in ItemGrip.TABLE, or the hands:
##   godot --headless --path . res://tools/hands/bake_grips.tscn            (everything)
##   godot --headless --path . res://tools/hands/bake_grips.tscn -- bottle  (only these; the rest of the book stays)

const Solver: GDScript = preload("res://tools/hands/grip_solver.gd")
const MODEL: PackedScene = preload("res://assets/models/characters/p2/char_p2.glb")
const BOOK_PATH: String = "res://game/items/grip_book.tres"
const ITEMS: String = "res://game/items/data"
const RIM_RADIUS: float = 0.015
## Where the palm of a pinching right hand faces, seen from the eyes.
const PINCH_FACES: Vector3 = Vector3(-0.9, -0.1, 0.4)
## A jerry can is carried by the middle one of its three bars; a finger just fits between them, so the outer two do not
## stop the hand.
const THREE_BARS: Array[StringName] = [&"canister", &"canister_empty"]

var _solvers: Array = [null, null]
var _book: GripBook
var _only: PackedStringArray
var _clock: int = 0


func _ready() -> void:
	_only = OS.get_cmdline_user_args()
	var model: Node3D = MODEL.instantiate() as Node3D
	add_child(model)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	for side: int in 2:
		_solvers[side] = Solver.new(skeleton, rig, side)
	_book = GripBook.new() if _only.is_empty() else (load(BOOK_PATH) as GripBook).duplicate() as GripBook
	_bake_bars()
	_bake_bike()
	for file: String in DirAccess.get_files_at(ITEMS):
		var data: ItemData = load(ITEMS + "/" + file) as ItemData if file.ends_with(".tres") else null
		# Lore is looked over where it lies: no hand ever holds it.
		if data != null and not data.is_lore:
			_bake_item(data)
	print("saved: ", error_string(ResourceSaver.save(_book, BOOK_PATH)), ", ", _book.grips.size(), " grips")
	get_tree().quit()


func _wanted(thing: StringName) -> bool:
	return _only.is_empty() or _only.has(String(thing))


func _bake_item(data: ItemData) -> void:
	var kind: StringName = ItemGrip.kind_of(data)
	if not _wanted(kind):
		return
	var model: Node3D = data.model.instantiate() as Node3D
	# Grips are in the item's space, where the model is lifted a little.
	var lift: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, data.model_lift(), 0.0))
	var faces: PackedVector3Array = faces_of(model, lift)
	var grip: ItemGrip = ItemGrip.make(kind, lift * ItemGrip.bounds_of(model))
	if data.tool == ItemData.Tool.TORCH and not is_zero_approx(data.model_lift()):
		push_error("The torch in the hand is the bare model: its item must not lift it.")
	print(kind, " ", grip.bounds, " ", ItemGrip.Fingers.keys()[grip.fingers], " ", faces.size() / 3)
	model.free()
	if kind in THREE_BARS:
		faces = _without_side_bars(faces)
	var sides: Array[int] = [RigMeasure.RIGHT]
	if grip.two_handed() or data.tool == ItemData.Tool.TORCH or kind in [ItemCatalog.LIGHTER, ItemCatalog.PHONE]:
		sides.append(RigMeasure.LEFT)
	for side: int in sides:
		var solver: Variant = _solvers[side]
		var at: Vector3 = grip.palm_left if side == RigMeasure.LEFT and grip.palm_left.is_finite() else grip.palm
		var axes: Array[Vector3] = grip.hand_axes(side)
		var made: Dictionary
		if grip.fingers == ItemGrip.Fingers.HOOK:
			made = solver.solve(faces, at, axes[0], axes[1], Solver.Way.HOOK)
		elif grip.fingers == ItemGrip.Fingers.PINCH:
			# The hand goes on straight from the forearm, its thumb side up and towards the eyes.
			var back: Basis = grip.turn.inverse()
			var ahead: Vector3 = ItemGrip.side_way(ItemGrip.FOREARM, side).normalized()
			var palm_way: Vector3 = ItemGrip.side_way(PINCH_FACES, side)
			palm_way = (palm_way - ahead * palm_way.dot(ahead)).normalized()
			var thumb_way: Vector3 = ahead.cross(palm_way) * (1.0 if side == RigMeasure.RIGHT else -1.0)
			made = solver.pinch(faces, grip.bounds.get_center(), back * palm_way, back * thumb_way)
		else:
			made = solver.solve(faces, at, axes[0], axes[1], Solver.Way.FLAT if grip.fingers == ItemGrip.Fingers.FLAT and grip.style == ItemGrip.Style.ONE_HAND else Solver.Way.PALM)
		_keep(kind, side, made)


static func _without_side_bars(faces: PackedVector3Array) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in range(0, faces.size() - 2, 3):
		var middle: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if middle.y < 0.14 or absf(middle.x) < 0.025:
			out.append_array([faces[i], faces[i + 1], faces[i + 2]])
	return out


## Round bars a hand wraps: door handles, cage bars, the rim of a steering wheel.
func _bake_bars() -> void:
	for side: int in 2:
		var out: float = 1.0 if side == RigMeasure.RIGHT else -1.0
		# +Z towards the person. A lever: the palm from above and a little from the front, the thumb on the inside.
		if _wanted(DoorHandle.LEVEL_BAR):
			_keep(DoorHandle.LEVEL_BAR, side, _solvers[side].solve(
				_bar(Vector3.RIGHT * 0.09, DoorHandle.BAR_RADIUS), Vector3.ZERO, Vector3(0.0, -0.8, -0.6), Vector3(-out, 0.0, 0.0), Solver.Way.PALM))
		# An upright bar: the palm from the hand's own side and the front, the thumb up.
		if _wanted(DoorHandle.UPRIGHT_BAR):
			_keep(DoorHandle.UPRIGHT_BAR, side, _solvers[side].solve(
				_bar(Vector3.UP * 0.12, DoorHandle.BAR_RADIUS), Vector3.ZERO, Vector3(-out * 0.75, 0.0, -0.66), Vector3(0.0, 1.0, 0.1), Solver.Way.PALM))
		# A steering wheel: the palm from outside, the fingers ahead and round the far side, the thumb up along the rim.
		if _wanted(RideMarkers.RIM):
			_keep(RideMarkers.RIM, side, _solvers[side].solve(
				_bar(Vector3.UP * 0.09, RIM_RADIUS), Vector3.ZERO, Vector3(-out * 0.92, 0.0, 0.37), Vector3(out * 0.13, 0.93, 0.32), Solver.Way.PALM))


## The bike's own handlebar, seen from the grip markers.
func _bake_bike() -> void:
	if not _wanted(RideMarkers.BAR):
		return
	var bike: Node3D = HeroBike.spawn(HeroBike.Colour.RED)
	add_child(bike)
	RideMarkers.add_bike(bike)
	var front: Node3D = bike.find_child("Front", true, false) as Node3D
	for side: int in 2:
		var marker: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_LEFT if side == RigMeasure.LEFT else RideMarkers.GRIP_RIGHT)
		var faces: PackedVector3Array = faces_of(front, marker.transform.affine_inverse())
		# The rubber grips are swept straight back: the hand takes one from outside and a little from above, the grip
		# slantwise in the fist: the fingers get round it and the wrist still goes on from the forearm.
		var out: float = 1.0 if side == RigMeasure.RIGHT else -1.0
		_keep(RideMarkers.BAR, side, _solvers[side].solve(faces, Vector3(out * 0.01, 0.0, 0.0), Vector3(-out * 0.906, -0.423, 0.0), Vector3(-out * 0.299, 0.64, -0.707), Solver.Way.PALM))
	bike.free()


func _keep(thing: StringName, side: int, made: Dictionary) -> void:
	if not made.has("grip"):
		print("FAILED ", thing, " side ", side, " ", made)
		return
	_book.grips[HandGrip.key(thing, side)] = (made["grip"] as HandGrip).to_numbers()
	print("%-18s %s fingers touching %d/4  thumb %s  deepest %.1f mm  score %.2f" % [
		thing, HandGrip.SIDE_TAGS[side], made["touching"], "yes" if made["thumb"] else "no ", -1000.0 * float(made["gap"]), made["score"]], "  ", (Time.get_ticks_msec() - _clock), " ms")
	_clock = Time.get_ticks_msec()


static func _bar(half: Vector3, radius: float) -> PackedVector3Array:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	DoorHandle.add_bar(tool, -half, half, radius)
	return tool.commit().get_faces()


## Every triangle of a model in its own space (then moved by `to`).
static func faces_of(model: Node3D, to: Transform3D = Transform3D.IDENTITY) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	var nodes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		nodes.append(model)
	for node: Node in nodes:
		var mesh: MeshInstance3D = node as MeshInstance3D
		if CamcorderLook.LOOSE.has(mesh.name):
			continue
		var place: Transform3D = Transform3D.IDENTITY
		var walk: Node = mesh
		while walk != model:
			place = (walk as Node3D).transform * place
			walk = walk.get_parent()
		out.append_array((to * place) * mesh.mesh.get_faces())
	return out
