class_name StationThings
extends Node3D
## The petrol station answers to whoever touches it: the nozzles come off the pumps and are dry, the drinks machines hum
## and keep what falls inside them, the tap in the toilet runs, the bell on the counter rings for nobody, the freezer
## opens, what is not for sale is only looked at, and the staff's gate gives a finger's breadth. None of it is needed by
## the story. A hand is seen on each of them (Interactor), everybody sees it move and hears it. The host only passes on
## who used what. Built under the map's station node, in the model's own coordinates (as AzsShop).

enum Thing { NOZZLE, MACHINE, TAP, BELL, OTHER_GOODS, STAFF_GATE }

const PROMPTS: Dictionary[Thing, String] = {
	Thing.NOZZLE: "STATION_PROMPT_NOZZLE", Thing.MACHINE: "STATION_PROMPT_MACHINE", Thing.TAP: "STATION_PROMPT_TAP",
	Thing.BELL: "STATION_PROMPT_BELL", Thing.OTHER_GOODS: "STATION_PROMPT_LOOK", Thing.STAFF_GATE: "PROMPT_OPEN",
}
## What the hand does: takes hold and stays, pushes, presses.
const HANDS: Dictionary[Thing, StringName] = {
	Thing.NOZZLE: &"work", Thing.MACHINE: &"push", Thing.TAP: &"work", Thing.BELL: &"push", Thing.OTHER_GOODS: &"interact", Thing.STAFF_GATE: &"push",
}
const MESSAGES: Dictionary[Thing, String] = {
	Thing.NOZZLE: "STATION_MSG_DRY", Thing.OTHER_GOODS: "STATION_MSG_NOT_THIS", Thing.STAFF_GATE: "STATION_MSG_STAFF",
}
## What a drinks machine says, slap by slap.
const MACHINE_MESSAGES: Array[String] = ["STATION_MSG_SOLD_OUT", "STATION_MSG_STUCK"]
## How long each thing takes until it stands again: nobody else can use it meanwhile (seconds).
const LASTS: Dictionary[Thing, float] = {
	Thing.NOZZLE: 1.7, Thing.MACHINE: 0.9, Thing.TAP: 4.6, Thing.BELL: 0.35, Thing.OTHER_GOODS: 0.5, Thing.STAFF_GATE: 0.5,
}

## The four nozzles in the pumps' mesh (model coordinates), the taps and the spout in the toilet's.
const NOZZLES: Array[AABB] = [
	AABB(Vector3(1578.86, 10.16, -89.34), Vector3(0.16, 0.34, 0.21)), AABB(Vector3(1578.27, 10.16, -89.43), Vector3(0.16, 0.34, 0.21)),
	AABB(Vector3(1572.53, 10.16, -90.29), Vector3(0.16, 0.34, 0.21)), AABB(Vector3(1571.94, 10.16, -90.38), Vector3(0.16, 0.34, 0.21)),
]
const PUMP_MIDDLES: Array[Vector3] = [Vector3(1578.66, 10.3, -89.28), Vector3(1572.33, 10.3, -90.23)]
## The tap of our washbasin (MapPropFixes), its spout and the bottom of the bowl, in its own space (-X to whoever uses it).
const BASIN: String = "Washbasin"
const TAP: AABB = AABB(Vector3(-0.10, 0.853, -0.125), Vector3(0.085, 0.085, 0.085))
const SPOUT: Vector3 = Vector3(-0.19, 0.905, 0.0)
const BASIN_Y: float = 0.72
const MACHINES: Array[String] = ["azs_vending_chipsoni", "azs_vending_fantaz", "azs_vending_kola_koka", "azs_vending_pipisi"]
const OTHER_BOXES: Array[String] = ["candy", "chips", "juice", "noodles", "soda"]
## The map has a box of lighters among them: nobody in this story has one, and it is taken off the shelf.
const NOT_SOLD: String = "*azs_lighter*"
const GATE: String = "azs_gate_staff"
const FREEZER: String = "open_lid_azs_freezer*"
## The bell on the counter, by the till, on the customer's side.
const BELL_AT: Vector3 = Vector3(1581.72, 10.18, -100.98)
const BRASS: Color = Color(0.62, 0.48, 0.2)

const HAND: float = Door.HAND_SECONDS
const NOZZLE_OUT: Vector3 = Vector3(0.0, 0.10, 0.17)
const NOZZLE_TILT: float = 0.7
const MACHINE_ROCK: float = 0.022
const TAP_TURN: float = 1.4
const WATER: Color = Color(0.74, 0.84, 0.88, 0.8)
const RUSTY: Color = Color(0.45, 0.2, 0.07, 0.95)
const WATER_SECONDS: float = 3.7
const GATE_JOLT: float = 0.035

var things: Array[Interactable] = []
var freezer: Openables

var _station: Node3D
var _kinds: Array[Thing] = []
var _nodes: Array[Node3D] = []
var _rests: Array[Transform3D] = []
var _busy_until: Array[float] = []
var _slaps: Array[int] = []
var _water: MeshInstance3D


static func create(station: Node3D) -> StationThings:
	var made: StationThings = StationThings.new()
	made.name = "StationThings"
	made._station = station
	station.add_child(made)
	made._build()
	return made


func _build() -> void:
	freezer = Openables.create(_station, _station, FREEZER)
	var pumps: MeshInstance3D = _station.find_child("azs_pumps", true, false) as MeshInstance3D
	for index: int in NOZZLES.size():
		var nozzle: MeshInstance3D = MeshCut.take(pumps, _station, NOZZLES[index], "Nozzle%d" % index)
		if nozzle != null:
			_add(Thing.NOZZLE, _pivoted(nozzle, _outwards(MeshCut.middle(nozzle), PUMP_MIDDLES[index / 2])), Vector3(0.3, 0.45, 0.35))
	for machine: String in MACHINES:
		var mesh: MeshInstance3D = _station.find_child(machine, true, false) as MeshInstance3D
		if mesh != null:
			_add_whole(Thing.MACHINE, mesh)
	_build_tap()
	_add(Thing.BELL, _bell(), Vector3(0.2, 0.2, 0.2))
	for node: Node in _station.find_children(NOT_SOLD, "", true, false):
		node.queue_free()
	for word: String in OTHER_BOXES:
		var box: MeshInstance3D = _station.find_child(ShopShelf.BOX % word, true, false) as MeshInstance3D
		if box != null:
			_add_whole(Thing.OTHER_GOODS, box)
	# The gate's wall is a body apart (CashierScare): it stays where it is, whatever the gate does.
	var gate: MeshInstance3D = _station.find_child(GATE, true, false) as MeshInstance3D
	var wall: StaticBody3D = _station.find_child(GATE + "_holds", true, false) as StaticBody3D
	if gate != null and wall != null:
		_make_usable(Thing.STAFF_GATE, wall, gate)


func _build_tap() -> void:
	var basin: MeshInstance3D = _station.find_child(BASIN, true, false) as MeshInstance3D
	var tap: MeshInstance3D = MeshCut.take(basin, basin, TAP, "Tap") if basin != null else null
	if tap == null:
		return
	var pivot: Node3D = _pivoted(tap, -basin.global_basis.x)
	# The whole basin can be used: the hand goes to its tap.
	var use: Interactable = _make_usable(Thing.TAP, basin.get_node(^"Solid") as StaticBody3D, pivot)
	use.shows = basin
	use.grip = DoorHandle.on(pivot, DoorHandle.Kind.RAIL, Transform3D.IDENTITY, true)
	_build_water(basin)


## Away from the middle of a pump, straight along or across the shop: the way a nozzle comes off (world, level).
func _outwards(at: Vector3, middle: Vector3) -> Vector3:
	var off: Vector3 = at - _station.to_global(middle)
	var along: Vector3 = _shop_way(Vector3.RIGHT)
	return along * signf(off.dot(along))


func _shop_way(way: Vector3) -> Vector3:
	return (_station.global_basis * YardProps.shop_frame().basis * way).normalized()


## A cut-out piece under a node of its own in its middle, whose +Z is `out`: so it can be moved and taken hold of.
func _pivoted(piece: MeshInstance3D, out: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = piece.name + "Pivot"
	add_child(pivot)
	pivot.global_transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), MeshCut.middle(piece))
	piece.reparent(pivot, true)
	return pivot


## A small thing with a touch box of its own round it, taken by a bar in its middle.
func _add(kind: Thing, node: Node3D, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "%s%d" % [String(Thing.keys()[kind]).to_pascal_case(), things.size()]
	body.collision_layer = VehicleParts.LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_transform = node.global_transform
	var use: Interactable = _make_usable(kind, body, node)
	if kind == Thing.NOZZLE:
		use.grip = DoorHandle.on(node, DoorHandle.Kind.BAR, Transform3D.IDENTITY, true)


## A thing that is a mesh of the map already, with the collision it has.
func _add_whole(kind: Thing, mesh: MeshInstance3D) -> void:
	for body: Node in mesh.find_children("*", "StaticBody3D", true, false):
		_make_usable(kind, body as StaticBody3D, mesh)
		return
	push_error("StationThings: '%s' cannot be touched" % mesh.name)


func _make_usable(kind: Thing, body: StaticBody3D, node: Node3D) -> Interactable:
	var use: Interactable = Graybox.add_interactable(body, PROMPTS[kind])
	use.hand = HANDS[kind]
	use.shows = node
	use.interacted.connect(_on_used.bind(things.size()))
	things.append(use)
	_kinds.append(kind)
	_nodes.append(node)
	_rests.append(node.transform)
	_busy_until.append(0.0)
	_slaps.append(0)
	return use


# ---- the host ----------------------------------------------------------------------------------------------------------

func _on_used(player: Player, index: int) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if not multiplayer.is_server() or now < _busy_until[index]:
		return
	_busy_until[index] = now + LASTS[_kinds[index]]
	var slap: int = _slaps[index]
	_slaps[index] += 1
	_apply_used.rpc(index, slap)
	var words: String = MACHINE_MESSAGES[mini(slap, 1)] if _kinds[index] == Thing.MACHINE else str(MESSAGES.get(_kinds[index], ""))
	if words != "":
		player.show_message(words)


# ---- every peer --------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_used(index: int, slap: int) -> void:
	if index < 0 or index >= _nodes.size():
		return
	var node: Node3D = _nodes[index]
	var rest: Transform3D = _rests[index]
	var at: Vector3 = MeshCut.middle(node as MeshInstance3D) if node is MeshInstance3D else node.global_position
	var tween: Tween = create_tween()
	tween.tween_interval(HAND)
	match _kinds[index]:
		Thing.NOZZLE:
			_lift(tween, node, rest, at)
		Thing.MACHINE:
			_slap(tween, node, rest, at, slap)
		Thing.TAP:
			_run_water(tween, node, rest, at)
		Thing.BELL:
			tween.tween_callback(_hear.bind("counter_bell", at, 0.0))
			tween.tween_property(node, "position:y", rest.origin.y - 0.006, 0.05)
			tween.tween_property(node, "position:y", rest.origin.y, 0.09)
		Thing.OTHER_GOODS:
			tween.tween_callback(_hear.bind("goods_down", at, -8.0))
			_rock(tween, node, rest, Vector3(0.0, 0.03, 0.0), 0.12)
		Thing.STAFF_GATE:
			tween.tween_callback(_hear.bind("lib:door_locked", at, -8.0))
			_rock(tween, node, rest, Vector3(0.0, GATE_JOLT, 0.0), 0.09)


## Off its holder, tipped down, squeezed twice for nothing, and back.
func _lift(tween: Tween, node: Node3D, rest: Transform3D, at: Vector3) -> void:
	var out: Transform3D = rest * Transform3D(Basis(Vector3.RIGHT, NOZZLE_TILT), NOZZLE_OUT)
	tween.tween_callback(_hear.bind("nozzle_lift", at, -2.0))
	tween.tween_property(node, "transform", out, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for squeeze: int in 2:
		tween.tween_callback(_hear.bind("nozzle_dry", at, -4.0))
		tween.tween_property(node, "transform", out * Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3.ZERO), 0.07)
		tween.tween_property(node, "transform", out, 0.16)
	tween.tween_property(node, "transform", rest, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_hear.bind("nozzle_hang", at, -2.0))


## A drinks machine: a button that does nothing; then slaps, and something falls inside and stays there.
func _slap(tween: Tween, node: Node3D, rest: Transform3D, at: Vector3, slap: int) -> void:
	tween.tween_callback(_hear.bind("lib:switch" if slap == 0 else "machine_kick", at, 0.0))
	_rock(tween, node, rest, Vector3(0.0, 0.0, MACHINE_ROCK * (0.35 if slap == 0 else 1.0)), 0.16)
	if slap % 3 == 1:
		tween.tween_callback(_hear.bind("machine_drop", at, -3.0))


## Rusty at first, then clear, then it stops.
func _run_water(tween: Tween, node: Node3D, rest: Transform3D, at: Vector3) -> void:
	tween.tween_callback(_hear.bind("tap_run", at, -4.0))
	tween.tween_property(node, "transform", rest * Transform3D(Basis(Vector3.UP, TAP_TURN), Vector3.ZERO), 0.35)
	tween.tween_callback(_show_water.bind(true))
	var paint: StandardMaterial3D = _water.material_override as StandardMaterial3D
	paint.albedo_color = RUSTY
	tween.tween_property(paint, "albedo_color", WATER, WATER_SECONDS * 0.6)
	tween.tween_interval(WATER_SECONDS * 0.4)
	tween.tween_callback(_show_water.bind(false))
	tween.tween_property(node, "transform", rest, 0.3)


func _show_water(on: bool) -> void:
	_water.visible = on


## A push it gives way to and comes back from, about the bottom of the thing.
func _rock(tween: Tween, node: Node3D, rest: Transform3D, by: Vector3, seconds: float) -> void:
	var box: AABB = (node as MeshInstance3D).mesh.get_aabb()
	var foot: Vector3 = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for step: Vector2 in [Vector2(1.0, 0.3), Vector2(-0.5, 0.35), Vector2(0.0, 0.35)]:
		var turned: Basis = Basis.from_euler(by * step.x)
		tween.tween_property(node, "transform", rest * Transform3D(turned, foot - turned * foot), seconds * step.y)


func _hear(sound: String, at: Vector3, volume_db: float) -> void:
	WorldSfx.play_at(self, sound, at, volume_db, 1.0, 20.0)


func _build_water(basin: Node3D) -> void:
	_water = MeshInstance3D.new()
	_water.name = "Water"
	var stream: CylinderMesh = CylinderMesh.new()
	stream.top_radius = 0.012
	stream.bottom_radius = 0.017
	stream.height = SPOUT.y - BASIN_Y
	stream.radial_segments = 5
	stream.rings = 1
	_water.mesh = stream
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = WATER
	paint.roughness = 0.15
	_water.material_override = paint
	_water.visible = false
	basin.add_child(_water)
	_water.position = Vector3(SPOUT.x, (SPOUT.y + BASIN_Y) / 2.0, SPOUT.z)


## A small brass bell to be struck with the palm.
func _bell() -> Node3D:
	var bell: MeshInstance3D = MeshInstance3D.new()
	bell.name = "CounterBell"
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var profile: Array[Vector2] = [Vector2(0.046, 0.0), Vector2(0.046, 0.008), Vector2(0.04, 0.012), Vector2(0.036, 0.03), Vector2(0.022, 0.042), Vector2(0.006, 0.046), Vector2(0.006, 0.056), Vector2(0.0, 0.058)]
	var sides: int = 10
	for ring: int in profile.size() - 1:
		for side: int in sides:
			var a: float = TAU * side / sides
			var b: float = TAU * (side + 1) / sides
			var corners: Array[Vector3] = [
				Vector3(cos(a) * profile[ring].x, profile[ring].y, sin(a) * profile[ring].x), Vector3(cos(b) * profile[ring].x, profile[ring].y, sin(b) * profile[ring].x),
				Vector3(cos(b) * profile[ring + 1].x, profile[ring + 1].y, sin(b) * profile[ring + 1].x), Vector3(cos(a) * profile[ring + 1].x, profile[ring + 1].y, sin(a) * profile[ring + 1].x),
			]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[corner])
	tool.generate_normals()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = BRASS
	paint.metallic = 0.6
	paint.roughness = 0.35
	bell.mesh = tool.commit()
	bell.material_override = paint
	add_child(bell)
	bell.position = BELL_AT
	return bell
