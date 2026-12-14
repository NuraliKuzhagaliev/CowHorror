class_name N2Repair
extends Node
## The UAZ of chapter 2 and its repair as a co-op task (docs/story/NEW_MECHANICS.md M11), on the real vehicle systems of
## work package C: `Vehicle` (engine, ignition held in the driver's seat, fuel, hood, cabin search), `RepairPoint` (hold,
## assisted nuts) and `FuelCan` (petrol poured at the filler cap). Four parts in any order; the wheel steps in order; the
## battery and the rotor need the hood open. Items are consumed only when their step succeeds. The host decides.
## The petrol part is done when the tank gets petrol (the vehicle's own pour), not by a point of ours.

signal step_done(step: int)
signal part_installed(part: StringName)
signal all_parts_installed
signal engine_started
signal engine_stalled

## Local to the car (x right, y up, -z forward): where the points of the repair stand.
const POINT_AT: Dictionary[int, Vector3] = {
	N2Rules.Step.JACK_UP: Vector3(-1.5, 0.35, 0.3),
	N2Rules.Step.PULL_BLOCK: Vector3(-1.5, 0.2, -2.4),
	N2Rules.Step.WHEEL_ON: Vector3(-1.5, 0.5, -1.0),
	N2Rules.Step.NUTS: Vector3(-1.5, 0.5, -1.7),
	N2Rules.Step.JACK_DOWN: Vector3(-1.5, 0.2, 0.9),
	N2Rules.Step.BATTERY: Vector3(-0.7, 1.0, -2.35),
	N2Rules.Step.ROTOR: Vector3(0.4, 1.0, -2.35),
}
const PROMPTS: Dictionary[int, String] = {
	N2Rules.Step.JACK_UP: "N2_PROMPT_JACK_UP", N2Rules.Step.PULL_BLOCK: "N2_PROMPT_BLOCK", N2Rules.Step.WHEEL_ON: "N2_PROMPT_WHEEL",
	N2Rules.Step.NUTS: "N2_PROMPT_NUTS", N2Rules.Step.JACK_DOWN: "N2_PROMPT_JACK_DOWN", N2Rules.Step.BATTERY: "N2_PROMPT_BATTERY",
	N2Rules.Step.ROTOR: "N2_PROMPT_ROTOR",
}

var vehicle: Vehicle
var done: Dictionary = {}
var running: bool = false
var points: Dictionary[int, RepairPoint] = {}
var shotgun: WorldItem
var shells: Array[WorldItem] = []

var _b: GrayBuilder
var _level: Node3D
var _fx: Dictionary[StringName, MeshInstance3D] = {}


func build(level: Node3D, builder: GrayBuilder) -> void:
	_level = level
	_b = builder
	_build_vehicle()
	_build_fx()
	_build_points()
	_stash_cab()
	_refresh()


func _build_vehicle() -> void:
	vehicle = Vehicle.create(Vehicle.Kind.CAR, true)
	vehicle.name = "Uaz"
	vehicle.transform = Transform3D(Basis(Vector3.UP, N2Rules.CAR_YAW), N2Rules.CAR_AT + Vector3(0.0, 0.05, 0.0))
	vehicle.surface_probe = N2Rules.surface_at
	vehicle.can_start = is_complete
	_level.add_child(vehicle)
	vehicle.set_multiplayer_authority(1)
	vehicle.fuel.litres = 0.0
	vehicle.engine_changed.connect(_on_engine_changed)
	vehicle.fuel.changed.connect(_on_litres_changed)


func _build_fx() -> void:
	_fx[&"gap"] = _b.decor(vehicle, Vector3(0.3, 0.8, 0.8), Vector3(-0.98, 0.4, -1.3), Color(0.02, 0.02, 0.03), "WheelGap")
	_fx[&"block"] = _b.decor(vehicle, Vector3(0.5, 0.4, 0.5), Vector3(-1.1, 0.2, -2.0), Color(0.55, 0.52, 0.45), "Block")
	_fx[&"block2"] = _b.decor(vehicle, Vector3(0.5, 0.5, 0.5), Vector3(-1.1, 0.25, 0.4), Color(0.55, 0.52, 0.45), "BlockRear")
	_fx[&"jack"] = _b.decor(vehicle, Vector3(0.3, 0.6, 0.3), Vector3(-1.0, 0.3, 0.3), Color(0.75, 0.45, 0.1), "JackFx")
	_fx[&"wheel"] = _b.decor(vehicle, Vector3(0.3, 0.8, 0.8), Vector3(-1.0, 0.4, -1.3), Color(0.08, 0.08, 0.09), "WheelOn")
	_fx[&"battery"] = _b.decor(vehicle, Vector3(0.35, 0.25, 0.25), Vector3(-0.5, 0.95, -1.9), Color(0.1, 0.12, 0.3), "BatteryFx")
	_fx[&"rotor"] = _b.decor(vehicle, Vector3(0.12, 0.12, 0.12), Vector3(0.2, 0.95, -1.7), Color(0.45, 0.28, 0.12), "RotorFx")


func _world(local: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, N2Rules.CAR_YAW), N2Rules.CAR_AT) * local


func _build_points() -> void:
	for step: int in POINT_AT:
		var point: RepairPoint = RepairPoint.new()
		point.name = "Step%d" % step
		point.prompt_key = PROMPTS[step]
		point.seconds = N2Rules.HOLD_SECONDS[step as N2Rules.Step]
		point.assisted = step == N2Rules.Step.NUTS
		point.size = Vector3(0.35, 0.35, 0.35)
		point.noise_radius = N2Rules.STEP_NOISE[step as N2Rules.Step]
		point.needs_message = "N2_MSG_NEED_TOOL"
		point.may_start = _may_start.bind(step)
		match step:
			N2Rules.Step.JACK_UP, N2Rules.Step.JACK_DOWN:
				point.needs_in_slots = N2Items.data("jack")
			N2Rules.Step.WHEEL_ON:
				point.needs_in_hands = N2Items.data("uaz_wheel")
			N2Rules.Step.NUTS:
				point.needs_in_slots = N2Items.data("lug_wrench")
			N2Rules.Step.BATTERY:
				point.needs_in_hands = N2Items.car_battery()
			N2Rules.Step.ROTOR:
				point.needs_in_slots = N2Items.data("rotor")
		point.position = _world(POINT_AT[step])
		_level.add_child(point)
		point.completed.connect(_on_point_completed.bind(step))
		points[step] = point


## The shotgun with two shells in it and four loose shells wait under the rear seat (the rear window pad, hold 2 s).
func _stash_cab() -> void:
	var at: Vector3 = _world(Vector3(1.0, 0.8, 1.2))
	shotgun = ShotgunState.place(_level, "Shotgun", at, 2)
	vehicle.stash_in_cabin(shotgun)
	for index: int in 4:
		var shell: WorldItem = _b.item("Shell%d" % index, N2Items.data("shell"), at + Vector3(0.1 * index, 0.0, 0.0))
		shells.append(shell)
		vehicle.stash_in_cabin(shell)


# ---- rules (host) ----------------------------------------------------------------------------------

## `RepairPoint.may_start`: the order of the steps and the hood; says why itself.
func _may_start(player: Player, step: int) -> bool:
	var why: String = N2Rules.refusal(step as N2Rules.Step, done, vehicle.hood_open)
	if why != "":
		player.show_message(why)
	return why == ""


## Everything the engine needs: the four parts in (the petrol is in the tank when the part is done).
func can_start() -> bool:
	return is_complete() and vehicle.fuel.litres > 0.0 and not vehicle.is_wrecked


func is_complete() -> bool:
	return N2Rules.missing_parts(done).is_empty()


func _on_point_completed(player: Player, step: int) -> void:
	complete_step(step, player)


## Host: a hold ran out. The step happens only when its rules hold; the item of the step is consumed then.
func complete_step(step: int, player: Player) -> bool:
	if not multiplayer.is_server() or running:
		return false
	var why: String = N2Rules.refusal(step as N2Rules.Step, done, vehicle.hood_open)
	if why != "":
		player.show_message(why)
		return false
	var needed: ItemData = _consumed_item(step)
	if needed != null:
		var item: WorldItem = player.inventory.find_item(needed) if player.inventory != null else null
		if item == null:
			player.show_message("N2_MSG_NEED_TOOL")
			return false
		item._apply_consumed.rpc()
	_apply_step.rpc(step)
	_update_notebook()
	return true


## The item a step uses up (null: a tool that stays).
func _consumed_item(step: int) -> ItemData:
	match step:
		N2Rules.Step.WHEEL_ON:
			return N2Items.data("uaz_wheel")
		N2Rules.Step.BATTERY:
			return N2Items.car_battery()
		N2Rules.Step.ROTOR:
			return N2Items.data("rotor")
	return null


## Host: the vehicle's own pour put petrol in the tank: that is the petrol part.
func _on_litres_changed(litres: float) -> void:
	if multiplayer.is_server() and litres > 0.0 and not bool(done.get(N2Rules.Step.PETROL, false)):
		_apply_step.rpc(N2Rules.Step.PETROL)
		_update_notebook()


@rpc("authority", "call_local", "reliable")
func _apply_step(step: int) -> void:
	var was_installed: Array[StringName] = N2Rules.parts_installed(done)
	done[step] = true
	_refresh()
	step_done.emit(step)
	for part: StringName in N2Rules.parts_installed(done):
		if not was_installed.has(part):
			part_installed.emit(part)
	if was_installed.size() < N2Rules.PARTS.size() and is_complete():
		if multiplayer.is_server():
			vehicle.note_repaired()
		all_parts_installed.emit()


# ---- the engine (the vehicle's own: hold E in the driver's seat) --------------------------------------

func _on_engine_changed(state: int) -> void:
	var was: bool = running
	running = state == Vehicle.EngineState.RUNNING
	_refresh()
	if running and not was:
		engine_started.emit()
	elif state == Vehicle.EngineState.STALLED and was:
		engine_stalled.emit()


## Host: the petrol is gone. The vehicle sputters for 2 s (its speed fades) and the engine dies.
func stall() -> void:
	if multiplayer.is_server() and running:
		vehicle.fuel.floor_litres = 0.0
		vehicle.fuel.burn(vehicle.fuel.litres + 1.0)


# ---- shown state -------------------------------------------------------------------------------------

func _refresh() -> void:
	if _fx.is_empty():
		return
	var jack_up: bool = bool(done.get(N2Rules.Step.JACK_UP, false))
	var jack_down: bool = bool(done.get(N2Rules.Step.JACK_DOWN, false))
	_fx[&"gap"].visible = not bool(done.get(N2Rules.Step.WHEEL_ON, false))
	_fx[&"wheel"].visible = bool(done.get(N2Rules.Step.WHEEL_ON, false))
	_fx[&"block"].visible = not bool(done.get(N2Rules.Step.PULL_BLOCK, false))
	_fx[&"block2"].visible = not jack_down
	_fx[&"jack"].visible = jack_up and not jack_down
	_fx[&"battery"].visible = bool(done.get(N2Rules.Step.BATTERY, false))
	_fx[&"rotor"].visible = bool(done.get(N2Rules.Step.ROTOR, false))
	for step: int in points:
		var open: bool = not bool(done.get(step, false)) and not running
		points[step].visible = open
		points[step].collision_layer = VehicleParts.LAYER if open else 0


## The notebook's live checklist (M11.1): a tick for every part that is in.
func _update_notebook() -> void:
	if Notebook.current == null or not multiplayer.is_server():
		return
	Notebook.current.set_page("n2_car", "N2_NOTE_CAR_TITLE", "N2_NOTE_CAR_TEXT", checklist_codes())


func checklist_codes() -> Dictionary:
	var codes: Dictionary = {}
	for part: StringName in N2Rules.PARTS:
		codes[String(part)] = "[x]" if N2Rules.part_done(part, done) else "[ ]"
	return codes


# ---- checkpoints ------------------------------------------------------------------------------------

## The vehicle saves itself (position, fuel, hood, coughs); this saves which steps are done and whether it ran on the road.
func get_state() -> Dictionary:
	var steps: Array = []
	for step: int in done:
		if bool(done[step]):
			steps.append(step)
	return {"steps": steps, "running": running and N2Rules.surface_at(vehicle.global_position) == &"road"}


func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var steps: Array = state.get("steps", []) if state.get("steps") is Array else []
	_apply_all.rpc(steps)
	if is_complete():
		vehicle.note_repaired()
	if str(state.get("running", false)) == "true":
		_run_again.call_deferred()


@rpc("authority", "call_local", "reliable")
func _apply_all(steps: Array) -> void:
	done.clear()
	for step: Variant in steps:
		done[int(step)] = true
	_refresh()
	_update_notebook()


## A checkpoint on the road restores the engine running (the vehicle restores it off; wait for that first).
func _run_again() -> void:
	await get_tree().create_timer(0.5).timeout
	vehicle.set_engine(Vehicle.EngineState.RUNNING)
