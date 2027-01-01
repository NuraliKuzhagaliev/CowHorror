class_name Vehicle
extends CharacterBody3D
## An arcade bike or car (docs/ROADMAP.md Stage 8): no wheel physics, just speed, steering and
## gravity, so it behaves the same everywhere. The driver's peer is the authority and sends the
## pose; everyone else smooths it. Passengers are carried by their own peer, seat by seat.
## E on it sits you in the first free seat; Interact while riding gets you off.
## Seats belong to the host alone: a peer asks, the host decides and tells everybody, and every peer
## makes its own rider agree with the host's list (a rider the list does not name stands up).

enum Kind { BIKE, CAR }

## A broken bike lies on its side: the turn of its model (radians).
const LIE_ANGLE: float = 1.35
## ... and its front wheel turned aside.
const LYING_WHEEL: float = 0.9
const BIKE_MODEL: PackedScene = preload("res://assets/models/vehicles/bicycle.glb")
const CAR_MODEL: PackedScene = preload("res://assets/models/vehicles/car.glb")

const GRAVITY: float = 20.0
## Below this height a vehicle is out of the world and is put back where it last stood on a floor.
const VOID_Y: float = -50.0
## A head-on hit on the invisible map wall throws the vehicle back with this share of its speed.
const BOUNDS_BOUNCE: float = 0.2
const SEND_EVERY_TICKS: int = 2
## One that nobody drives and that stands is moved only every so many ticks.
const REST_TICKS: int = 8
const SMOOTHING: float = 12.0
const EXIT_DISTANCE: float = 1.7
const NOISE_EVERY: float = 0.5
## Below this speed a head-on hit is only a bump.
const CRASH_SPEED: float = 9.0
## A bike rolls up anything this low (a kerb, the lip of a slab) instead of hitting it, and loses a little speed.
const STEP_HEIGHT: float = 0.3
const STEP_PROBE: float = 0.2
const STEP_SPEED_KEPT: float = 0.93
## Running a monster down: above this speed a hit stuns it and dents the vehicle.
const RAM_SPEED: float = 6.0
const RAM_REACH: float = 2.3
const RAM_STUN_SECONDS: float = 3.0
## MC section 10.2: each Zorka ram costs a quarter of the car; four rams are a crash.
const RAM_DAMAGE: float = 25.0
const RAMS_TO_CRASH: int = 4
const RAM_COOLDOWN: float = 3.0
## MC section 10.2: a hard crash into an obstacle costs a tenth of the vehicle.
const CRASH_DAMAGE: float = 10.0
## A client's crash report is believed only above this speed and not twice within this many seconds.
const CRASH_REPORT_COOLDOWN: float = 1.0
## MC section 10.2: 70 km/h on the road, 40 km/h off it; leave only below 5 km/h.
const CAR_ROAD_SPEED: float = 70.0 / 3.6
const CAR_OFFROAD_SPEED: float = 40.0 / 3.6
const CAR_RUTS_SPEED: float = 18.0 / 3.6
const EXIT_MAX_SPEED: float = 5.0 / 3.6
## Surfaces (floor metadata "surface") a car slows down on.
const OFFROAD_SURFACES: Array[StringName] = [&"grass", &"hay"]
## How fast a car that rolls onto soft ground sheds the speed above the cap.
const OFFROAD_DECEL: float = 6.0
## MC section 6: noise radii of the car (engine, horn) and the bike bell.
const CAR_ENGINE_RADIUS: float = 20.0
const HORN_RADIUS: float = 60.0
const SIGNAL_COOLDOWN: float = 1.0
## How often the surface under the vehicle is looked up through `surface_probe`.
const PROBE_EVERY: float = 0.25
## How often a rider's peer checks its seat against the host's list (and a client asks the host for it).
const SEAT_AUDIT_SECONDS: float = 1.0
## The host answers a peer's seat question no more often than this.
const SEAT_STATE_MIN_INTERVAL_MS: int = 250
## A seat is freed on its holder's word ("I am not aboard") while the car moves only if the host sees that
## body at least this far from the seat (it was sent to a spawn point), so nobody steps out of a moving car.
const RELEASE_DISTANCE: float = 3.0
## Bumps (RideBump): a bike runs into somebody on foot or another bike. Not twice within this many seconds, and for this
## long after it rolls on past what it hit instead of pressing into it.
const BUMP_COOLDOWN: float = 0.6
const BUMP_PASS_SECONDS: float = 0.5
## The same after the host has set a whole team rolling in a row.
const ROLL_PASS_SECONDS: float = 3.0
## The host believes a bump only between bodies this near on its own screen (metres).
const BUMP_REACH: float = 3.2
## A bike with nobody on it is light (kilograms).
const EMPTY_BIKE_MASS: float = 15.0
## Walking up to a broken bike (or pressing E on one) tells the player that the way on is on foot; the line comes back
## no more often than this, however many broken bikes lie about.
const MSG_BIKES_BROKEN: String = "MSG_BIKES_BROKEN"
const MSG_FLAT: String = "VEH_MSG_FLAT"
const BROKEN_TELL_REACH: float = 2.6
const BROKEN_TELL_EVERY_MS: int = 20000
## `hold_back` lapses this long after the host's last word of it, and says why no more often than this.
const HELD_SECONDS: float = 0.8
## From this speed on `pull_handlebar` has its full effect.
const PULL_SPEED: float = 1.5
const HELD_TELL_SECONDS: float = 10.0
## With the crouch key held a rider pedals softly: no faster than this (m/s), and hardly to be heard.
const SOFT_PEDALS: float = 2.8
## Whoever is faster than that when the key goes down stops pedalling, whatever else is held, and feathers the brake so much.
const SOFT_BRAKE: float = 0.12
## The flashlight key held for so long on a bike takes the torch into the hand.
const TORCH_AFTER: float = 0.4
const MSG_WAIT_FOR_TEAM: String = "MSG_WAIT_FOR_TEAM"
## Playing tag, a head-on hit from this speed on is felt in the handlebar (m/s).
const PLAY_HIT: float = 4.0

@export var kind: Kind = Kind.BIKE
@export var max_speed: float = 14.0
@export var reverse_speed: float = 4.0
@export var acceleration: float = 8.0
@export var braking: float = 16.0
@export var drag: float = 3.0
## Radians per second at full steering and speed.
@export var steer_rate: float = 1.9
## A bike has no engine (0): only its bell makes noise.
@export var engine_noise_radius: float = 0.0
## Where each seat's feet go, in the vehicle's own space. Seat 0 is the driver.
@export var seat_offsets: Array[Vector3] = [Vector3(0.0, 0.1, 0.0)]

## Peer ids by seat; 0 is an empty seat. Same on every peer.
var occupants: Array[int] = []
var speed: float = 0.0
var crashes: int = 0
var max_health: float = 100.0
var health: float = 100.0
var is_wrecked: bool = false
## The model under the body.
var _bike_look: Node3D
var _handlebar: Node3D
## A bike's headlamp, its tyres, and its balance when one hand is off the bars.
var lamp: BikeLamp
var tyres: BikeTyres
var balance: BikeBalance = BikeBalance.new(randf() * 60.0)
var _one_hand_told: bool = false
## Every peer: a bike of the easy part of the evening (the level says so): its rider gets their breath back in the saddle and,
## with `can_dash`, may stand up on the pedals (`BikeDash`). Not after the thorns: the chase and the corn are measured
## without it.
var is_outing: bool = false
var can_dash: bool = false
## The driver's peer: the rider stands on the pedals now.
var is_dashing: bool = false
## Every peer: they play tag (MugGame): a hit only makes the bike wobble, nothing breaks and nobody comes off.
var is_playing: bool = false
## A bike by the river: a reckless rider ends in the grass, and nothing breaks (BikeSpill); null for the others.
var spill: BikeSpill
## The group of all of them, also of those put away: for what has to hold for a bike that is brought out later.
const EVERY_ONE: StringName = &"every_vehicle"
## Every peer: nobody needs this one now (TeamBikes): it is as if it were not there.
var is_put_away: bool = false
var _bump_clock: float = 0.0
## The driver's peer: the host's limit along a direction (`hold_back`), the time left of it and until it is told again.
var _held_to: float = INF
var _held_way: Vector3 = Vector3.FORWARD
var _held_left: float = 0.0
var _held_tells: bool = true
var _pull: float = 0.0
var _held_tell_clock: float = 0.0
## The fastest this vehicle went lately, as this peer saw it (fades at RECENT_FADE m/s²): what the host checks a claimed
## hit against, since a pose sent after the hit may arrive before the word of it.
var recent_speed: float = 0.0
const RECENT_FADE: float = 4.0
var _pass_clock: float = 0.0
var _passing: Array[Node3D] = []
## Host: when each pair of bodies last bumped (both drivers report the same hit), by their instance ids.
static var _bumped_ms: Dictionary[String, int] = {}
## When this peer's player was last told that the bikes are broken (shared by every bike of the peer).
static var _broken_told_ms: int = 0
var _is_spared: bool = false
## Host only: how many times a monster rammed this vehicle. RAMS_TO_CRASH of them wreck it.
var rams: int = 0
## What the vehicle drives on now ("road" unless the floor says otherwise).
var surface: StringName = &"road"
## False: a checkpoint restore keeps the position but gives the vehicle its full health back (chapter 5's car:
## a reload at CP5.2 must not hand the team a dented car again and again).
var restore_health: bool = true
## Optional: Callable(world_position: Vector3) -> StringName for levels whose floor has no metadata.
var surface_probe: Callable = Callable()

## Host: a monster rammed the vehicle and it cost health (rams so far).
signal rammed(count: int)

## The engine of a car (docs/story/NEW_MECHANICS.md M10). With `ignition_required` the car drives only while RUNNING;
## the driver holds E to crank (1.5 s). Without it (the old levels) the car drives whenever somebody sits in seat 0.
enum EngineState { OFF, CRANKING, RUNNING, STALLED }
## A start needs this to return true (`func() -> bool`: battery, rotor, wheels ...). Invalid = no condition. Fuel is
## checked by the vehicle itself.
var can_start: Callable = Callable()
## What the driver is told when `can_start` says no (`func() -> String`, a message key): what is still missing.
## Invalid = the general "something is missing".
var wont_start_message: Callable = Callable()
var engine: EngineState = EngineState.OFF
signal engine_changed(state: int)
## On every peer: the hood, the glovebox or the cabin search changed.
signal parts_changed
## True for a car that needs its ignition (the UAZ): fuel is burnt, the engine must be cranked, it can stall.
@export var ignition_required: bool = false
## Cranks that only cough before the engine runs (the first start after a repair: 1, then the second crank runs).
var coughs_left: int = 0
## Host: something has the eyes of the driver (StarterPalm). What the starter has to say waits until it is over.
var is_hushed: bool = false:
	set(value):
		is_hushed = value
		if not is_hushed and not _unsaid.is_empty():
			var words: String = _unsaid
			_unsaid = ""
			_tell_driver(words)
var _unsaid: String = ""
var lights_on: bool = false
## Host: when the driver's last request for the headlights was taken.
var _switched_msec: int = -VehicleRules.SWITCH_MSEC
var hood_open: bool = false
var glovebox_opened: bool = false
var cabin_searched: bool = false
## Names (inside the vehicle's parent) of dormant items hidden in the glovebox and under the rear seat.
var glovebox_items: Array[String] = []
var cabin_items: Array[String] = []
## Owner side: how far the seat action (crank, glovebox, search) is, 0 to 1, for the dash ring.
var seat_hold_progress: float = 0.0
## Host: a rider asked to get off while the engine ran and was refused or the like (kept for tests).
signal seat_action_done(action: int, player: Player)
## The tank and the trunk of a car; null for a bike.
var fuel: FuelTank
var storage: VehicleStorage

## A level's own car (set before it enters the tree): its body in place of the usual one (front to -Z), the size of the
## solid box, and no pads of the usual car (hood, trunk, glovebox, filler).
var own_body: Node3D
var own_size: Vector3 = Vector3.ZERO
## A rider keeps the eye height of somebody standing; under a low cab roof the two in front look from this much lower.
var cab_eye_drop: float = 0.0
var exhaust_color: Color = Color(0.5, 0.5, 0.52, 0.6)

## Moves the wheels and the front fork; its measured steering also drives the rider's lean.
var limb: LimbAnimator

## What the driver does with it, as everybody sees it: the steering wheel (-1 to 1, left positive), the gas and the brake
## (0 to 1). The peer that simulates it sends it along with the pose.
var controls: Vector3 = Vector3.ZERO
## True while a checkpoint puts everybody on their feet: nobody climbs out then.
var seats_at_once: bool = false

var _engine: AudioStreamPlayer3D
var _exhaust: CPUParticles3D

var _lights: Array[SpotLight3D] = []
var _lit_area: LitArea
var _hood_lid: MeshInstance3D
var _sputter: float = 0.0
var _sputter_host: float = 0.0
var _crank_left: float = 0.0
## Host: seconds each peer has held its seat action.
var _seat_holds: Dictionary[int, float] = {}
var _hold_active: bool = false
var _hold_time: float = 0.0
var _filler: RepairPoint
var _corn_clock: float = 0.0
## The rider's peer: how long the flashlight key is held on a bike (below 0: it is not).
var _light_key_for: float = -1.0
var _ticks: int = 0
var _target_pose: Transform3D
var _noise_clock: float = 0.0
var _ram_clock: float = 0.0
var _crash_clock: float = 0.0
var _signal_clock: float = 0.0
var _probe_clock: float = 0.0
var _last_floor_pose: Transform3D = Transform3D.IDENTITY
var _audit_clock: float = 0.0
## Bumped by the host with every change of the seats; every peer keeps the last one it was told.
var seat_revision: int = 0
## Peers of this peer's own players that a seat list sat down here (only those may ask to be released).
var _seated_here: Dictionary[int, bool] = {}
## The seat revision a release was last asked for, so that one list gets at most one request.
var _release_asked_for: int = -1
## Host: when each peer last had the seat list sent on request (milliseconds).
var _state_sent_ms: Dictionary[int, int] = {}


## How far a bike tips over at the limit of its balance (radians), and the steering (LimbAnimator) that means the same
## to the other players.
const BIKE_TILT: float = deg_to_rad(9.0)
const SEEN_STEER: float = 0.2
const TILT_SMOOTHING: float = 8.0


## A person on a bike needs a few seconds to get up to speed (14 m/s in about 4.4 s), not under two.
const BIKE_ACCELERATION: float = 3.2


## A ready bike (one seat) or car (four seats) with a placeholder body.
static func create(vehicle_kind: Kind, needs_ignition: bool = false) -> Vehicle:
	var vehicle: Vehicle = Vehicle.new()
	vehicle.configure(vehicle_kind, needs_ignition)
	return vehicle


## The numbers and the parts of its kind, before it enters the tree.
func configure(vehicle_kind: Kind, needs_ignition: bool = false) -> void:
	kind = vehicle_kind
	ignition_required = needs_ignition and vehicle_kind == Kind.CAR
	max_health = 70.0 if vehicle_kind == Kind.BIKE else 100.0
	health = max_health
	if vehicle_kind == Kind.BIKE:
		acceleration = BIKE_ACCELERATION
		# Its speed is along the ground, up a slope as much as on the flat: the slope's own cost is VehicleRules'.
		floor_constant_speed = true
	if vehicle_kind == Kind.CAR:
		max_speed = CAR_ROAD_SPEED
		steer_rate = 1.4
		engine_noise_radius = CAR_ENGINE_RADIUS
		seat_offsets = [Vector3(-0.4, 0.1, -0.2), Vector3(0.4, 0.1, -0.2), Vector3(-0.4, 0.1, 1.0), Vector3(0.4, 0.1, 1.0)]
		fuel = FuelTank.new()
		fuel.name = "Fuel"
		add_child(fuel)
		storage = VehicleStorage.new()
		storage.name = "Storage"
		add_child(storage)


## On a bike the flashlight key is the key of every light there is: whatever burns goes out at once, lamp, torch and phone;
## in the dark the lamp comes on. Held, it takes the torch. True when it has done it (`Flashlight`).
func press_light_key(rider: Player) -> bool:
	if kind != Kind.BIKE or lamp == null or driver() != rider.get_multiplayer_authority():
		return false
	var torch: Flashlight = rider.flashlight
	_light_key_for = 0.0
	if lamp.is_kept_dark():
		# He waits for the dark: held or not, it only puts out.
		_light_key_for = -1.0
	if not lamp.is_lit and not torch.is_on and not rider.pocket_light.is_shining():
		set_headlights(true)
		return true
	set_headlights(false)
	if torch.is_on:
		torch.click(false)
	rider.pocket_light.shine(PocketLight.Kind.NONE)
	return true


## Headlights on or off (key L, the driver; on a bike `press_light_key` too, and the lamp tells the others itself). The host
## decides and tells everybody; a client asks. A wreck has none.
func set_headlights(on: bool) -> void:
	if kind == Kind.BIKE:
		if lamp != null and lamp.is_lit != (on and not is_wrecked):
			lamp.press()
		return
	if multiplayer.is_server():
		_apply_lights.rpc(on and not is_wrecked)
	else:
		_request_lights.rpc_id(1, on)


@rpc("any_peer", "call_remote", "reliable")
func _request_lights(on: bool) -> void:
	var now: int = GameClock.msec()
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == driver() and VehicleRules.takes_switch(on and not is_wrecked, lights_on, now - _switched_msec):
		_switched_msec = now
		_apply_lights.rpc(on and not is_wrecked)


@rpc("any_peer", "call_local", "reliable")
func _apply_lights(on: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != 1:
		return
	lights_on = on
	for headlight: SpotLight3D in _lights:
		headlight.visible = on
	if is_inside_tree():
		VehSfx.play_at(self, "dry_click", global_position, -6.0, 1.4, 10.0)


## Speed after one tick: throttle in -1..1 (negative reverses), brake in 0..1.
static func next_speed(current: float, throttle: float, brake: float, delta: float, accel: float, top: float, reverse_top: float, braking_force: float, drag_force: float) -> float:
	var result: float = current
	if throttle > 0.0:
		result += accel * throttle * delta if current >= 0.0 else braking_force * delta
	elif throttle < 0.0:
		result += accel * throttle * delta if current <= 0.0 else -braking_force * delta
	else:
		result = move_toward(result, 0.0, drag_force * delta)
	if brake > 0.0:
		result = move_toward(result, 0.0, braking_force * brake * delta)
	return clampf(result, -reverse_top, top)


## Yaw change this tick: steering is weaker when slow and reverses when backing up.
static func yaw_change(steer: float, current_speed: float, top: float, rate: float, delta: float) -> float:
	var factor: float = clampf(absf(current_speed) / (top * 0.35), 0.0, 1.0)
	return -steer * rate * factor * signf(current_speed) * delta


## The top speed on a surface: a car is limited to 40 km/h on grass and hay; a bike has its own caps (M9: ruts 9,
## corn 3.5, grass 8, dirt 12 m/s).
static func surface_speed_cap(vehicle_kind: Kind, floor_surface: StringName, top: float) -> float:
	if vehicle_kind == Kind.BIKE:
		return VehicleRules.bike_cap(floor_surface, top)
	if vehicle_kind == Kind.CAR and OFFROAD_SURFACES.has(floor_surface):
		return minf(top, CAR_OFFROAD_SPEED)
	if vehicle_kind == Kind.CAR and floor_surface == &"deep_ruts":
		return minf(top, CAR_RUTS_SPEED)
	return top


## Speed above a cap fades towards it instead of snapping (rolling from the road onto the grass).
static func cap_speed(current: float, cap: float, delta: float) -> float:
	if absf(current) <= cap:
		return current
	return move_toward(current, signf(current) * cap, OFFROAD_DECEL * delta)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | CityTraffic.CAR_LAYER
	if kind == Kind.BIKE:
		# A bike runs into people on foot (their bodies are solid only to players and bikes): RideBump.
		collision_mask |= Player.BODY_LAYER
	occupants.resize(seat_offsets.size())
	occupants.fill(0)
	_target_pose = global_transform
	add_to_group(&"vehicles")
	add_to_group(EVERY_ONE)
	# Only vehicles with a fixed name can be found again by a checkpoint restore.
	if not str(name).begins_with("@"):
		add_to_group(&"stateful")
	_build_body()
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt_key = "PROMPT_RIDE_BIKE" if kind == Kind.BIKE else "PROMPT_RIDE"
	add_child(interactable)
	interactable.interacted.connect(_on_interacted)
	if kind == Kind.BIKE:
		var push: BikePush = BikePush.new()
		push.name = BikePush.NODE_NAME
		add_child(push)
	multiplayer.peer_connected.connect(_send_everything)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	VehItems.ensure_hook(get_tree())
	if fuel != null:
		fuel.emptied.connect(_on_fuel_empty)
	if kind == Kind.CAR:
		if _has_usual_parts():
			_build_parts()
		var dash: VehicleDash = VehicleDash.new()
		dash.name = "Dash"
		dash.vehicle = self
		add_child(dash)


func _exit_tree() -> void:
	var rider: Player = _local_rider()
	if rider != null:
		rider.view_yaw_offset = 0.0


## Where the driver's hand turns the key right now (world); INF: it is at the wheel, or this car shows no key.
func key_in_hand() -> Vector3:
	return Vector3.INF


## Somebody starts the engine: it cranks, or this peer's own hand is about to make it.
func is_being_started() -> bool:
	return engine == EngineState.CRANKING or _hold_active and seat_hold_progress > 0.0 and engine_off()


## True when the car must be cranked before it drives and the engine is not running.
func engine_off() -> bool:
	return engine == EngineState.OFF or engine == EngineState.STALLED


## True when the vehicle may be driven now: always for an old-style car and a bike, RUNNING for the rest.
func engine_ok() -> bool:
	return not ignition_required or engine == EngineState.RUNNING


func _unhandled_input(event: InputEvent) -> void:
	var rider: Player = _local_rider()
	if rider == null:
		return
	var seat_now: int = seat_of(rider.get_multiplayer_authority())
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		if _seat_action(seat_now) == VehicleRules.SeatAction.NONE:
			request_exit()
			return
		_hold_active = true
		_hold_time = 0.0
		_send_hold(true)
	elif event.is_action_released(&"interact") and _hold_active:
		_hold_active = false
		seat_hold_progress = 0.0
		_send_hold(false)
		if _hold_time < VehicleRules.TAP_MAX:
			request_exit()
	elif event.is_action_pressed(&"horn" if kind == Kind.CAR else &"bike_bell") and seat_now == 0 and (kind == Kind.CAR or not rider.flashlight.needs_shaking()):
		ring(rider)
	elif kind == Kind.CAR and event.is_action_pressed(&"headlights") and seat_now == 0:
		set_headlights(not lights_on)
	elif kind == Kind.BIKE and event.is_action_pressed(&"headlights") and seat_now == 0 and lamp != null:
		set_headlights(not lamp.is_lit)
	elif kind == Kind.CAR and event.is_action_pressed(&"crouch"):
		_ask_cycle()


## Owner side each frame: the seat-action hold ring and the driver's look back.
func _process(delta: float) -> void:
	var rider: Player = _local_rider()
	if rider == null:
		_hold_active = false
		seat_hold_progress = 0.0
		return
	var seat_now: int = seat_of(rider.get_multiplayer_authority())
	if _light_key_for >= 0.0:
		_light_key_for = _light_key_for + delta if Input.is_action_pressed(Flashlight.ACTION) else -1.0
		if _light_key_for >= TORCH_AFTER:
			_light_key_for = -1.0
			if not rider.flashlight.is_on:
				rider.flashlight.toggle()
	if _hold_active:
		_hold_time += delta
		var action: VehicleRules.SeatAction = _seat_action(seat_now)
		var needed: float = VehicleRules.hold_seconds(action)
		seat_hold_progress = clampf(_hold_time / needed, 0.0, 1.0) if needed > 0.0 and _hold_time >= VehicleRules.TAP_MAX else 0.0
	if kind == Kind.CAR:
		var back: bool = seat_now == 0 and InputMap.has_action(&"look_back") and Input.is_action_pressed(&"look_back")
		rider.view_yaw_offset = PI if back else 0.0


## What holding E does in this seat now.
func _seat_action(seat_index: int) -> VehicleRules.SeatAction:
	if kind != Kind.CAR or seat_index < 0:
		return VehicleRules.SeatAction.NONE
	return VehicleRules.seat_action(seat_index, engine_off(), ignition_required, speed)


func _send_hold(on: bool) -> void:
	if multiplayer.is_server():
		_request_seat_hold(on)
	else:
		_request_seat_hold.rpc_id(1, on)


func _physics_process(delta: float) -> void:
	_ticks += 1
	_crash_clock = maxf(_crash_clock - delta, 0.0)
	_bump_clock = maxf(_bump_clock - delta, 0.0)
	recent_speed = maxf(absf(speed), recent_speed - RECENT_FADE * delta)
	if _pass_clock > 0.0:
		_pass_clock -= delta
		if _pass_clock <= 0.0:
			_stop_passing()
	_signal_clock = maxf(_signal_clock - delta, 0.0)
	if is_pushed():
		# Someone walks it: BikePush places it.
		(_bike_look as HeroBike).set_stand(false)
		_bike_look.rotation.z = 0.0
		_update_engine_sound()
		return
	if is_multiplayer_authority():
		if not is_at_rest() or _ticks % REST_TICKS == 0:
			_simulate(delta)
		if _ticks % SEND_EVERY_TICKS == 0:
			_apply_pose.rpc(global_transform, speed, controls, seat_revision)
	else:
		global_transform = global_transform.interpolate_with(_target_pose, clampf(delta * SMOOTHING, 0.0, 1.0))
	_sputter = maxf(_sputter - delta, 0.0)
	if kind == Kind.BIKE:
		_spare_from_torch(not is_wrecked and _local_rider() != null)
		if not is_wrecked:
			_tilt_bike(delta)
		elif _ticks % 15 == 0:
			_tell_broken_if_near()
	if not is_multiplayer_authority():
		_sample_surface(delta)
	_update_engine_sound()
	_audit_seats(delta)
	if multiplayer.is_server():
		_tick_host(delta)
		_make_engine_noise(delta)
		_ram_monsters(delta)


## Nobody drives it and it stands on the ground: a parked bike is looked at only now and then.
func is_at_rest() -> bool:
	return driver() == 0 and speed == 0.0 and is_zero_approx(controls.x) and is_on_floor()


## Where this seat's feet are in the world.
func seat_transform(seat: int) -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, seat_offsets[seat])


# What a vehicle with its own way of seating people changes (PickupTruck).

func _has_usual_parts() -> bool:
	return own_body == null


## True while this peer sits in it or is still climbing out of it.
func carries(peer_id: int) -> bool:
	return occupants.has(peer_id)


## The seat a peer is drawn in (-1: none), also while it climbs out of it.
func shown_seat(peer_id: int) -> int:
	return seat_of(peer_id)


## Which way a seat looks, against the vehicle's own nose (radians).
func seat_yaw(_seat: int) -> float:
	return 0.0


## Whether it says on every peer where its riders' bodies are, sooner than their owners could.
func places_riders() -> bool:
	return false


## Where the feet of a rider are in the world.
func place_of(player: Player) -> Vector3:
	return seat_transform(player.seat).origin


## Whether a rider looking to the side puts the head out past the shoulder: not where there is a window.
func leans_out() -> bool:
	return true


## The rider's look against the seat's own way: when they take the seat, and a tick later.
func first_look(_player: Player, _seat: int) -> float:
	return 0.0


func ease_look(_player: Player, look: float, _delta: float) -> float:
	return look


func _may_drive() -> bool:
	return true


## The change of the heading this tick (radians).
func _turn_step(steer: float, delta: float) -> float:
	var pulled: float = _pull * clampf(speed / PULL_SPEED, 0.0, 1.0)
	_pull = 0.0
	return yaw_change(steer, speed, max_speed, steer_rate, delta) + (balance.yaw_rate() + pulled) * delta


## The driver's peer, every tick for as long as it holds: something turns the handlebar at this rate (rad/s, + to the left).
## The rider can work against it.
func pull_handlebar(rate: float) -> void:
	_pull = rate if is_finite(rate) else 0.0


## How far behind its middle the point is that it turns about (metres).
func _turns_about() -> float:
	return 0.0


## How far the steering wheel is round, -1 to 1 (left positive), and how far from its middle the hands hold it.
func wheel_turn() -> float:
	return clampf(limb.steer / LimbAnimator.MAX_STEER, -1.0, 1.0) if limb != null else 0.0


func wheel_radius() -> float:
	return PosePlanner.WHEEL_RADIUS


## Where on the steering wheel the driver's hands rest, as an angle above 3 and 9 o'clock.
func hands_at() -> float:
	return PosePlanner.WHEEL_HAND_ANGLE


func _seats_changed(_before: Array[int]) -> void:
	pass


## Where a rider who gets off lands: beside the vehicle.
func exit_point(seat: int) -> Vector3:
	var side: float = -1.0 if seat_offsets[seat].x <= 0.0 else 1.0
	var beside: Vector3 = global_basis.x * side * EXIT_DISTANCE
	var bounds: MapBounds = MapBounds.of(self) if is_inside_tree() else null
	if bounds != null and not bounds.contains(global_position + beside):
		# Parked along the edge of the map: the other side, else on the spot.
		beside = -beside if bounds.contains(global_position - beside) else Vector3.ZERO
	return global_position + beside + Vector3.UP * 0.2


func driver() -> int:
	return occupants[0] if not occupants.is_empty() else 0


func seat_of(peer_id: int) -> int:
	return occupants.find(peer_id)


func _simulate(delta: float) -> void:
	var throttle: float = 0.0
	var steer: float = 0.0
	var brake: float = 0.0
	var one_handed: bool = false
	var rider: Player = _local_rider()
	if not is_wrecked and driver() != 0 and rider != null and not rider.is_dead and seat_of(rider.get_multiplayer_authority()) == 0:
		throttle = Input.get_axis(&"move_back", &"move_forward") if engine_ok() and _sputter <= 0.0 else 0.0
		steer = Input.get_axis(&"move_left", &"move_right")
		brake = 1.0 if Input.is_action_pressed(&"jump") else 0.0
		if kind == Kind.BIKE:
			steer *= VehicleRules.bike_steer_factor(surface)
			one_handed = holds_torch(rider)
		elif rider.view_yaw_offset != 0.0 and rider.inventory.held_item() != null and ItemTools.handler_of(rider.inventory.held_item()) != null:
			# The solo driver who looks back to shoot steers at half strength (M12.6).
			steer *= 0.5
	if kind == Kind.BIKE:
		_balance(one_handed and not is_playing, steer, delta, rider)
		if one_handed:
			steer *= BikeBalance.STEER
		if balance.foot_left > 0.0:
			throttle = 0.0
			brake = maxf(brake, BikeBalance.FOOT_BRAKE)
		if spill != null and rider != null:
			# The wheels slide: a locked brake hardly holds on the grass, whichever key is the brake.
			var brakes: bool = brake > 0.0 or throttle < 0.0 and speed > 0.0
			spill.slide(steer, brakes, delta)
			if spill.slip > 0.0:
				brake = BikeSpill.LOCKED if brakes else 0.0
				throttle = maxf(throttle, 0.0)
	var is_soft: bool = kind == Kind.BIKE and rider != null and Input.is_action_pressed(&"crouch")
	if is_soft and speed > SOFT_PEDALS:
		throttle = minf(throttle, 0.0)
		brake = maxf(brake, SOFT_BRAKE)
	if not _may_drive():
		throttle = 0.0
		brake = 1.0
	is_dashing = can_dash and is_easy() and rider != null and not is_soft and BikeDash.is_wanted(rider, throttle)
	var full: float = BikeDash.top(max_speed) if is_dashing else max_speed
	var is_flat: bool = tyres != null and tyres.is_flat()
	if is_flat:
		throttle = 0.0
	var against: bool = throttle * speed < 0.0 and absf(speed) > 0.3
	controls.y = 0.0 if against else absf(throttle)
	controls.z = maxf(brake, absf(throttle) if against else 0.0)
	var before: float = speed
	# A bike feels the slope it is on: slower up a hill, a little faster down one (VehicleRules.bike_slope_top).
	var rise: float = slope_rise() * signf(speed) if kind == Kind.BIKE else 0.0
	var top: float = VehicleRules.bike_slope_top(full, rise) if kind == Kind.BIKE else max_speed
	var held: float = _held_top(steer, throttle, rider, delta)
	top = minf(top, held)
	if is_soft:
		top = minf(top, SOFT_PEDALS)
	# The pedals never add speed above the slope's top; what the bike already has the slope takes away (bike_on_slope).
	var slows: float = BikeTyres.ROLL_OUT if is_flat else drag
	if kind == Kind.BIKE and not is_flat and not is_soft and driver() != 0:
		slows = VehicleRules.coast_drag(slows, rise)
	speed = next_speed(speed, throttle, brake, delta, BikeDash.ACCELERATION if is_dashing else acceleration, maxf(top, absf(speed)), reverse_speed, braking, slows)
	if kind == Kind.BIKE:
		speed = VehicleRules.bike_on_slope(speed, rise, full, delta)
		top = maxf(top, full)
	speed = cap_speed(speed, surface_speed_cap(kind, surface, top * (BikeBalance.PACE if one_handed else 1.0)), delta)
	speed = cap_speed(speed, held, delta)
	if _sputter > 0.0:
		# The engine coughs its last: the speed fades to nothing.
		speed = cap_speed(speed, 0.0, delta)
	var turned: float = _turn_step(steer, delta) * (1.0 + spill.slip * BikeSpill.COMES_ROUND if spill != null else 1.0)
	rotate_y(turned)
	var forward: Vector3 = -global_basis.z
	var along: Vector3 = forward * speed - global_basis.x * (turned / delta * _turns_about())
	velocity.x = along.x
	velocity.z = along.z
	velocity.y = -1.0 if is_on_floor() else velocity.y - GRAVITY * delta
	# A car with a body of its own drives on ground with low ledges too (the artist's farm).
	if kind == Kind.BIKE or own_size != Vector3.ZERO:
		_step_up(forward * signf(speed) * maxf(absf(speed) * delta, STEP_PROBE))
	move_and_slide()
	var bumped: bool = kind == Kind.BIKE and _feel_bumps(Vector3(along.x, 0.0, along.z))
	if not bumped and _hits_a_wall():
		# Pushing against something: the speed is what actually got through. The ground under the wheels is no wall: on
		# a slope it would take a share of the speed away every tick, a wall in the middle of the hill.
		# Something pressed into from the side (two bikes put down overlapping) shoves it apart: that is no speed.
		var through: float = get_real_velocity().dot(forward)
		if absf(through) < absf(speed):
			speed = lerpf(speed, through, 0.5)
	_react_to_hit(before)
	_update_surface(delta)
	_recover_from_the_void()


## Every peer: the easy part of the evening is not over for this bike: the thorns have not been under it.
func is_easy() -> bool:
	return is_outing and kind == Kind.BIKE and tyres != null and tyres.state == BikeTyres.State.WHOLE


## Every peer: something took hold of the handlebar for a moment: it wobbles under the rider's hands.
func wobble() -> void:
	if is_multiplayer_authority():
		balance.shake()


## The sine of the slope under the wheels along the way the vehicle faces (+ when the ground rises ahead); 0 in the air.
func slope_rise() -> float:
	if not is_on_floor():
		return 0.0
	var ahead: Vector3 = Vector3(-global_basis.z.x, 0.0, -global_basis.z.z)
	if ahead.length() < 0.01:
		return 0.0
	return clampf(-get_floor_normal().dot(ahead.normalized()), -1.0, 1.0)


## True when the last move ran into something that is not ground to roll on.
func _hits_a_wall() -> bool:
	for index: int in get_slide_collision_count():
		if get_slide_collision(index).get_normal().y < cos(floor_max_angle) - 0.01:
			return true
	return false


## The wheel hops onto a low obstacle: when the way ahead is blocked at floor level but free a step higher, the
## bike is lifted by the height of what is there before it moves on.
func _step_up(ahead: Vector3) -> void:
	var blocked: KinematicCollision3D = KinematicCollision3D.new()
	if not is_on_floor() or absf(speed) < 0.2 or not test_move(global_transform, ahead, blocked):
		return
	if blocked.get_normal().y >= cos(floor_max_angle) - 0.01:
		# Ground that rises ahead is ridden up, not hopped onto: a hop each tick cost speed, a wall up every hill.
		return
	var rise: Vector3 = Vector3.UP * STEP_HEIGHT
	var raised: Transform3D = global_transform.translated(rise)
	if test_move(global_transform, rise) or test_move(raised, ahead):
		return
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(raised.translated(ahead), -rise, landing):
		return
	var height: float = STEP_HEIGHT + landing.get_travel().y
	if height > 0.01:
		global_position.y += height + 0.01
		if kind == Kind.BIKE:
			speed *= STEP_SPEED_KEPT


## Host: puts this player in the saddle of an empty vehicle.
func seat(player: Player) -> void:
	if not multiplayer.is_server() or is_wrecked or occupants[0] != 0:
		return
	var next: Array[int] = occupants.duplicate()
	next[0] = player.get_multiplayer_authority()
	_broadcast_seats(next)


## Host: the vehicle is already rolling at `at_speed` (the simulating peer takes it over).
func roll(at_speed: float) -> void:
	# Whoever sits there may have left the game a moment ago.
	if multiplayer.is_server() and (driver() == multiplayer.get_unique_id() or multiplayer.get_peers().has(driver())):
		_set_rolling.rpc_id(driver(), at_speed)


@rpc("any_peer", "call_local", "reliable")
func _set_rolling(at_speed: float) -> void:
	if multiplayer.get_remote_sender_id() in [0, 1] and is_finite(at_speed):
		speed = clampf(at_speed, 0.0, max_speed)
		_pass_the_others()


## A team set rolling in a row: the others' bikes stand still on this screen for as long as word of them travels, and
## running into them there threw both riders off at every cut (the owner's playtest of 2026-12-23).
func _pass_the_others() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var other: Vehicle = node as Vehicle
		if other != null and other != self and other.kind == Kind.BIKE and other.multiplayer == multiplayer and not _passing.has(other) and not get_collision_exceptions().has(other):
			add_collision_exception_with(other)
			_passing.append(other)
	_pass_clock = ROLL_PASS_SECONDS


## Host: for the next moment the rider gets no faster than `limit` (m/s) along `way`: they are far ahead of their team. Said
## again a few times a second for as long as it holds.
## `tells`: what they are told is that they are far ahead; a story that holds them for a reason they see says nothing.
func hold_back(limit: float, way: Vector3, tells: bool = true) -> void:
	var rider: int = driver()
	# Somebody who has just left may still be written down in the saddle.
	if multiplayer.is_server() and rider != 0 and (rider == multiplayer.get_unique_id() or multiplayer.get_peers().has(rider)):
		_set_held.rpc_id(rider, limit, way, tells)


@rpc("any_peer", "call_local", "unreliable_ordered")
func _set_held(limit: float, way: Vector3, tells: bool) -> void:
	if multiplayer.get_remote_sender_id() in [0, 1] and is_finite(limit) and way.is_finite():
		_held_tells = tells
		_held_to = maxf(limit, 0.0)
		_held_way = way
		_held_left = HELD_SECONDS


## The driver's peer: the top speed `hold_back` leaves in the direction the bike rolls; INF when nobody holds it.
func _held_top(steer: float, throttle: float, rider: Player, delta: float) -> float:
	_held_left = maxf(_held_left - delta, 0.0)
	_held_tell_clock = maxf(_held_tell_clock - delta, 0.0)
	if _held_left <= 0.0 or speed < -0.1 or throttle < 0.0:
		return INF
	var held: float = VehicleRules.held_top(_held_to, -global_basis.z, _held_way, steer)
	if _held_tells and held < 1.0 and throttle > 0.0 and rider != null and _held_tell_clock <= 0.0:
		_held_tell_clock = HELD_TELL_SECONDS
		rider.message_requested.emit(MSG_WAIT_FOR_TEAM)
	return held


## True while somebody walks this bike.
func is_pushed() -> bool:
	return _pusher() != 0


## Host only: this rider gets off and takes the bike by the handlebar, both where the bike was.
func dismount_to_walk(peer: int) -> void:
	if not multiplayer.is_server() or not occupants.has(peer):
		return
	var at: Vector3 = global_position
	var next: Array[int] = occupants.duplicate()
	next[occupants.find(peer)] = 0
	_broadcast_seats(next)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == peer:
			# Stand up on the left of the bike, as one gets off a bicycle, not a long step to the side.
			player.stand_at.rpc_id(peer, at - global_basis.x * BikePush.SIDE)
			player.global_position = at - global_basis.x * BikePush.SIDE
			(get_node(BikePush.NODE_NAME) as BikePush).take(player)


## Every peer: out of the game, or back in it (TeamBikes, by the host's word). Its node stays, so that it can be spoken to.
func put_away(away: bool) -> void:
	if away == is_put_away:
		return
	is_put_away = away
	visible = not away
	# A body that does not run is not solid either.
	process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT
	if away:
		remove_from_group(&"vehicles")
	else:
		add_to_group(&"vehicles")


## Host only: brings the vehicle back to `at`, empty (MapBounds).
func return_to(at: Vector3) -> void:
	if multiplayer.is_server():
		var push: BikePush = get_node_or_null(BikePush.NODE_NAME) as BikePush
		if push != null:
			push.release()
		_restore.rpc(at, rotation.y, health, is_wrecked, rams)


## A vehicle that left the map (a gap in the level, the steppe's edge) comes back to where it last stood.
func _recover_from_the_void() -> void:
	if is_on_floor():
		_last_floor_pose = global_transform
	elif global_position.y < VOID_Y and _last_floor_pose != Transform3D.IDENTITY:
		global_transform = _last_floor_pose.translated(Vector3.UP * 0.3)
		velocity = Vector3.ZERO
		speed = 0.0
		reset_physics_interpolation()


## A peer that does not simulate the vehicle (the host with a client driving) finds the surface by a ray down.
func _sample_surface(delta: float) -> void:
	_probe_clock -= delta
	if _probe_clock > 0.0:
		return
	_probe_clock = PROBE_EVERY
	if surface_probe.is_valid():
		surface = surface_probe.call(global_position)
		return
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 2.0, 1)
	ray.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_body: Node = hit.get("collider") as Node
	surface = (floor_body.get_meta(&"surface") as StringName) if floor_body != null and floor_body.has_meta(&"surface") else &"road"


## Looks at what the wheels are on: the probe if the level gave one, else the floor's "surface" metadata.
func _update_surface(delta: float) -> void:
	_probe_clock -= delta
	if _probe_clock > 0.0:
		return
	_probe_clock = PROBE_EVERY
	if surface_probe.is_valid():
		surface = surface_probe.call(global_position)
		return
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		var floor_body: Object = hit.get_collider()
		if hit.get_normal().y > 0.7 and floor_body is Node and (floor_body as Node).has_meta(&"surface"):
			surface = (floor_body as Node).get_meta(&"surface")
			return
	if surface_probe.is_null():
		surface = &"road"


## A hard head-on hit stops the vehicle; a bike also throws its rider off.
func _react_to_hit(speed_before: float) -> void:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		if absf(hit.get_normal().y) > 0.7:
			continue
		var wall: Node = hit.get_collider() as Node
		if wall != null and wall.is_in_group(MapBounds.GROUP):
			# The edge of the map never crashes or throws a rider: a head-on hit only pushes back.
			if absf(speed_before) > 2.0 and (-global_basis.z * signf(speed_before)).dot(hit.get_normal()) < -0.5:
				speed = -speed_before * BOUNDS_BOUNCE
				return
			continue
		var gate: VehicleBreakable = hit.get_collider() as VehicleBreakable
		if gate != null and absf(speed_before) >= gate.min_speed:
			_on_gate_hit(gate, absf(speed_before))
			speed = gate.speed_after(speed_before)
			return
		if spill != null and hit.get_collider() is StaticBody3D and spill.is_a_fall(absf(speed_before)) \
				and (-global_basis.z * signf(speed_before)).dot(hit.get_normal()) < -0.7:
			speed = 0.0
			spill.go_down()
			return
		if is_playing and kind == Kind.BIKE:
			if absf(speed_before) >= PLAY_HIT and (-global_basis.z * signf(speed_before)).dot(hit.get_normal()) < -0.7:
				balance.shake()
				return
			continue
		if absf(speed_before) >= CRASH_SPEED and (-global_basis.z * signf(speed_before)).dot(hit.get_normal()) < -0.7:
			speed = 0.0
			crashes += 1
			if multiplayer.is_server():
				_crash_damage()
			else:
				_report_crash.rpc_id(1, absf(speed_before))
			if kind == Kind.BIKE and driver() != 0:
				_throw_rider()
			return


# ---- bumps -------------------------------------------------------------------------------------------------

## The simulating peer, after a move: did the bike run into somebody on foot or into another bike? Its own share of the
## hit is taken off its speed at once and it rolls on past; the host is told and decides what it does to the others.
func _feel_bumps(moving: Vector3) -> bool:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		var other: Node3D = hit.get_collider() as Node3D
		var other_mass: float = _bump_mass(other)
		if other_mass <= 0.0 or _bump_clock > 0.0:
			continue
		var other_velocity: Vector3 = Vector3.ZERO
		if other is Vehicle:
			other_velocity = -other.global_basis.z * (other as Vehicle).speed
		var normal: Vector3 = Vector3(hit.get_normal().x, 0.0, hit.get_normal().z)
		if normal.length() < 0.01:
			continue
		var closing: float = (moving - other_velocity).dot(-normal.normalized())
		if not RideBump.is_hit(closing):
			continue
		_bump_clock = BUMP_COOLDOWN
		add_collision_exception_with(other)
		_passing.append(other)
		_pass_clock = maxf(_pass_clock, BUMP_PASS_SECONDS)
		# Told with the speed it hit at (the host checks the claim against it), and only then slowed by the hit.
		if multiplayer.is_server():
			# The host simulates only what it drives itself or what nobody drives: the driver is its own word.
			_on_bump(driver(), other, closing)
		else:
			_report_bump.rpc_id(1, get_path_to(other), closing)
		var lost: float = RideBump.change(closing, RideBump.RIDER_MASS, other_mass)
		speed = signf(speed) * maxf(absf(speed) - lost, 0.0)
		return true
	return false


## How heavy something a bike runs into is; 0 for what is not bumped (a wall, a monster, Arman).
func _bump_mass(other: Node3D) -> float:
	var player: Player = other as Player
	if player != null:
		# The owner's copy knows its own seat; any other finds it from the seats.
		var riding: bool = player.vehicle != null if player.is_multiplayer_authority() else player.is_riding()
		return 0.0 if player.is_dead or riding else RideBump.WALKER_MASS
	var bike: Vehicle = other as Vehicle
	if bike != null and bike != self and bike.kind == Kind.BIKE and not bike.is_wrecked:
		return RideBump.RIDER_MASS if bike.driver() != 0 else EMPTY_BIKE_MASS
	return 0.0


## From now on this one and `other` do not hold each other up (the chase), even if they are passing after a bump.
func pass_through(other: Vehicle) -> void:
	_passing.erase(other)
	add_collision_exception_with(other)


func _stop_passing() -> void:
	for other: Node3D in _passing:
		if is_instance_valid(other):
			remove_collision_exception_with(other)
	_passing.clear()


@rpc("any_peer", "call_remote", "reliable")
func _report_bump(path: NodePath, closing: float) -> void:
	if not multiplayer.is_server() or not is_finite(closing):
		return
	var other: Node3D = get_node_or_null(path) as Node3D
	if other != null:
		_on_bump(multiplayer.get_remote_sender_id(), other, closing)


## Host: the driver `sender` says this bike ran into `other` at `closing` m/s. Each body gets the other's share of the
## hit: a walker is pushed (and knocked down by a hard one), a bike is pushed and its rider may be thrown off, and the
## one who rode into it may come off too.
func _on_bump(sender: int, other: Node3D, closing: float) -> void:
	var other_mass: float = _bump_mass(other)
	if is_wrecked or sender != driver() or other_mass <= 0.0 or other.global_position.distance_to(global_position) > BUMP_REACH:
		return
	var pair: String = "%d:%d" % [mini(get_instance_id(), other.get_instance_id()), maxi(get_instance_id(), other.get_instance_id())]
	var now: int = GameClock.msec()
	if _bumped_ms.has(pair) and now - _bumped_ms[pair] < int(BUMP_COOLDOWN * 1000.0):
		return
	if _bumped_ms.size() > 64:
		_bumped_ms.clear()
	_bumped_ms[pair] = now
	# Never faster than the two move on the host's own screen, whatever was claimed (a walker counts as standing, as
	# the driver's peer counts them).
	var other_speed: float = (other as Vehicle).recent_speed if other is Vehicle else 0.0
	closing = clampf(closing, 0.0, maxf(recent_speed, absf(speed)) + other_speed + RideBump.CLOSING_SLACK)
	var heading: Vector3 = -global_basis.z * (-1.0 if speed < 0.0 else 1.0)
	var way: Vector3 = RideBump.push_way(global_position, other.global_position, heading)
	var pushed: float = RideBump.change(closing, other_mass, RideBump.RIDER_MASS)
	var player: Player = other as Player
	if player != null:
		player.knock.rpc_id(player.get_multiplayer_authority(), way * pushed, RideBump.down_for(pushed))
	else:
		(other as Vehicle).take_bump(way * pushed)
	_play_bump.rpc()
	var own: float = RideBump.change(closing, RideBump.RIDER_MASS, other_mass)
	if own >= RideBump.THROW_CHANGE:
		# Over the bars: the rider goes on the way the bike went.
		_throw_off(heading * own * 0.6, own)


@rpc("any_peer", "call_local", "unreliable")
func _play_bump() -> void:
	if _from_host() and is_inside_tree():
		Sfx.play_at(self, "hit_metal", global_position, -8.0, 1.3, 20.0)


## Host: another bike ran into this one, `push` m/s. The bike is shoved along; a hard one throws its rider off.
func take_bump(push: Vector3) -> void:
	if not multiplayer.is_server() or is_wrecked:
		return
	if push.length() >= RideBump.THROW_CHANGE:
		_throw_off(push * 0.8, push.length())
	_nudge.rpc_id(get_multiplayer_authority(), push.dot(-global_basis.z))


## Whoever simulates this bike adds a push to its speed (from the host only).
@rpc("any_peer", "call_local", "reliable")
func _nudge(add: float) -> void:
	if _from_host() and is_finite(add):
		speed = clampf(speed + clampf(add, -RideBump.MAX_CHANGE, RideBump.MAX_CHANGE), -reverse_speed, max_speed * VehicleRules.DOWNHILL_TOP)


## Host: the rider comes off the saddle and lands on the ground, pushed on by `push` (m/s).
func _throw_off(push: Vector3, change: float) -> void:
	var peer: int = driver()
	if peer == 0:
		return
	if is_playing:
		_shake.rpc_id(peer)
		return
	_free_seat(0, "MSG_CRASH")
	var rider: Player = _player_of(peer)
	if rider != null:
		rider.knock.rpc_id(peer, push, RideBump.down_for(change, RideBump.THROW_CHANGE))


@rpc("any_peer", "call_local", "reliable")
func _shake() -> void:
	if _from_host():
		wobble()


func _throw_rider() -> void:
	if multiplayer.is_server():
		_free_seat(0, "MSG_CRASH")
	else:
		_request_throw.rpc_id(1)


## Host only: knocks health off; at zero the vehicle is wrecked and everybody is thrown out.
func hurt(amount: float) -> void:
	if not multiplayer.is_server() or is_wrecked or amount <= 0.0:
		return
	_apply_health.rpc(maxf(health - amount, 0.0))
	if health <= 0.0:
		_apply_wreck.rpc()
		var empty: Array[int] = []
		empty.resize(occupants.size())
		empty.fill(0)
		_broadcast_seats(empty)


## Host only: a fast vehicle that touches a monster stuns it, at a price.
func _ram_monsters(delta: float) -> void:
	_ram_clock = maxf(_ram_clock - delta, 0.0)
	if is_wrecked or _ram_clock > 0.0 or absf(speed) < RAM_SPEED:
		return
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster == null or not monster.visible or not monster.has_method(&"on_stunned") or _is_stun_immune(monster):
			continue
		var offset: Vector3 = monster.global_position - global_position
		offset.y = 0.0
		if offset.length() <= RAM_REACH:
			monster.call(&"on_stunned", RAM_STUN_SECONDS)
			_ram_clock = RAM_COOLDOWN
			hurt(RAM_DAMAGE)
			return


## A monster that shrugs the hit off (stunned, fleeing, flare-immune) neither feels nor costs a ram.
## A monster class may answer with its own `is_stun_immune()`; Zorka (and the farmer) are read from her state.
static func _is_stun_immune(monster: Node) -> bool:
	if monster.has_method(&"is_stun_immune"):
		return bool(monster.call(&"is_stun_immune"))
	var cow: Zorka = monster as Zorka
	if cow == null:
		return false
	return cow.state in [Zorka.State.STUNNED, Zorka.State.FLEE] or float(cow.get(&"_clock")) < float(cow.get(&"_immune_until")) or bool(cow.call(&"_is_doom"))


## Host only: a monster rams the vehicle (the cow in the chase). Costs RAM_DAMAGE; the RAMS_TO_CRASH-th
## ram is a crash and wrecks it. An immune monster (`by`) costs nothing. Returns true when it counted.
func take_ram(by: Node = null) -> bool:
	if not multiplayer.is_server() or is_wrecked:
		return false
	if by != null and _is_stun_immune(by):
		return false
	rams += 1
	hurt(RAM_DAMAGE)
	if rams >= RAMS_TO_CRASH and not is_wrecked:
		hurt(health)
	rammed.emit(rams)
	return true


## Host only: the vehicle loses speed (a ram shakes it). The peer that simulates it applies the factor.
func shed_speed(factor: float) -> void:
	if multiplayer.is_server() and is_finite(factor):
		_apply_shed.rpc(clampf(factor, 0.0, 1.0))


@rpc("any_peer", "call_local", "reliable")
func _apply_shed(factor: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender == 0 or sender == 1) and is_finite(factor) and is_multiplayer_authority():
		speed *= clampf(factor, 0.0, 1.0)


## Host only: a hard crash costs CRASH_DAMAGE.
func _crash_damage() -> void:
	if _crash_clock > 0.0:
		return
	_crash_clock = CRASH_REPORT_COOLDOWN
	hurt(CRASH_DAMAGE)


## The vehicle a peer sits in, or null.
static func of_peer(peer_id: int, tree: SceneTree) -> Vehicle:
	for node: Node in tree.get_nodes_in_group(&"vehicles"):
		if (node as Vehicle).carries(peer_id):
			return node as Vehicle
	return null


@rpc("any_peer", "call_remote", "reliable")
func _report_crash(speed_before: float) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == driver():
		if is_finite(speed_before) and speed_before >= CRASH_SPEED * 0.9:
			_crash_damage()


## The engine runs while somebody drives, and its pitch follows the speed.
func _update_engine_sound() -> void:
	if _engine == null:
		return
	var running: bool = (engine == EngineState.RUNNING or engine == EngineState.CRANKING) if ignition_required else driver() != 0
	running = running and not is_wrecked
	if running and not _engine.playing:
		_engine.play()
	elif not running and _engine.playing:
		_engine.stop()
	_engine.pitch_scale = lerpf(0.75, 1.9, clampf(absf(speed) / max_speed, 0.0, 1.0))
	# Exhaust while it is driven; a wrecked car smokes for good. A bicycle has nothing to smoke.
	_exhaust.emitting = kind == Kind.CAR and (is_wrecked or running and (engine == EngineState.RUNNING or not ignition_required))


## Host to everybody. The driver may hold the vehicle's authority, so the host's word is checked by sender.
@rpc("any_peer", "call_local", "reliable")
func _apply_health(value: float) -> void:
	if not _from_host() or not is_finite(value):
		return
	if value < health:
		Sfx.play_at(self, "hit_metal", global_position, 3.0, 0.8, 45.0)
		Vfx.burst(self, global_position + Vector3.UP * 0.6, Color(1.0, 0.8, 0.4), 20, 5.0, 0.07)
	health = value


@rpc("any_peer", "call_local", "reliable")
func _apply_wreck() -> void:
	if not _from_host():
		return
	Sfx.play_at(self, "slam_metal", global_position, 3.0, 0.7, 50.0)
	is_wrecked = true
	if kind == Kind.BIKE:
		_fall_over()
		if lamp != null:
			lamp.set_lit(false)
	for lamp: SpotLight3D in _lights:
		lamp.visible = false
	lights_on = false
	if engine != EngineState.OFF:
		engine = EngineState.OFF
		engine_changed.emit(int(engine))
	if _exhaust != null:
		_exhaust.emitting = kind == Kind.CAR
	speed = 0.0


## A broken bike lies on its side with the front wheel bent.
func _fall_over() -> void:
	if multiplayer.is_server():
		(get_node(BikePush.NODE_NAME) as BikePush).release()
	limb.set_process(false)
	lay_down(_bike_look)


## True when a rider has the torch in one hand, so only the other one holds the bars. Known on every peer.
static func holds_torch(rider: Player) -> bool:
	return (rider.get_node(^"%Animator") as CharacterAnimator).light_on


## One tick of the balance on the rider's own peer.
func _balance(one_handed: bool, steer: float, delta: float, rider: Player) -> void:
	var lost: bool = balance.step(one_handed, speed, steer, delta)
	if one_handed and not _one_hand_told and speed > BikeBalance.MIN_SPEED:
		_one_hand_told = true
		rider.show_message("MSG_BIKE_ONE_HAND")
	if lost:
		rider.show_message("MSG_BIKE_FOOT_DOWN")


## A bike held with one hand leans as it wobbles: the rider's peer knows the lean, the others read it off its turning.
func _tilt_bike(delta: float) -> void:
	if spill != null and spill.lies():
		return
	(_bike_look as HeroBike).set_stand(driver() == 0)
	var lean: float = 0.0
	if is_multiplayer_authority():
		lean = balance.lean + (spill.lean() if spill != null else 0.0)
	elif driver() != 0:
		for player: Player in _players():
			if player.get_multiplayer_authority() == driver() and holds_torch(player):
				lean = clampf(-limb.steer / SEEN_STEER, -1.0, 1.0)
	_bike_look.rotation.z = lerpf(_bike_look.rotation.z, -lean * BIKE_TILT, clampf(delta * TILT_SMOOTHING, 0.0, 1.0))


## Every peer: what turns with the handlebar; null for a car.
func handlebar() -> Node3D:
	if _handlebar == null and _bike_look is HeroBike:
		_handlebar = _bike_look.find_child("Front", true, false) as Node3D
	return _handlebar


## Every peer: the model of it (BikeSpill lays it down).
func look() -> Node3D:
	return _bike_look


## The rider's feet are at this phase of the crank: the bike's own pedals go with them.
func turn_pedals(phase: float) -> void:
	var bike: HeroBike = _bike_look as HeroBike
	if bike != null:
		bike.turn_crank(phase)


## The viewer's own torch starts right above their bars and would burn them white: their bike is lit like their own
## hands, by what comes back of the beam (Flashlight.spare_own_body).
func _spare_from_torch(is_own: bool) -> void:
	if is_own == _is_spared:
		return
	_is_spared = is_own
	for node: Node in _bike_look.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = CharacterAnimator.OWN_BODY_LAYER if is_own else 1


## Every peer, for its own player: someone on foot who comes up to a broken bike is told the bikes are done for.
func _tell_broken_if_near() -> void:
	var now: int = GameClock.msec()
	if _broken_told_ms > 0 and now - _broken_told_ms < BROKEN_TELL_EVERY_MS:
		return
	for player: Player in _players():
		if player.is_multiplayer_authority() and not player.is_dead and player.vehicle == null \
				and player.global_position.distance_to(global_position) < BROKEN_TELL_REACH:
			_broken_told_ms = now
			player.show_message(MSG_BIKES_BROKEN)
			return


## The model of a bike as it lies after she broke it (also Arman's, which is no vehicle).
static func lay_down(look: Node3D) -> void:
	look.transform = look.transform * Transform3D(Basis(Vector3.BACK, LIE_ANGLE), Vector3(0.45, 0.16, 0.0))
	var wheel: Node3D = look.find_child("WheelF*", true, false) as Node3D
	if wheel != null:
		wheel.rotation.y += LYING_WHEEL


func _local_rider() -> Player:
	for player: Player in _players():
		if player.is_multiplayer_authority() and player.vehicle == self:
			return player
	return null


## The players of this vehicle's session (tests run a host and a client in one tree, each with its own API).
func _players() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.multiplayer == multiplayer:
			found.append(player)
	return found


## True inside an RPC that the host sent, or for a local call.
func _from_host() -> bool:
	var sender: int = multiplayer.get_remote_sender_id()
	return sender == 0 or sender == 1


## Host: nobody gets on yet; what the story tells whoever tries (a translation key, "" = free).
var not_yet: String = ""


## Host: not now, and why; the hand comes back.
func _say_no(player: Player, why: String) -> void:
	player.show_message(why)
	(player.get_node(^"%Interactor") as Interactor).refuse()


## Host only: a player used the vehicle (E on it while standing). A rider gets off through `request_exit`.
func _on_interacted(player: Player) -> void:
	if multiplayer.is_server() and kind == Kind.BIKE and is_wrecked and not player.is_dead:
		# It cannot be ridden or lifted: the player is told why, not left pressing E.
		_say_no(player, MSG_BIKES_BROKEN)
		return
	# The word of somebody far away may come when it is put away already: in its saddle they could not get off again.
	if not multiplayer.is_server() or player.is_dead or is_wrecked or is_pushed() or is_put_away:
		return
	if not_yet != "":
		_say_no(player, not_yet)
		return
	if tyres != null and tyres.is_flat():
		_say_no(player, MSG_FLAT)
		return
	if kind == Kind.BIKE and WalkBikeZone.covers(get_tree(), global_position):
		(get_node(BikePush.NODE_NAME) as BikePush).take(player)
		return
	var peer: int = player.get_multiplayer_authority()
	if BikePush.of_peer(peer, get_tree()) != null:
		return
	if occupants.has(peer):
		# A second press that left before the first was answered: the seat is theirs already, so the
		# answer is repeated, never turned into getting off.
		_send_state(peer)
		return
	var free: int = occupants.find(0)
	if free < 0:
		_say_no(player, "MSG_VEHICLE_FULL")
		return
	var next: Array[int] = occupants.duplicate()
	next[free] = peer
	_broadcast_seats(next)


## The local rider asks to get off (Interact while riding). The host decides; a peer the host does not
## seat at all is told so and stands up, so the button always gets a desynced rider off.
func request_exit() -> void:
	if multiplayer.is_server():
		_try_exit(multiplayer.get_unique_id())
	else:
		_request_exit.rpc_id(1)


## What the wheels stood on in the last step (StepSurface), for whoever simulates it; empty in the air, over a bump.
func floor_kind() -> StringName:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		if hit.get_normal().y > 0.7:
			return StepSurface.at(hit.get_collider() as Node, hit.get_position())
	return &""


## Host only: this peer leaves the vehicle (dead, or gone).
func release_rider(peer: int) -> void:
	_free_seat_of(peer)


## Whether a rider may get off now: a car only below 5 km/h (MC section 10.2), a bike any time.
func can_exit() -> bool:
	return kind == Kind.BIKE or absf(speed) <= EXIT_MAX_SPEED


## Host only: a rider asked to get off. A moving car says no.
func _try_exit(peer: int, player: Player = null) -> void:
	if seat_of(peer) < 0:
		_send_state(peer)
		return
	if not can_exit():
		var rider: Player = player if player != null else _player_of(peer)
		if rider != null:
			rider.show_message("MSG_VEHICLE_MOVING")
		return
	_free_seat_of(peer)


func _player_of(peer: int) -> Player:
	for player: Player in _players():
		if player.get_multiplayer_authority() == peer:
			return player
	return null


func _free_seat_of(peer: int) -> void:
	var seat: int = seat_of(peer)
	if seat >= 0:
		_free_seat(seat)


func _free_seat(seat: int, message: String = "") -> void:
	var peer: int = occupants[seat]
	var next: Array[int] = occupants.duplicate()
	next[seat] = 0
	_broadcast_seats(next)
	if message != "" and peer != 0:
		var rider: Player = _player_of(peer)
		if rider != null:
			rider.show_message(message)


func _on_peer_left(peer_id: int) -> void:
	_state_sent_ms.erase(peer_id)
	if multiplayer.is_server():
		_free_seat_of(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func _request_exit() -> void:
	if multiplayer.is_server():
		_try_exit(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func _request_throw() -> void:
	if multiplayer.is_server() and kind == Kind.BIKE and driver() == multiplayer.get_remote_sender_id():
		_free_seat(0, "MSG_CRASH")


## The host's seat list, sent to everybody (or to one peer). It is "any_peer" on purpose: the driver holds
## the vehicle's authority, and an "authority" RPC from the host would then be refused on every client,
## leaving a rider seated on their own screen only. Only the host's word is taken.
@rpc("any_peer", "call_local", "reliable")
## `revision` -1 (story scripts that set seats directly) counts as the next revision on every peer.
func _apply_occupants(next: Array[int], revision: int = -1) -> void:
	if not _from_host() or not VehicleRules.valid_occupants(next, seat_offsets.size()):
		return
	var before: Array[int] = occupants.duplicate()
	occupants = next
	seat_revision = revision if revision >= 0 else seat_revision + 1
	# The driver simulates; with nobody driving the host looks after the empty vehicle. Only the body:
	# its pads and parts stay the host's, so their own host RPCs keep working.
	set_multiplayer_authority(driver() if driver() != 0 else 1, false)
	if driver() != (before[0] if not before.is_empty() else 0):
		# A new simulator starts from where this copy shows the vehicle now.
		_target_pose = global_transform
	_seats_changed(before)
	_reconcile_riders(before)
	if driver() == 0 and multiplayer.is_server():
		_seat_holds.clear()


## Makes this peer's own players agree with the seat list: a newly named player sits down, a rider the list
## does not name (or names in another seat) gets off or moves. A player the list names who is not aboard
## (sent to a spawn point, for example) asks the host to free the seat.
func _reconcile_riders(before: Array[int]) -> void:
	for player: Player in _players():
		if not player.is_multiplayer_authority():
			continue
		var peer: int = player.get_multiplayer_authority()
		var now_in: int = occupants.find(peer)
		var aboard: bool = player.vehicle == self
		if now_in < 0:
			_seated_here.erase(peer)
		if now_in >= 0 and aboard and player.seat != now_in:
			player.board(self, now_in)
		elif now_in >= 0 and not aboard and before.find(peer) != now_in and not player.is_dead:
			player.board(self, now_in)
			_seated_here[peer] = true
		elif now_in < 0 and aboard:
			_stand_up(player)
		elif now_in >= 0 and not aboard:
			_ask_release(peer)


func _stand_up(player: Player) -> void:
	var from_seat: int = clampi(player.seat, 0, seat_offsets.size() - 1)
	player.view_yaw_offset = 0.0
	player.leave_vehicle(exit_point(from_seat))


## Every SEAT_AUDIT_SECONDS a client whose player rides here, or is listed here, asks the host for the list:
## the answer makes the rider agree with the host (see _reconcile_riders), so a disagreement heals within
## about a second. A player this peer seated who is no longer aboard (sent to a spawn point) asks to be released.
func _audit_seats(delta: float) -> void:
	_audit_clock -= delta
	if _audit_clock > 0.0:
		return
	_audit_clock = SEAT_AUDIT_SECONDS
	var asks: bool = false
	for player: Player in _players():
		if not player.is_multiplayer_authority():
			continue
		var peer: int = player.get_multiplayer_authority()
		var aboard: bool = player.vehicle == self
		var listed: int = seat_of(peer)
		if listed >= 0 and not aboard:
			_ask_release(peer)
		asks = asks or aboard or listed >= 0
	if asks and not multiplayer.is_server():
		_request_seat_state.rpc_id(1)


## This peer's player is in the list but not aboard: the host frees that seat. Only for a player a list sat
## down here (a seat written by hand, as test harnesses do, is left alone), once per seat list.
func _ask_release(peer: int) -> void:
	if not _seated_here.has(peer) or _release_asked_for == seat_revision:
		return
	_release_asked_for = seat_revision
	if multiplayer.is_server():
		_release_unseated(peer, seat_revision)
	else:
		_request_release.rpc_id(1, seat_revision)


## Host: a peer says it is not aboard although it holds a seat (it was moved to a spawn point). Only its own
## seat, only for the current seat list (a late request must not throw off a rider who just sat down again),
## and from a moving car only if its body is really elsewhere.
func _release_unseated(peer: int, revision: int) -> void:
	if not multiplayer.is_server() or revision != seat_revision:
		return
	var seat_index: int = seat_of(peer)
	if seat_index < 0:
		return
	var player: Player = _player_of(peer)
	if player != null and player.is_multiplayer_authority() and player.vehicle == self:
		return
	if not can_exit() and player != null and player.global_position.distance_to(seat_transform(seat_index).origin) < RELEASE_DISTANCE:
		return
	_free_seat(seat_index)


@rpc("any_peer", "call_remote", "reliable")
func _request_release(revision: int) -> void:
	if multiplayer.is_server():
		_release_unseated(multiplayer.get_remote_sender_id(), revision)


## Host: a peer asks for the seat list (its rider audit). Answered to that peer only, at most every 250 ms.
@rpc("any_peer", "call_remote", "reliable")
func _request_seat_state() -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var now: int = GameClock.msec()
	if now - int(_state_sent_ms.get(sender, -SEAT_STATE_MIN_INTERVAL_MS)) < SEAT_STATE_MIN_INTERVAL_MS:
		return
	_state_sent_ms[sender] = now
	_send_state(sender)


## The simulating peer's pose. Checked by sender, not by RPC mode: while a seat change travels, peers
## briefly disagree about who simulates, and a stray pose is then dropped quietly. `revision` is the seat list the
## sender knew: a pose from before the host moved the vehicle or changed its seats must not pull it back to the old
## place (over the internet it still arrives after the move, and the bike with its rider went back to the first map).
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _apply_pose(where: Transform3D, new_speed: float, new_controls: Vector3, revision: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if revision != seat_revision:
		return
	if sender != get_multiplayer_authority() or is_multiplayer_authority() or not PoseCheck.is_speed(new_speed) or not new_controls.is_finite():
		return
	# A pose that is no place at all would stay with everything it is blended into.
	if not PoseCheck.is_pose(where):
		return
	_target_pose = where
	speed = new_speed
	controls = new_controls.clamp(Vector3(-1.0, 0.0, 0.0), Vector3.ONE)


## Host: somebody has just come in: a vehicle stands where it stands, and is as broken and as full as it is.
func _send_everything(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_apply_standing.rpc_id(peer_id, global_position, rotation.y, health, is_wrecked, rams, int(engine))
	_apply_parts.rpc_id(peer_id, hood_open, glovebox_opened, cabin_searched)
	if storage != null:
		storage.send_state(peer_id)
	if fuel != null:
		fuel.send_state(peer_id)
	_send_state(peer_id)


## A newcomer's copy only.
@rpc("any_peer", "call_remote", "reliable")
func _apply_standing(at: Vector3, yaw: float, new_health: float, wrecked: bool, ram_count: int, new_engine: int) -> void:
	if not _from_host() or new_engine < 0 or new_engine > int(EngineState.STALLED):
		return
	_restore(at, yaw, new_health, wrecked, ram_count)
	if new_engine != int(engine):
		engine = new_engine as EngineState
		engine_changed.emit(new_engine)


func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if peer_id == multiplayer.get_unique_id():
		_apply_occupants(occupants, seat_revision)
	elif multiplayer.get_peers().has(peer_id):
		_apply_occupants.rpc_id(peer_id, occupants, seat_revision)


## Host: a change of the seats, to everybody, under the next revision.
func _broadcast_seats(next: Array[int]) -> void:
	if multiplayer.is_server():
		_apply_occupants.rpc(next, seat_revision + 1)


## A running car is heard 20 m around for as long as it is driven; a bike makes no engine noise.
func _make_engine_noise(delta: float) -> void:
	_noise_clock -= delta
	if kind == Kind.BIKE:
		_make_corn_noise(delta)
	if _noise_clock > 0.0 or engine_noise_radius <= 0.0 or is_wrecked:
		return
	# A car that needs its ignition is heard while the engine RUNS (even with nobody in it); an old-style car while driven.
	if ignition_required:
		if engine != EngineState.RUNNING:
			return
	elif driver() == 0:
		return
	_noise_clock = NOISE_EVERY
	NoiseSystem.report(global_position, engine_noise_radius, NoiseSystem.Kind.ENGINE, driver())


## A bike in the corn rustles: 10 m every 0.5 s above 2 m/s.
func _make_corn_noise(delta: float) -> void:
	_corn_clock -= delta
	if _corn_clock > 0.0 or surface != &"corn" or absf(speed) < VehicleRules.CORN_NOISE_MIN_SPEED or driver() == 0:
		return
	_corn_clock = NOISE_EVERY
	NoiseSystem.report(global_position, VehicleRules.CORN_NOISE_RADIUS, NoiseSystem.Kind.ENGINE, driver())


## The peer of whoever has their hands on it: they honk or ring. How the bell sounds only they know (BikeBell.voice_of).
func ring(rider: Player) -> void:
	var voice: BikeBell.Voice = BikeBell.voice_of(rider) if kind == Kind.BIKE else BikeBell.Voice.CALM
	if multiplayer.is_server():
		_sound_signal(multiplayer.get_unique_id(), voice)
	else:
		_request_signal.rpc_id(1, voice)


## Host only: the driver honks (car, 60 m) or rings the bell (bike, BikeBell.NOISE), also while they walk it.
func _sound_signal(peer: int, voice: BikeBell.Voice) -> void:
	if not multiplayer.is_server() or _signal_clock > 0.0 or is_wrecked or peer not in [driver(), _pusher()] or peer == 0:
		return
	_signal_clock = SIGNAL_COOLDOWN
	var radius: float = HORN_RADIUS if kind == Kind.CAR else BikeBell.NOISE[voice]
	NoiseSystem.report(global_position, radius, NoiseSystem.Kind.ENGINE, peer)
	_play_signal.rpc(voice)
	if kind == Kind.BIKE:
		BikeBell.tell(self, peer, voice)


func _pusher() -> int:
	var push: BikePush = get_node_or_null(BikePush.NODE_NAME) as BikePush
	return push.pusher if push != null else 0


@rpc("any_peer", "call_remote", "reliable")
func _request_signal(voice: int) -> void:
	if multiplayer.is_server():
		_sound_signal(multiplayer.get_remote_sender_id(), BikeBell.voice_from(voice))


@rpc("any_peer", "call_local", "reliable")
func _play_signal(voice: int) -> void:
	if not _from_host():
		return
	if kind == Kind.BIKE:
		BikeBell.play(self, BikeBell.voice_from(voice))
	else:
		Sfx.play_at(self, "hit_metal", global_position, 2.0, 0.6, 70.0)


## Checkpoint save (TA section 10): where the vehicle stands and what is left of it. Nobody is aboard on a restore.
func get_state() -> Dictionary:
	var state: Dictionary = {
		"at": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y,
		"health": health, "wrecked": is_wrecked, "rams": rams,
		"hood": hood_open, "glovebox": glovebox_opened, "cabin": cabin_searched, "coughs": coughs_left,
	}
	if fuel != null:
		state["fuel"] = fuel.get_state()
	if storage != null:
		state["storage"] = storage.get_state()
	if tyres != null:
		state["tyres"] = int(tyres.state)
	if kind == Kind.BIKE and lamp != null:
		state["lamp"] = lamp.is_lit
	return state


## Host only. A wreck stays a wreck: restoring never repairs or moves one that is already down.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved_at: Variant = state.get("at")
	var at: Vector3 = global_position
	if saved_at is Array and (saved_at as Array).size() == 3 and not is_wrecked:
		var parts: Array = saved_at as Array
		var valid: bool = true
		for part: Variant in parts:
			valid = valid and (part is float or part is int) and is_finite(float(part)) and absf(float(part)) < 100000.0
		if valid:
			at = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	var saved_health: Variant = state.get("health", health)
	var wanted: float = clampf(float(saved_health), 0.0, max_health) if (saved_health is float or saved_health is int) else health
	if not restore_health and not is_wrecked:
		wanted = max_health
	var saved_yaw: Variant = state.get("yaw", rotation.y)
	var yaw: float = float(saved_yaw) if (saved_yaw is float or saved_yaw is int) and is_finite(float(saved_yaw)) else rotation.y
	if restore_health:
		wanted = minf(wanted, health)
	var saved_wreck: Variant = state.get("wrecked", false)
	var wrecked: bool = restore_health and (is_wrecked or (saved_wreck is bool and saved_wreck))
	var ram_count: int = int(state.get("rams", 0)) if restore_health and (state.get("rams", 0) is int or state.get("rams", 0) is float) else 0
	_restore.rpc(at, yaw, wanted, wrecked, ram_count)
	_restore_extras(state)


## Host: fuel, trunk, hood, glovebox and the cough counter come back as the save had them; the engine is off.
func _restore_extras(state: Dictionary) -> void:
	if fuel != null and state.get("fuel") is Dictionary:
		fuel.set_state(state["fuel"] as Dictionary)
	if storage != null and state.get("storage") is Dictionary:
		storage.set_state(state["storage"] as Dictionary)
	if tyres != null:
		tyres.set_to(BikeTyres.state_from(state.get("tyres")))
	coughs_left = clampi(int(state.get("coughs", coughs_left)) if (state.get("coughs", 0) is int or state.get("coughs", 0) is float) else coughs_left, 0, 4)
	_apply_parts.rpc(str(state.get("hood", false)) == "true", str(state.get("glovebox", false)) == "true", str(state.get("cabin", false)) == "true")
	if kind == Kind.BIKE and lamp != null:
		var was_lit: Variant = state.get("lamp")
		lamp.put((was_lit if was_lit is bool else true) and not is_wrecked)
	else:
		_apply_lights.rpc(false)
	# What was found before the save is out of its hiding place again; where it lies or who has it, it tells itself.
	if glovebox_opened:
		_let_out(glovebox_items)
	if cabin_searched:
		_let_out(cabin_items)


func _let_out(names: Array[String]) -> void:
	for item_name: String in names:
		var item: WorldItem = get_parent().get_node_or_null(item_name) as WorldItem
		if item != null and item.dormant:
			_apply_reveal.rpc(item.get_path())


## The host's restore, sent to everybody. The driver may hold the authority, so any peer may receive it, from the host only.
@rpc("any_peer", "call_local", "reliable")
func _restore(at: Vector3, yaw: float, new_health: float, wrecked: bool, ram_count: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != 1:
		return
	if not is_wrecked:
		global_position = at
		rotation = Vector3(0.0, yaw, 0.0)
		reset_physics_interpolation()
	_target_pose = global_transform
	_last_floor_pose = Transform3D.IDENTITY
	velocity = Vector3.ZERO
	speed = 0.0
	health = 0.0 if is_wrecked else new_health
	rams = ram_count
	var empty: Array[int] = []
	empty.resize(occupants.size())
	empty.fill(0)
	seats_at_once = true
	_apply_occupants(empty, seat_revision + 1)
	seats_at_once = false
	_sputter = 0.0
	_crank_left = 0.0
	_seat_holds.clear()
	if engine != EngineState.OFF:
		engine = EngineState.OFF
		engine_changed.emit(int(engine))
	if wrecked and not is_wrecked:
		_apply_wreck()


# ---- engine, fuel, seat actions (host decides, M10 / M13) -------------------------------------------

## Host: the chapter calls this when the last repair is done: the next crank only coughs, the one after runs.
func note_repaired() -> void:
	coughs_left = VehicleRules.COUGH_ATTEMPTS - 1


## Host: the engine goes to `state` on every peer.
func set_engine(state: EngineState) -> void:
	if multiplayer.is_server() and state != engine:
		_apply_engine.rpc(int(state))


@rpc("any_peer", "call_local", "reliable")
func _apply_engine(state: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender != 0 and sender != 1) or state < 0 or state > int(EngineState.STALLED):
		return
	engine = state as EngineState
	engine_changed.emit(state)


func _tick_host(delta: float) -> void:
	_tick_seat_holds(delta)
	if not ignition_required or is_wrecked:
		return
	if engine == EngineState.CRANKING:
		_crank_left -= delta
		if _crank_left <= 0.0:
			_finish_crank()
	elif engine == EngineState.RUNNING and fuel != null:
		fuel.burn(VehicleRules.burn(surface, speed, delta))
	if _sputter_host > 0.0:
		_sputter_host -= delta
		if _sputter_host <= 0.0 and engine == EngineState.RUNNING:
			set_engine(EngineState.STALLED)


## The tank ran dry: the engine sputters for 2 s (the speed fades), then stalls.
func _on_fuel_empty() -> void:
	choke()


## Host: the engine sputters and dies, whatever is wrong with it.
func choke() -> void:
	if multiplayer.is_server() and ignition_required and engine == EngineState.RUNNING:
		_sputter_host = VehicleRules.SPUTTER_SECONDS
		_apply_sputter.rpc(VehicleRules.SPUTTER_SECONDS)


@rpc("any_peer", "call_local", "reliable")
func _apply_sputter(seconds: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0 or sender == 1:
		_sputter = clampf(seconds, 0.0, 5.0)
		VehSfx.play_at(self, "cough", global_position, 0.0, 0.9, 30.0)


func _begin_crank() -> void:
	if not engine_off() or is_wrecked:
		return
	_unsaid = ""
	set_engine(EngineState.CRANKING)
	_crank_left = VehicleRules.CRANK_SECONDS
	NoiseSystem.report(global_position, VehicleRules.CRANK_NOISE, NoiseSystem.Kind.ENGINE, driver())
	_apply_crank_sound.rpc("crank")


func _finish_crank() -> void:
	var has_fuel: bool = fuel == null or fuel.litres > 0.0
	var ok: bool = not can_start.is_valid() or bool(can_start.call())
	var result: StringName = VehicleRules.crank_result(has_fuel, ok, coughs_left)
	match result:
		&"run":
			_sputter_host = 0.0
			set_engine(EngineState.RUNNING)
		&"cough":
			coughs_left -= 1
			set_engine(EngineState.OFF)
			NoiseSystem.report(global_position, VehicleRules.CRANK_NOISE, NoiseSystem.Kind.ENGINE, driver())
			_apply_crank_sound.rpc("cough")
			_tell_driver("VEH_MSG_COUGH")
		_:
			set_engine(EngineState.OFF)
			_tell_driver("VEH_MSG_NO_FUEL" if not has_fuel else _wont_start_key())


func _tell_driver(message_key: String) -> void:
	var who: Player = _player_of(driver())
	if is_hushed:
		_unsaid = message_key
	elif who != null:
		who.show_message(message_key)


func _wont_start_key() -> String:
	return str(wont_start_message.call()) if wont_start_message.is_valid() else "VEH_MSG_WONT_START"


@rpc("any_peer", "call_local", "reliable")
func _apply_crank_sound(sound: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0 or sender == 1:
		VehSfx.play_at(self, sound, global_position, 0.0, 1.0, 40.0)


@rpc("any_peer", "call_remote", "reliable")
func _request_seat_hold(on: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if not occupants.has(sender):
		return
	if on:
		_seat_holds[sender] = 0.0
	else:
		_seat_holds.erase(sender)


func _tick_seat_holds(delta: float) -> void:
	for peer: int in _seat_holds.keys():
		var seat_index: int = seat_of(peer)
		var action: VehicleRules.SeatAction = _seat_action(seat_index)
		var player: Player = _player_of(peer)
		if seat_index < 0 or action == VehicleRules.SeatAction.NONE or player == null or player.is_dead or is_wrecked:
			_seat_holds.erase(peer)
			continue
		_seat_holds[peer] = float(_seat_holds[peer]) + delta
		if float(_seat_holds[peer]) >= VehicleRules.hold_seconds(action):
			_seat_holds.erase(peer)
			_perform(action, player)


func _perform(action: VehicleRules.SeatAction, player: Player) -> void:
	match action:
		VehicleRules.SeatAction.CRANK:
			_begin_crank()
		VehicleRules.SeatAction.GLOVEBOX:
			open_glovebox(player)
		VehicleRules.SeatAction.SEARCH:
			search_cabin(player)
	seat_action_done.emit(int(action), player)


## Hides a dormant item in the glovebox / under the rear seat (call on every peer, in the level's `_ready`).
func stash_in_glovebox(item: WorldItem) -> void:
	item.set_dormant(true)
	glovebox_items.append(item.name)


func stash_in_cabin(item: WorldItem) -> void:
	item.set_dormant(true)
	cabin_items.append(item.name)


## Host: opens the glovebox: its items drop beside the car (once).
func open_glovebox(player: Player) -> void:
	if not multiplayer.is_server() or player.is_dead:
		return
	if glovebox_opened or glovebox_items.is_empty():
		_apply_parts.rpc(hood_open, true, cabin_searched)
		player.show_message("MSG_NOTHING_HERE")
		return
	_apply_parts.rpc(hood_open, true, cabin_searched)
	_reveal(glovebox_items)


## Host: the rear-seat search (hold 2 s): the items under the seat drop beside the car (once).
func search_cabin(player: Player) -> void:
	if not multiplayer.is_server() or player.is_dead:
		return
	if cabin_searched or cabin_items.is_empty():
		_apply_parts.rpc(hood_open, glovebox_opened, true)
		player.show_message("MSG_NOTHING_HERE")
		return
	_apply_parts.rpc(hood_open, glovebox_opened, true)
	_reveal(cabin_items)


func _reveal(names: Array[String]) -> void:
	var index: int = 0
	for item_name: String in names:
		var item: WorldItem = get_parent().get_node_or_null(item_name) as WorldItem
		if item == null or not item.dormant:
			continue
		var at: Vector3 = global_position + global_basis.x * 1.7 + global_basis.z * (0.3 * float(index)) + Vector3.UP * 0.8
		_apply_reveal.rpc(item.get_path())
		item.release(at, Vector3.ZERO)
		index += 1
	VehSfx.play_at(self, "rummage", global_position, 0.0, 1.0, 15.0)


@rpc("any_peer", "call_local", "reliable")
func _apply_reveal(path: NodePath) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	var item: WorldItem = get_node_or_null(path) as WorldItem
	if (sender == 0 or sender == 1) and item != null:
		item.set_dormant(false)


@rpc("any_peer", "call_local", "reliable")
func _apply_parts(hood: bool, glovebox: bool, cabin: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != 1:
		return
	if hood != hood_open and _hood_lid != null:
		create_tween().tween_property(_hood_lid, "rotation:x", deg_to_rad(55.0) if hood else 0.0, 0.25)
		if is_inside_tree():
			Sfx.play_at(self, "slam_metal", _hood_lid.global_position, -6.0, 1.3, 25.0)
	hood_open = hood
	if _hood_lid != null:
		_hood_lid.visible = hood
	glovebox_opened = glovebox
	cabin_searched = cabin
	parts_changed.emit()


# ---- seat cycling ----------------------------------------------------------------------------------

## Whether riders may climb from seat to seat without getting out.
func allows_cycle() -> bool:
	return true


func _ask_cycle() -> void:
	if not allows_cycle():
		return
	if multiplayer.is_server():
		_request_cycle()
	else:
		_request_cycle.rpc_id(1)


## A seated rider asks to move to the next free seat. The driver leaves seat 0 only below 5 km/h.
@rpc("any_peer", "call_remote", "reliable")
func _request_cycle() -> void:
	if not multiplayer.is_server() or is_wrecked or not allows_cycle():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	var from: int = seat_of(sender)
	if from < 0:
		return
	var target: int = VehicleRules.next_seat(occupants, from, can_exit())
	if target < 0:
		var rider: Player = _player_of(sender)
		if rider != null:
			rider.show_message("MSG_VEHICLE_MOVING" if from == 0 and not can_exit() else "MSG_VEHICLE_FULL")
		return
	var next: Array[int] = occupants.duplicate()
	next[from] = 0
	next[target] = sender
	_broadcast_seats(next)


# ---- trunk, hood, filler -----------------------------------------------------------------------------

func _build_parts() -> void:
	VehicleParts.tap_pad(self, "HoodPad", VehicleParts.HOOD_SIZE, VehicleParts.HOOD_AT, "VEH_PROMPT_HOOD", _on_hood_pad)
	VehicleParts.tap_pad(self, "TrunkPad", VehicleParts.TRUNK_SIZE, VehicleParts.TRUNK_AT, "VEH_PROMPT_TRUNK", _on_trunk_pad)
	VehicleParts.tap_pad(self, "GloveboxPad", VehicleParts.GLOVEBOX_SIZE, VehicleParts.GLOVEBOX_AT, "VEH_PROMPT_GLOVEBOX", _on_glovebox_pad)
	var search: RepairPoint = VehicleParts.hold_pad(self, "SearchPad", VehicleParts.SEARCH_SIZE, VehicleParts.SEARCH_AT, "PROMPT_SEARCH", VehicleRules.SEARCH_HOLD, search_cabin)
	search.noise_radius = 4.0
	_filler = VehicleParts.hold_pad(self, "FillerPad", VehicleParts.FILLER_SIZE, VehicleParts.FILLER_AT, "FUEL_PROMPT_POUR", VehicleRules.POUR_MIN_SECONDS, _on_pour_done)
	_filler.may_start = _may_pour
	_filler.noise_radius = 4.0
	_filler.noise_every = 1.0
	_filler.step_sound = "glug"


func _on_hood_pad(player: Player) -> void:
	if multiplayer.is_server() and not player.is_dead and not is_wrecked:
		_apply_parts.rpc(not hood_open, glovebox_opened, cabin_searched)


func _on_glovebox_pad(player: Player) -> void:
	open_glovebox(player)


func _on_trunk_pad(player: Player) -> void:
	if not multiplayer.is_server() or storage == null or is_wrecked:
		return
	var at: Vector3 = global_position + global_basis.z * (2.0 + VehicleStorage.TAKE_OUT_DISTANCE) + Vector3.UP * 0.5
	var message: String = storage.use(player, at)
	if message != "":
		player.show_message(message)
	else:
		Sfx.play_at(self, "door_open", global_position + global_basis.z * 2.0, -4.0, 1.0, 20.0)


## The hold on the filler cap may start with a can that has petrol in the hands; its length follows the litres.
func _may_pour(player: Player) -> bool:
	var can: WorldItem = player.inventory.held_item()
	if can == null or not FuelCan.is_can(can) or fuel == null:
		player.show_message("FUEL_MSG_NEED_CAN")
		return false
	var litres: float = FuelCan.litres_of(can)
	if litres <= 0.0:
		player.show_message("FUEL_MSG_CAN_EMPTY")
		return false
	if fuel.litres >= fuel.capacity - 0.001:
		player.show_message("FUEL_MSG_TANK_FULL")
		return false
	_filler.seconds = VehicleRules.pour_seconds(litres)
	return true


## Host: the pour hold ran out. All or nothing: what fits goes in, the rest stays in the can.
func _on_pour_done(player: Player) -> void:
	var can: WorldItem = player.inventory.held_item()
	if can == null or not FuelCan.is_can(can) or fuel == null:
		return
	var holder: FuelCan = FuelCan.of(can)
	var left: float = fuel.add(holder.litres)
	holder.set_litres(left)
	if _filler != null:
		_filler.seconds = VehicleRules.POUR_MIN_SECONDS


# ---- gates -----------------------------------------------------------------------------------------

## The driver's peer saw a gate and was fast enough: the host decides whether it broke.
func _on_gate_hit(gate: VehicleBreakable, hit_speed: float) -> void:
	if multiplayer.is_server():
		_smash(gate, hit_speed)
	else:
		_report_gate.rpc_id(1, gate.get_path(), hit_speed)


func _smash(gate: VehicleBreakable, hit_speed: float) -> void:
	if gate.try_break(hit_speed):
		hurt(gate.damage)


@rpc("any_peer", "call_remote", "reliable")
func _report_gate(path: NodePath, hit_speed: float) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != driver() or not is_finite(hit_speed):
		return
	var gate: VehicleBreakable = get_node_or_null(path) as VehicleBreakable
	if gate != null and global_position.distance_to(gate.global_position) < 12.0 and hit_speed >= gate.min_speed * 0.9:
		_smash(gate, maxf(hit_speed, gate.min_speed))


func _build_body() -> void:
	_build_shapes()
	_bike_look = _build_look()
	if kind == Kind.CAR:
		_build_lights()
	_exhaust = Vfx.smoke(self, exhaust_color, 6, 0.3)
	_exhaust.position = Vector3(0.0, 0.5, 1.9 if kind == Kind.CAR else 0.8)
	_engine = Sfx.make_loop("engine_bike" if kind == Kind.BIKE else "engine_car", self, -6.0, 45.0)


## What it is solid with.
func _build_shapes() -> void:
	var size: Vector3 = Vector3(0.5, 1.0, 1.9) if kind == Kind.BIKE else Vector3(1.9, 1.1, 4.0)
	if own_size != Vector3.ZERO:
		size = own_size
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	add_child(shape)


## What it looks like, in the tree and moving by itself; returns the model.
func _build_look() -> Node3D:
	var model: Node3D = own_body
	if model == null:
		model = HeroBike.spawn(HeroBike.colour_by_name(name)) if kind == Kind.BIKE else PsxMaterial.spawn(CAR_MODEL)
	if kind == Kind.BIKE:
		# Its lamp is switched over the net: the same path on every peer.
		model.name = "HeroBike"
	add_child(model)
	if kind == Kind.BIKE:
		RideMarkers.add_bike(model)
		lamp = BikeLamp.add_to(model)
		tyres = BikeTyres.add_to(self, model as HeroBike)
	else:
		RideMarkers.add_car(model)
	limb = LimbAnimator.attach(model, self, LimbAnimator.Kind.BICYCLE if kind == Kind.BIKE else LimbAnimator.Kind.CAR)
	if kind == Kind.CAR:
		_hood_lid = Graybox.visual(self, Vector3(1.5, 0.05, 0.9), Vector3(0.0, 1.1, -1.45), Color(0.3, 0.3, 0.2))
		_hood_lid.visible = false
	return model


## Two headlamps (35 m, 40 degree cone) and a lit box around the car: its occupants count as lit for monster eyes.
func _build_lights() -> void:
	for side: float in [-0.6, 0.6]:
		var lamp: SpotLight3D = SpotLight3D.new()
		lamp.name = "Headlight%s" % ("L" if side < 0.0 else "R")
		lamp.position = Vector3(side, 0.8, -2.0)
		lamp.spot_range = VehicleRules.HEADLIGHT_RANGE
		lamp.spot_angle = VehicleRules.HEADLIGHT_CONE_DEG / 2.0
		lamp.light_energy = 9.0
		lamp.light_color = Color(1.0, 0.95, 0.8)
		lamp.shadow_enabled = false
		lamp.visible = false
		add_child(lamp)
		_lights.append(lamp)
	# The lamps sit so low that they only graze the ground: this one, over the bonnet, shows what the wheels come to.
	var wash: SpotLight3D = SpotLight3D.new()
	wash.name = "HeadlightGround"
	wash.position = Vector3(0.0, 1.9, -2.4)
	wash.rotation.x = deg_to_rad(-28.0)
	wash.spot_range = 20.0
	wash.spot_angle = 42.0
	wash.light_energy = 3.0
	wash.light_color = Color(1.0, 0.95, 0.8)
	wash.shadow_enabled = false
	wash.visible = false
	add_child(wash)
	_lights.append(wash)
	_lit_area = LitArea.new()
	_lit_area.name = "HeadlightGlow"
	_lit_area.size = Vector3(3.5, 3.0, 6.0)
	_lit_area.position = Vector3(0.0, 1.0, 0.0)
	var lamps: Array[Light3D] = []
	lamps.assign(_lights)
	_lit_area.lamps = lamps
	add_child(_lit_area)
