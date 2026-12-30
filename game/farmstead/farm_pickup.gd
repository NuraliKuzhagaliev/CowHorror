class_name FarmPickup
extends Node3D
## The farmer's truck of chapter 2 (docs/story/SCRIPT_2026-12-16.md): under a tarp in the garage, without a battery, a
## belt, the keys and a rear wheel. The team lifts the tarp, sees what is missing and puts the parts in, in any order; each
## of them shows up in its place on the truck. It is a `PickupTruck`; the host decides every step.
## Every step is work that is seen while it is done (JobMotion): the heavy parts are brought in by both arms, the jack
## lifts with each stroke, the nuts turn one by one. Half done it stays half done.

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
	FarmsteadRules.Step.JACK_UP: Vector3(1.05, 0.3, 1.3), FarmsteadRules.Step.NUTS: Vector3(1.05, 0.4, 1.77),
	FarmsteadRules.Step.WHEEL_ON: Vector3(1.05, 0.4, 1.77),
	FarmsteadRules.Step.JACK_DOWN: Vector3(1.05, 0.3, 1.3), FarmsteadRules.Step.BATTERY: Vector3(-0.44, 0.95, -2.6),
	FarmsteadRules.Step.BELT: Vector3(0.1, 0.95, -2.6), FarmsteadRules.Step.KEYS: Vector3(-1.0, 1.25, -0.2),
	FarmsteadRules.Step.FUEL: Vector3(-1.05, 0.95, 1.0),
}
const PROMPTS: Dictionary[int, String] = {
	FarmsteadRules.Step.JACK_UP: "N2_PROMPT_JACK_UP", FarmsteadRules.Step.NUTS: "FEEL_PROMPT_NUTS",
	FarmsteadRules.Step.WHEEL_ON: "N2_PROMPT_WHEEL", FarmsteadRules.Step.JACK_DOWN: "N2_PROMPT_JACK_DOWN",
	FarmsteadRules.Step.BATTERY: "N2_PROMPT_BATTERY", FarmsteadRules.Step.BELT: "F2_PROMPT_BELT", FarmsteadRules.Step.KEYS: "F2_PROMPT_KEYS",
	FarmsteadRules.Step.FUEL: "F2_PROMPT_FUEL",
}
const TARP_SECONDS: float = 1.5
## How long the parts of a step take, as shares of it: the part is in its place, then it is made fast.
const WHEEL_ON_HUB: float = 0.24
const BATTERY_IN: float = 0.34
const CAN_TILTED: float = 0.16
const STROKES: int = 5
## Whoever holds the part is no further from its place than this.
const HOLDER_NEAR: float = 3.6
## The can at the filler, tipped over (the truck's own space), and where the empty one is put down.
const CAN_AT: Vector3 = Vector3(-1.66, 1.12, 1.0)
const CAN_TIP: float = deg_to_rad(68.0)
const EMPTY_CAN_AT: Vector3 = Vector3(-1.55, 0.0, 1.75)
const EMPTY_CAN: String = "pickup_fuel"
## The spanner for the rusted nuts: it lies on the floor behind the bare hub (the truck's own space), and stays the team's.
const SPANNER: String = "wrench"
const SPANNER_AT: Vector3 = Vector3(1.5, 0.12, 2.45)
## A nut that breaks loose goes through the hand and the eyes of whoever pulls: the thing in the hand (metres a second),
## the view, the pad.
const CRACK_KICK: Vector3 = Vector3(0.0, -0.9, 0.0)
const CRACK_SHAKE: float = 0.3
const STRAIN_EVERY: float = 0.1
const STRAIN_PAD: float = 0.35

var vehicle: PickupTruck
var done: Dictionary = {}
var is_covered: bool = true


var _points: Dictionary[int, RepairPoint] = {}
var _tarp: TruckTarp
var _tarp_point: RepairPoint
var _empty_can: Node3D
var _nuts: WheelNuts
var _strain_clock: float = 0.0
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
	_tarp = TruckTarp.make(cloth)
	vehicle.add_child(_tarp)
	_tarp_point = VehicleParts.hold_pad(vehicle, "TarpPad", Vector3(2.7, 1.6, 6.0), Vector3(0.0, 1.0, 0.0), "F2_PROMPT_TARP", TARP_SECONDS,
		func(_player: Player) -> void: _apply_uncovered.rpc())
	_tarp_point.moves(_tarp.lay, [JobMotion.beat(0.02, "tarp_pull"), JobMotion.beat(0.94, "tarp_fall")] as Array[JobMotion.Beat])
	_nuts = WheelNuts.make(vehicle, vehicle.body.sprung, TruckBody.HUBS[TruckBody.Corner.REAR_RIGHT])
	add_child(_nuts)
	for step: int in POINTS:
		_build_point(step)
	_points[FarmsteadRules.Step.NUTS].motion.heard.connect(_on_nut_heard)
	_empty_can = PsxMaterial.spawn(N2Items.data(EMPTY_CAN).model, 1.0)
	_empty_can.name = "EmptyCan"
	add_child(_empty_can)
	_empty_can.global_transform = vehicle.global_transform * Transform3D(Basis(Vector3.UP, 0.7), EMPTY_CAN_AT)
	_fill()
	_refresh()
	vehicle.body.settle()


func _build_point(step: int) -> void:
	var point: RepairPoint = VehicleParts.hold_pad(vehicle, "Step%d" % step, Vector3(0.45, 0.6, 0.7), POINTS[step], PROMPTS[step],
		FarmsteadRules.HOLD_SECONDS[step as FarmsteadRules.Step], complete_step.bind(step))
	point.assisted = step == FarmsteadRules.Step.WHEEL_ON
	point.noise_radius = FarmsteadRules.STEP_NOISE[step as FarmsteadRules.Step]
	point.interactable().kneels = step in FarmsteadRules.WHEEL_STEPS
	point.interactable().is_done_with_the_thing = step == FarmsteadRules.Step.NUTS
	point.needs_message = "F2_MSG_NEED" if step != FarmsteadRules.Step.NUTS else "FEEL_MSG_NEED_SPANNER"
	point.may_start = _may_start.bind(step)
	var needed: ItemData = item_for(step)
	if step == FarmsteadRules.Step.NUTS:
		point.needs_in_hands = N2Items.data(SPANNER)
	elif needed != null and needed.is_heavy:
		point.needs_in_hands = needed
	else:
		point.needs_in_slots = needed
	point.moves(_work.bind(step), beats_of(step))
	_points[step] = point


## What is heard of a step, and when.
static func beats_of(step: int) -> Array[JobMotion.Beat]:
	match step:
		FarmsteadRules.Step.JACK_UP:
			return JobMotion.rhythm("jack_stroke", STROKES, 0.06, 0.86)
		FarmsteadRules.Step.NUTS:
			return WheelNuts.beats()
		FarmsteadRules.Step.WHEEL_ON:
			return JobMotion.rhythm_after(JobMotion.beat(WHEEL_ON_HUB, "wheel_set"), "nut_turn", 4, 0.36, 0.9)
		FarmsteadRules.Step.JACK_DOWN:
			return [JobMotion.beat(0.03, "jack_hiss")]
		FarmsteadRules.Step.BATTERY:
			return [JobMotion.beat(BATTERY_IN, "battery_set"), JobMotion.beat(0.6, "battery_clamp"), JobMotion.beat(0.88, "battery_clamp")]
		FarmsteadRules.Step.BELT:
			return JobMotion.rhythm("belt_stretch", 3, 0.28, 0.88)
		FarmsteadRules.Step.KEYS:
			return [JobMotion.beat(0.2, "key_in")]
		FarmsteadRules.Step.FUEL:
			return JobMotion.rhythm_after(JobMotion.beat(0.02, "cap_unscrew"), "veh:glug", 6, CAN_TILTED + 0.06, 0.92)
	return []


## Every peer: what moves on the truck itself while somebody works at a step. What is in the hands: `_process`.
func _work(share: float, step: int) -> void:
	var body: TruckBody = vehicle.body
	match step:
		FarmsteadRules.Step.JACK_UP:
			body.work_the_jack(JobMotion.stroked(share, STROKES), share > 0.0)
		FarmsteadRules.Step.JACK_DOWN:
			body.work_the_jack(1.0 - smoothstep(0.0, 1.0, share))
		FarmsteadRules.Step.BELT:
			# Over one wheel after the other: it comes down on each and is pulled on to the next.
			var left: float = 1.0 - JobMotion.stroked(share, 3)
			body.bring_part(&"belt", share > 0.0, Vector3(0.05 * left, 0.16 * left, -0.05 * left), Vector3(0.0, 0.0, 0.5 * left))
		FarmsteadRules.Step.KEYS:
			body.bring_part(&"keys", share > 0.0, Vector3(0.0, 0.0, 0.07 * (1.0 - smoothstep(0.0, 0.4, share))))


## Every peer: the heavy parts go in from the arms of whoever holds them, for as long as they work.
func _process(delta: float) -> void:
	_undo_the_nuts(delta)
	for step: int in [FarmsteadRules.Step.WHEEL_ON, FarmsteadRules.Step.BATTERY, FarmsteadRules.Step.FUEL]:
		var motion: JobMotion = _points[step].motion
		if not motion.is_working():
			continue
		var holder: Player = _holder_of(item_for(step), _points[step].global_position)
		if holder != null:
			_bring(holder, step, motion.share)
	for step: int in [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.BELT, FarmsteadRules.Step.KEYS]:
		var holder: Player = _holder_of(item_for(step), _points[step].global_position) if _points[step].motion.is_working() else null
		if holder != null:
			holder.animator.lay_by()


## The spanner on the nut and the hand on the spanner; the nuts are where the work has got them to.
func _undo_the_nuts(delta: float) -> void:
	var motion: JobMotion = _points[FarmsteadRules.Step.NUTS].motion
	var is_off: bool = done.has(int(FarmsteadRules.Step.NUTS))
	var holder: Player = _holder_of(N2Items.data(SPANNER), _points[FarmsteadRules.Step.NUTS].global_position) if motion.is_working() and not is_off else null
	_nuts.show_share(1.0 if is_off else motion.share, holder != null)
	if holder == null:
		return
	holder.animator.offer(_nuts.spanner(), 1.0)
	_strain_clock -= delta
	var strain: float = WheelNuts.strain(motion.share)
	if strain > 0.0 and _strain_clock <= 0.0:
		_strain_clock = STRAIN_EVERY
		HandFeel.rumble(holder, strain * STRAIN_PAD, 0.0, STRAIN_EVERY * 1.3)


## Every peer: a nut has broken loose. Whoever pulled feels it.
func _on_nut_heard(one: JobMotion.Beat) -> void:
	if one.sound != "nut_crack":
		return
	var holder: Player = _holder_of(N2Items.data(SPANNER), _points[FarmsteadRules.Step.NUTS].global_position)
	if holder != null:
		holder.animator.jolt(CRACK_KICK)
	if holder != null and holder.is_multiplayer_authority():
		holder.shake(CRACK_SHAKE)
		HandFeel.rumble(holder, 0.3, 0.8, 0.12)


func _bring(holder: Player, step: int, share: float) -> void:
	var truck: Transform3D = vehicle.body.frame()
	match step:
		FarmsteadRules.Step.WHEEL_ON:
			# Lying flat as an item, it stands on its hub; with each nut it is turned a little.
			var turned: float = (JobMotion.stroked(clampf((share - WHEEL_ON_HUB) / (1.0 - WHEEL_ON_HUB), 0.0, 1.0), 4) * 4.0) * 0.22
			var hub: Transform3D = Transform3D(Basis(Vector3.BACK, -PI / 2.0) * Basis(Vector3.UP, turned), TruckBody.HUBS[TruckBody.Corner.REAR_RIGHT] + Vector3.UP * TruckBody.JACKED)
			holder.animator.offer(vehicle.global_transform * hub, share / WHEEL_ON_HUB)
		FarmsteadRules.Step.BATTERY:
			var down: float = smoothstep(0.35, 1.0, share / BATTERY_IN)
			var place: Transform3D = Transform3D(truck.basis, vehicle.body.part_middle(&"battery") + Vector3.UP * 0.24 * (1.0 - down))
			holder.animator.offer(place, share / BATTERY_IN * 2.0)
		FarmsteadRules.Step.FUEL:
			var tip: float = smoothstep(CAN_TILTED * 0.5, CAN_TILTED * 1.4, share) * CAN_TIP * (1.0 - smoothstep(0.95, 1.0, share))
			var can: Transform3D = Transform3D(Basis(Vector3.BACK, -tip) * Basis(Vector3.UP, 0.0), CAN_AT)
			holder.animator.offer(truck * can, share / CAN_TILTED * 1.6)


## Who holds a part near a place; null when nobody does.
func _holder_of(part: ItemData, near: Vector3) -> Player:
	for player: Player in Graybox.players(get_tree()):
		var item: WorldItem = player.inventory.held_item()
		if item != null and item.data == part and player.global_position.distance_to(near) < HOLDER_NEAR:
			return player
	return null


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
func stuck_hint(carried: Array[StringName] = []) -> String:
	return FarmsteadRules.stuck_hint(done, is_covered, carried)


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
	for part: StringName in FarmsteadRules.PARTS:
		if int(FarmsteadRules.PARTS[part]) == step:
			part_installed.emit(part)


@rpc("authority", "call_local", "reliable")
func _apply_uncovered() -> void:
	if not is_covered:
		return
	is_covered = false
	_refresh()
	uncovered.emit()


## The tarpaulin's own.
func cloth() -> Material:
	return _tarp.material_override


func _on_engine(state: int) -> void:
	if state == Vehicle.EngineState.CRANKING:
		cranked.emit()
	elif state == Vehicle.EngineState.RUNNING:
		engine_started.emit()
	_refresh()


## Only what can be done now can be aimed at: the tarp first, then the step of the wheel that is next.
func _refresh() -> void:
	_leave_the_tarp(not is_covered)
	_enable(_tarp_point, is_covered)
	_empty_can.visible = done.has(FarmsteadRules.Step.FUEL)
	for step: int in _points:
		var place: int = FarmsteadRules.WHEEL_STEPS.find(step)
		var is_next: bool = place <= 0 or done.has(int(FarmsteadRules.WHEEL_STEPS[place - 1]))
		_enable(_points[step], not is_covered and is_next and not done.has(step))
	_show_parts()


## Off the truck the tarp lies in a heap where the truck stood, and does not drive along.
func _leave_the_tarp(off: bool) -> void:
	_tarp.lay(1.0 if off else 0.0)
	var home: Node = self if off else vehicle
	if _tarp.get_parent() != home:
		_tarp.reparent(home, true)
	if not off:
		_tarp.transform = Transform3D.IDENTITY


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
	if done.has(int(FarmsteadRules.Step.WHEEL_ON)) or done.has(int(FarmsteadRules.Step.JACK_DOWN)):
		# A save from before there were nuts.
		done[int(FarmsteadRules.Step.NUTS)] = true
	for point: RepairPoint in _points.values():
		point.start_over()
	_tarp_point.start_over()
	_fill()
	_refresh()
	vehicle.body.settle()
