class_name FarmPickup
extends Node3D
## The farmer's truck of chapter 2 (docs/story/SCRIPT_2026-12-16.md): under a tarp by the garage, without a battery, a
## belt and the keys and with a flat tyre. The team lifts the tarp, sees what is missing and puts the parts in, in any
## order. It is a `Vehicle` (seats, ignition, petrol) in the artist's body; the host decides every step.

signal uncovered
signal part_installed(part: StringName)
signal engine_started
signal cranked

## Beside the garage on the gravel, nose to the gate (the map has it inside, the script wants it seen from the yard).
const AT: Vector3 = Vector3(105.5, 0.05, -70.0)
const YAW: float = -PI / 2.0
## The roof of the cab is at 1.95 m: without this the driver looks out over it.
const EYE_DROP: float = 0.25
const DEEP_RUTS_X: float = 140.0
const SIZE: Vector3 = Vector3(2.1, 1.3, 4.9)
## Two in the cab, two in the open back.
const SEATS: Array[Vector3] = [Vector3(-0.45, 0.35, -0.25), Vector3(0.45, 0.35, -0.25), Vector3(-0.5, 0.75, 1.5), Vector3(0.5, 0.75, 1.5)]
const POINTS: Dictionary[int, Vector3] = {
	FarmsteadRules.Step.JACK_UP: Vector3(-1.2, 0.35, -0.95), FarmsteadRules.Step.WHEEL_OFF: Vector3(-1.2, 0.45, -1.7),
	FarmsteadRules.Step.WHEEL_ON: Vector3(-1.2, 0.45, -1.7), FarmsteadRules.Step.JACK_DOWN: Vector3(-1.2, 0.35, -0.95),
	FarmsteadRules.Step.BATTERY: Vector3(0.5, 1.0, -2.55), FarmsteadRules.Step.BELT: Vector3(-0.4, 1.0, -2.55),
	FarmsteadRules.Step.KEYS: Vector3(-1.2, 1.25, -0.1),
}
const PROMPTS: Dictionary[int, String] = {
	FarmsteadRules.Step.JACK_UP: "N2_PROMPT_JACK_UP", FarmsteadRules.Step.WHEEL_OFF: "F2_PROMPT_WHEEL_OFF",
	FarmsteadRules.Step.WHEEL_ON: "N2_PROMPT_WHEEL", FarmsteadRules.Step.JACK_DOWN: "N2_PROMPT_JACK_DOWN",
	FarmsteadRules.Step.BATTERY: "N2_PROMPT_BATTERY", FarmsteadRules.Step.BELT: "F2_PROMPT_BELT", FarmsteadRules.Step.KEYS: "F2_PROMPT_KEYS",
}
const TARP_SECONDS: float = 1.5
## The tarp along the truck: z and how high it lies there.
const TARP_LINE: Array[Vector2] = [
	Vector2(-2.7, 1.3), Vector2(-1.35, 1.42), Vector2(-0.85, 2.4), Vector2(0.75, 2.42), Vector2(1.0, 1.5), Vector2(2.7, 1.35),
]
const TARP_HALF: float = 1.2
const TARP_FLARE: float = 1.45
const TARP_HEM: float = 0.22

var vehicle: Vehicle
var done: Dictionary = {}
var is_covered: bool = true
var shotgun: WorldItem
var shells: Array[WorldItem] = []

var _points: Dictionary[int, RepairPoint] = {}
var _tarp: MeshInstance3D
var _tarp_point: RepairPoint
var _search: RepairPoint
var _level: Node3D


static func create(level: Node3D, body: MeshInstance3D, cloth: Material) -> FarmPickup:
	var pickup: FarmPickup = FarmPickup.new()
	pickup.name = "Pickup"
	pickup._level = level
	level.add_child(pickup)
	pickup._build(body, cloth)
	return pickup


func _build(body: MeshInstance3D, cloth: Material) -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)
	vehicle = Vehicle.create(Vehicle.Kind.CAR, true)
	vehicle.name = "Truck"
	vehicle.own_body = Node3D.new()
	vehicle.own_body.add_child(body)
	# The artist's front is +X, a vehicle's is -Z.
	body.rotation.y = PI / 2.0
	_clear_the_glass(body)
	vehicle.own_size = SIZE
	vehicle.cab_eye_drop = EYE_DROP
	# The smoke is not lit: light grey would glow at night.
	vehicle.exhaust_color = Color(0.1, 0.1, 0.12, 0.5)
	vehicle.seat_offsets = SEATS.duplicate()
	vehicle.transform = Transform3D(Basis(Vector3.UP, YAW), AT)
	# Past the gate the ruts are deep: the last look back has time before the ground ends.
	vehicle.surface_probe = func(at: Vector3) -> StringName: return &"deep_ruts" if at.x > DEEP_RUTS_X else &"grass"
	vehicle.can_start = func() -> bool: return FarmsteadRules.is_complete(done)
	_level.add_child(vehicle)
	vehicle.set_multiplayer_authority(1)
	vehicle.fuel.litres = FarmsteadRules.PETROL_LITRES
	vehicle.coughs_left = FarmsteadRules.COUGHS
	vehicle.engine_changed.connect(_on_engine)
	vehicle.parts_changed.connect(_on_parts_changed)
	_tarp = MeshInstance3D.new()
	_tarp.name = "Tarp"
	_tarp.mesh = _tarp_mesh()
	_tarp.material_override = cloth
	vehicle.add_child(_tarp)
	_tarp_point = VehicleParts.hold_pad(vehicle, "TarpPad", Vector3(3.0, 1.6, 5.5), Vector3(0.0, 1.0, 0.0), "F2_PROMPT_TARP", TARP_SECONDS,
		func(_player: Player) -> void: _apply_uncovered.rpc())
	for step: int in POINTS:
		_build_point(step)
	_search = VehicleParts.hold_pad(vehicle, "SearchPad", Vector3(0.4, 0.5, 0.6), Vector3(1.2, 1.25, -0.1), "PROMPT_SEARCH",
		VehicleRules.SEARCH_HOLD, vehicle.search_cabin)
	_stash()
	_refresh()


func _build_point(step: int) -> void:
	var point: RepairPoint = VehicleParts.hold_pad(vehicle, "Step%d" % step, Vector3(0.45, 0.6, 0.7), POINTS[step], PROMPTS[step],
		FarmsteadRules.HOLD_SECONDS[step as FarmsteadRules.Step], complete_step.bind(step))
	point.assisted = step in [FarmsteadRules.Step.WHEEL_OFF, FarmsteadRules.Step.WHEEL_ON]
	point.noise_radius = FarmsteadRules.STEP_NOISE[step as FarmsteadRules.Step]
	point.needs_message = "F2_MSG_NEED"
	point.may_start = _may_start.bind(step)
	var needed: ItemData = item_for(step)
	if needed != null and needed.is_heavy:
		point.needs_in_hands = needed
	else:
		point.needs_in_slots = needed
	_points[step] = point


## The cut-out glass of the map is a chequered wall from the driver's seat: here it is thin and clear.
static func _clear_the_glass(body: MeshInstance3D) -> void:
	var clear: StandardMaterial3D = StandardMaterial3D.new()
	clear.albedo_color = Color(0.55, 0.66, 0.7, 0.1)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.roughness = 1.0
	for surface: int in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(surface).resource_name.contains("glass"):
			body.set_surface_override_material(surface, clear)


## The farmer's shotgun under the seat, with shells: what the next chapters start with, if it was found.
func _stash() -> void:
	var at: Vector3 = vehicle.transform * Vector3(0.4, 0.8, -0.2)
	shotgun = ShotgunState.place(_level, "Shotgun", at, 2)
	vehicle.stash_in_cabin(shotgun)
	for index: int in 4:
		var shell: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
		shell.name = "Shell%d" % index
		shell.data = N2Items.data("shell")
		shell.position = at + Vector3(0.1 * index, 0.0, 0.0)
		_level.add_child(shell)
		shells.append(shell)
		vehicle.stash_in_cabin(shell)


## The shells for the next chapter: in the gun and loose, if the gun was found.
func spare_shells() -> int:
	if not vehicle.cabin_searched:
		return 0
	var count: int = ShotgunState.of(shotgun).loaded
	for shell: WorldItem in shells:
		if shell.state != WorldItem.State.CONSUMED:
			count += 1
	return count


## What a step needs: in the hands if it is heavy, else in a pocket. Null: nothing.
static func item_for(step: int) -> ItemData:
	match step:
		FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.JACK_DOWN:
			return N2Items.data("jack")
		FarmsteadRules.Step.WHEEL_ON:
			return N2Items.data("uaz_wheel")
		FarmsteadRules.Step.BATTERY:
			return N2Items.data("car_battery")
		FarmsteadRules.Step.BELT:
			return N2Items.data("fan_belt")
		FarmsteadRules.Step.KEYS:
			return N2Items.data("car_keys")
	return null


func parts() -> int:
	return FarmsteadRules.parts_in(done).size()


func _may_start(player: Player, step: int) -> bool:
	var why: String = FarmsteadRules.refusal(step as FarmsteadRules.Step, done)
	if why != "":
		player.show_message(why)
	return why == ""


## Host: a hold ran out. The part is used up, the jack is not.
func complete_step(player: Player, step: int) -> void:
	if not multiplayer.is_server() or is_covered or FarmsteadRules.refusal(step as FarmsteadRules.Step, done) != "":
		return
	var needed: ItemData = item_for(step)
	if needed != null:
		var item: WorldItem = player.inventory.find_item(needed)
		if item == null:
			player.show_message("F2_MSG_NEED")
			return
		if not step in [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.JACK_DOWN]:
			item._apply_consumed.rpc()
	_apply_step.rpc(step)


@rpc("authority", "call_local", "reliable")
func _apply_step(step: int) -> void:
	done[step] = true
	_refresh()
	Sfx.play_at(self, "hit_metal", vehicle.global_position + Vector3.UP, -4.0, 1.1, 20.0)
	for part: StringName in FarmsteadRules.PARTS:
		if int(FarmsteadRules.PARTS[part]) == step:
			part_installed.emit(part)


@rpc("authority", "call_local", "reliable")
func _apply_uncovered() -> void:
	if not is_covered:
		return
	is_covered = false
	_refresh()
	VehSfx.play_at(self, "rummage", vehicle.global_position + Vector3.UP, 0.0, 0.8, 12.0)
	uncovered.emit()


func _on_engine(state: int) -> void:
	if state == Vehicle.EngineState.CRANKING:
		cranked.emit()
	elif state == Vehicle.EngineState.RUNNING:
		engine_started.emit()
	_refresh()


func _on_parts_changed() -> void:
	if _search != null:
		_refresh()


## Only what can be done now can be aimed at: the tarp first, then the step of the wheel that is next.
func _refresh() -> void:
	_tarp.visible = is_covered
	_enable(_tarp_point, is_covered)
	_enable(_search, not is_covered and not vehicle.cabin_searched)
	for step: int in _points:
		var place: int = FarmsteadRules.WHEEL_STEPS.find(step)
		var is_next: bool = place <= 0 or done.has(int(FarmsteadRules.WHEEL_STEPS[place - 1]))
		_enable(_points[step], not is_covered and is_next and not done.has(step))


static func _enable(point: RepairPoint, on: bool) -> void:
	point.collision_layer = VehicleParts.LAYER if on else 0


## The line of the notebook: what is in and what is not.
func checklist() -> Dictionary:
	var codes: Dictionary = {}
	var there: Array[StringName] = FarmsteadRules.parts_in(done)
	for part: StringName in FarmsteadRules.PARTS:
		codes[String(part)] = "[x]" if there.has(part) else "[ ]"
	return codes


static func _tarp_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var rows: Array[PackedVector3Array] = []
	for at: Vector2 in TARP_LINE:
		rows.append(PackedVector3Array([
			Vector3(-TARP_FLARE, TARP_HEM, at.x), Vector3(-TARP_HALF, at.y, at.x), Vector3(TARP_HALF, at.y, at.x), Vector3(TARP_FLARE, TARP_HEM, at.x),
		]))
	for index: int in rows.size() - 1:
		for side: int in 3:
			_quad(tool, rows[index][side], rows[index][side + 1], rows[index + 1][side + 1], rows[index + 1][side])
	_quad(tool, rows[0][3], rows[0][2], rows[0][1], rows[0][0])
	var last: PackedVector3Array = rows[rows.size() - 1]
	_quad(tool, last[0], last[1], last[2], last[3])
	tool.generate_normals()
	return tool.commit()


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.set_uv(Vector2(corner.z, corner.x + corner.y))
		tool.add_vertex(corner)


# ---- checkpoints and late peers ---------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"covered": is_covered, "steps": done.keys()}


func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		var steps: Array = state.get("steps", []) if state.get("steps") is Array else []
		_apply_all.rpc(str(state.get("covered", true)) == "true", steps)
		# The vehicle puts its own count back; a reload always starts with a cold engine.
		vehicle.set_deferred(&"coughs_left", FarmsteadRules.COUGHS)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_all.rpc_id(peer_id, is_covered, done.keys())


@rpc("authority", "call_local", "reliable")
func _apply_all(covered: bool, steps: Array) -> void:
	is_covered = covered
	done.clear()
	for step: Variant in steps:
		done[int(step)] = true
	_refresh()
