class_name FarmPickup
extends Node3D
## The farmer's truck of chapter 2 (docs/story/SCRIPT_2026-12-16.md): under a tarp in the garage, without a battery, a
## belt, the keys and a rear wheel. The team lifts the tarp, sees what is missing and puts the parts in, in any order; each
## of them shows up in its place on the truck. It is a `PickupTruck`; the host decides every step.

signal uncovered
signal part_installed(part: StringName)
signal engine_started
signal cranked

## In the garage over the boarded pit, nose to its chained gate (the artist's `marker_pickup`).
const AT: Vector3 = Vector3(94.4, 0.1, -70.0)
const YAW: float = -PI / 2.0
const DEEP_RUTS_X: float = 140.0
## Where each part goes in: under the bonnet, at the empty hub and the jacking point beside it, at the driver's window, at
## the filler behind the cab on the driver's side.
const POINTS: Dictionary[int, Vector3] = {
	FarmsteadRules.Step.JACK_UP: Vector3(1.05, 0.3, 1.3), FarmsteadRules.Step.WHEEL_ON: Vector3(1.05, 0.4, 1.77),
	FarmsteadRules.Step.JACK_DOWN: Vector3(1.05, 0.3, 1.3), FarmsteadRules.Step.BATTERY: Vector3(-0.44, 0.95, -2.6),
	FarmsteadRules.Step.BELT: Vector3(0.1, 0.95, -2.6), FarmsteadRules.Step.KEYS: Vector3(-1.0, 1.25, -0.2),
	FarmsteadRules.Step.FUEL: Vector3(-1.05, 0.95, 1.0),
}
const PROMPTS: Dictionary[int, String] = {
	FarmsteadRules.Step.JACK_UP: "N2_PROMPT_JACK_UP",
	FarmsteadRules.Step.WHEEL_ON: "N2_PROMPT_WHEEL", FarmsteadRules.Step.JACK_DOWN: "N2_PROMPT_JACK_DOWN",
	FarmsteadRules.Step.BATTERY: "N2_PROMPT_BATTERY", FarmsteadRules.Step.BELT: "F2_PROMPT_BELT", FarmsteadRules.Step.KEYS: "F2_PROMPT_KEYS",
	FarmsteadRules.Step.FUEL: "F2_PROMPT_FUEL",
}
const TARP_SECONDS: float = 1.5
## The tarp along the truck: z and how high it lies there.
const TARP_LINE: Array[Vector2] = [
	Vector2(-2.95, 1.16), Vector2(-1.35, 1.34), Vector2(-0.65, 2.16), Vector2(1.1, 2.16), Vector2(1.4, 1.32), Vector2(2.85, 1.24),
]
const TARP_HALF: float = 1.08
const TARP_FLARE: float = 1.35
const TARP_HEM: float = 0.22

var vehicle: PickupTruck
var done: Dictionary = {}
var is_covered: bool = true
var shotgun: WorldItem
var shells: Array[WorldItem] = []

## Host: the ring of keys is not used up in the lock (it also opens the gate of the yard): the last time it goes in.
var keeps_ring: bool = false

var _points: Dictionary[int, RepairPoint] = {}
var _tarp: MeshInstance3D
var _tarp_point: RepairPoint
var _search: RepairPoint
var _level: Node3D


static func create(level: Node3D, cloth: Material) -> FarmPickup:
	var pickup: FarmPickup = FarmPickup.new()
	pickup.name = "Pickup"
	pickup._level = level
	level.add_child(pickup)
	pickup._build(cloth)
	return pickup


func _build(cloth: Material) -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)
	vehicle = PickupTruck.make()
	vehicle.name = "Truck"
	# The smoke is not lit: light grey would glow at night.
	vehicle.exhaust_color = Color(0.1, 0.1, 0.12, 0.5)
	vehicle.transform = Transform3D(Basis(Vector3.UP, YAW), AT)
	# Past the gate the ruts are deep: the last look back has time before the ground ends.
	vehicle.surface_probe = func(at: Vector3) -> StringName: return &"deep_ruts" if at.x > DEEP_RUTS_X else &"grass"
	vehicle.can_start = func() -> bool: return FarmsteadRules.is_complete(done)
	vehicle.wont_start_message = func() -> String: return FarmsteadRules.wont_start(done)
	_level.add_child(vehicle)
	vehicle.set_multiplayer_authority(1)
	vehicle.coughs_left = FarmsteadRules.COUGHS
	vehicle.engine_changed.connect(_on_engine)
	vehicle.parts_changed.connect(_on_parts_changed)
	_tarp = MeshInstance3D.new()
	_tarp.name = "Tarp"
	_tarp.mesh = _tarp_mesh()
	_tarp.material_override = cloth
	vehicle.add_child(_tarp)
	_tarp_point = VehicleParts.hold_pad(vehicle, "TarpPad", Vector3(2.7, 1.6, 6.0), Vector3(0.0, 1.0, 0.0), "F2_PROMPT_TARP", TARP_SECONDS,
		func(_player: Player) -> void: _apply_uncovered.rpc())
	for step: int in POINTS:
		_build_point(step)
	_search = VehicleParts.hold_pad(vehicle, "SearchPad", Vector3(0.45, 0.6, 0.7), Vector3(1.0, 1.25, 0.72), "PROMPT_SEARCH",
		VehicleRules.SEARCH_HOLD, vehicle.search_cabin)
	_stash()
	_fill()
	_refresh()
	vehicle.body.settle()


func _build_point(step: int) -> void:
	var point: RepairPoint = VehicleParts.hold_pad(vehicle, "Step%d" % step, Vector3(0.45, 0.6, 0.7), POINTS[step], PROMPTS[step],
		FarmsteadRules.HOLD_SECONDS[step as FarmsteadRules.Step], complete_step.bind(step))
	point.assisted = step == FarmsteadRules.Step.WHEEL_ON
	point.noise_radius = FarmsteadRules.STEP_NOISE[step as FarmsteadRules.Step]
	point.needs_message = "F2_MSG_NEED"
	point.may_start = _may_start.bind(step)
	var needed: ItemData = item_for(step)
	if needed != null and needed.is_heavy:
		point.needs_in_hands = needed
	else:
		point.needs_in_slots = needed
	_points[step] = point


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
		FarmsteadRules.Step.JACK_UP:
			return N2Items.data("pickup_jack")
		FarmsteadRules.Step.WHEEL_ON:
			return N2Items.data("pickup_wheel")
		FarmsteadRules.Step.BATTERY:
			return N2Items.data("pickup_battery")
		FarmsteadRules.Step.BELT:
			return N2Items.data("pickup_belt")
		FarmsteadRules.Step.KEYS:
			return N2Items.data("pickup_keys")
		FarmsteadRules.Step.FUEL:
			return N2Items.data("pickup_fuel")
	return null


## The hint for a team that has been stuck on the truck for long (`FarmsteadRules.stuck_hint`).
func stuck_hint() -> String:
	return FarmsteadRules.stuck_hint(done, is_covered)


func parts() -> int:
	return FarmsteadRules.parts_in(done).size()


func _may_start(player: Player, step: int) -> bool:
	var why: String = FarmsteadRules.refusal(step as FarmsteadRules.Step, done)
	if why != "":
		player.show_message(why)
	return why == ""


## Host: a hold ran out. The part is on the truck now (the jack under it), and no longer in anybody's hands.
func complete_step(player: Player, step: int) -> void:
	if not multiplayer.is_server() or is_covered or FarmsteadRules.refusal(step as FarmsteadRules.Step, done) != "":
		return
	var needed: ItemData = item_for(step)
	if needed != null:
		var item: WorldItem = player.inventory.find_item(needed)
		if item == null:
			player.show_message("F2_MSG_NEED")
			return
		# The ring with the key of the yard gate stays with whoever turned the lock.
		if step != FarmsteadRules.Step.KEYS or not keeps_ring:
			item._apply_consumed.rpc()
	_apply_step.rpc(step)


## Host: the farmer has pulled the key out of the lock again (the team is in his basement).
func take_key_out() -> void:
	if multiplayer.is_server():
		_apply_undone.rpc(int(FarmsteadRules.Step.KEYS))


@rpc("authority", "call_local", "reliable")
func _apply_undone(step: int) -> void:
	done.erase(step)
	_refresh()


@rpc("authority", "call_local", "reliable")
func _apply_step(step: int) -> void:
	done[step] = true
	_fill()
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
	_show_parts()


## What is in, as it looks on the truck. The bonnet stands open until there is nothing more to do under it.
func _show_parts() -> void:
	var body: TruckBody = vehicle.body
	body.show_part(&"battery", done.has(FarmsteadRules.Step.BATTERY))
	body.show_part(&"belt", done.has(FarmsteadRules.Step.BELT))
	body.show_part(&"keys", done.has(FarmsteadRules.Step.KEYS))
	body.set_corner(done.has(FarmsteadRules.Step.WHEEL_ON), done.has(FarmsteadRules.Step.JACK_UP) and not done.has(FarmsteadRules.Step.JACK_DOWN))
	var under_the_bonnet: bool = done.has(FarmsteadRules.Step.BATTERY) and done.has(FarmsteadRules.Step.BELT)
	body.hood_wanted = 0.0 if is_covered or under_the_bonnet else 1.0
	vehicle.set_boardable(not is_covered)


## What was in the can, once; before that the tank is dry.
func _fill() -> void:
	if not done.has(FarmsteadRules.Step.FUEL):
		vehicle.fuel.litres = 0.0
	elif vehicle.fuel.litres <= 0.0:
		vehicle.fuel.litres = FarmsteadRules.PETROL_LITRES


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
		if FarmsteadRules.Step.values().has(int(step)):
			done[int(step)] = true
	_fill()
	_refresh()
	vehicle.body.settle()
