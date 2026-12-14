class_name Ch5Rules
extends RefCounted
## The pure rules and numbers of chapter 5 (docs/chapters/ch5_mechanics.md). No nodes: tests read
## these directly. Sources: GDD sections 8, 9.2, 9.3, 11, 14.

enum Stage { INACTIVE, CHARGE, INSTALL, START, READY, CHASE, FINALE, DONE }
enum Burn { NONE, FIRE, DONE }
enum GateState { CLOSED, OPENING, OPEN, CLOSING }
enum Light { NOTHING, FLICKER, BURN }
enum Press { REFUSED, IGNORED, OPENED, EXTENDED }

# ---- P13: battery hold-out ----
const CHARGER_NOISE_RADIUS: float = 25.0
const CHARGER_NOISE_EVERY: float = 1.0
const WAVE_FIRST: float = 5.0
const WAVE_EVERY: float = 20.0
const WAVE_RETRY: float = 5.0
const WAVE_TRIES: int = 3
const INSTALL_HOLD: float = 5.0
const INSTALL_CLANK_RADIUS: float = 8.0
const START_ATTEMPTS_TO_RUN: int = 2
const START_COUGH_RADIUS: float = 20.0

# ---- P15: Ashes ----
const POUR_HOLD: float = 3.0
const POURS_PER_CANISTER: int = 3
const FLICKER_SECONDS: float = 3.0
const FLICKER_NOISE: float = 12.0
const FIRE_SPREAD_SECONDS: float = 8.0
const FIRE_SECONDS: float = 60.0
const BURN_DEATH_SECONDS: float = 6.0
const FARMER_LEAVES_AFTER: float = 3.0
const FARMER_WALK_SPEED: float = 3.6
const FARMER_MAX_WALK: float = 45.0
const HERD_PANIC_SECONDS: float = 6.0
const ZORKA_ENRAGE: float = 1.15

# ---- P14: gate ----
const GATE_OPEN_SECONDS: float = 20.0
const GATE_MOVE_SECONDS: float = 1.5
const GATE_REPRESS_WINDOW: float = 10.0
const GATE_WARN_SECONDS: float = 5.0
const GATE_MOTOR_RADIUS: float = 20.0
const GATE_BUZZER_RADIUS: float = 15.0
const GATE_LIFT: float = 4.6

# ---- the chase ----
const CHASE: Dictionary = {
	"start_gap": 30.0, "target_gap": 17.5, "gap_min": 10.0, "gap_max": 25.0,
	"slow_speed": 6.0, "cruise_speed": 15.0, "gain": 0.6, "boost": 5.0, "ease": 4.0, "floor_speed": 7.0, "top_speed": 21.0,
	"first_lunge": 20.0, "lunge_every": 25.0, "lunge_warn": 1.2, "lunge_seconds": 2.5, "lunge_bonus": 4.0,
	"ram_gap": 4.0, "ram_cooldown": 2.5, "ram_recoil_gap": 12.0, "ram_slow": 0.6,
	"flare_fall_back": 40.0, "flare_immune": 8.0, "retreat_speed": 26.7,
	"shot_fall_back": 15.0, "shot_immune": 4.0, "road_top_speed": 15.0, "give_up_gap": 60.0, "chase_fuel_floor": 0.05,
	"bang_fall_back": 12.0, "bottle_fall_back": 5.0, "startle_cooldown": 3.0,
	"bang_radius": 30.0, "bottle_radius": 19.0,
	"obstacle_damage": 10.0, "ditch_speed_cap": 9.0,
	"appear_after": 2.0, "start_line_z": 62.0,
}

# ---- the finale ----
const FINALE: Dictionary = {
	"cap_speed": 14.0, "zorka_appears": 1.5, "zorka_charges": 2.5, "impact_gap": 3.2, "snap_after": 14.0,
	"zorka_start_z": 668.0, "limp_speed": 6.0, "after_impact_beat": 3.0, "end_beat": 6.0, "trigger_z": 575.0,
}

# ---- where things stand, as offsets from the shells of the farm (builder C builds the shells) ----
const CHARGER_OFFSET: Vector3 = Vector3(3.5, 0.0, -3.5)
const SHELF_OFFSET: Vector3 = Vector3(-4.5, 0.0, -4.5)
const CANISTER_OFFSET: Vector3 = Vector3(2.5, 0.3, 1.0)
## Behind the police car (the car's own space: -Z is its front).
const TRUNK_OFFSET: Vector3 = Vector3(0.0, 0.0, 3.6)
const ITEM_RETURN_SECONDS: float = 30.0


## 75 s for one or two players, 90 s for three or four: the column of the difficulty table (GDD section 14).
static func holdout_seconds(players: int) -> float:
	return DifficultyTable.for_players(players).holdout_seconds


## Rams that wreck the car (4 for every team size).
static func rams_to_crash(players: int) -> int:
	return DifficultyTable.for_players(players).rams_to_crash


## The charging seconds at which a monster is sent to the shed.
static func wave_times(required: float) -> Array[float]:
	var times: Array[float] = []
	var at: float = WAVE_FIRST
	while at < required:
		times.append(at)
		at += WAVE_EVERY
	return times


## Which monster a wave sends: even waves the cow, odd waves the farmer.
static func wave_is_cow(index: int) -> bool:
	return index % 2 == 0


## The charge after one tick: it grows only while the battery sits in a powered charger.
static func charge_step(charge: float, required: float, delta: float, running: bool) -> float:
	if not running:
		return charge
	return minf(charge + delta, required)


## What lighting the fuel does for a set of poured spots.
static func light_result(poured: Array[bool]) -> Light:
	var count: int = poured.count(true)
	if count == 0:
		return Light.NOTHING
	return Light.BURN if count == poured.size() else Light.FLICKER


## Burn exposure after a tick: it fills inside the burning barn and drains outside.
static func burn_exposure(current: float, inside: bool, delta: float) -> float:
	return clampf(current + (delta if inside else -delta), 0.0, BURN_DEATH_SECONDS)


static func burn_is_lethal(exposure: float) -> bool:
	return exposure >= BURN_DEATH_SECONDS


## What a press of the gate button does in a state with `left` seconds on the timer.
static func gate_press(car_ready: bool, state: GateState, left: float) -> Press:
	if not car_ready:
		return Press.REFUSED
	match state:
		GateState.CLOSED, GateState.CLOSING:
			return Press.OPENED
		GateState.OPEN:
			return Press.EXTENDED if left <= GATE_REPRESS_WINDOW else Press.IGNORED
	return Press.IGNORED


## One tick of the gate: returns {"state", "left"}. `blocked` is the safety sensor.
static func gate_tick(state: GateState, left: float, delta: float, blocked: bool, locked_open: bool) -> Dictionary:
	var next: GateState = state
	var remaining: float = left
	match state:
		GateState.OPENING:
			remaining -= delta
			if remaining <= 0.0:
				next = GateState.OPEN
				remaining = GATE_OPEN_SECONDS
		GateState.OPEN:
			if not locked_open:
				remaining = maxf(remaining - delta, 0.0)
				if remaining <= 0.0 and not blocked:
					next = GateState.CLOSING
					remaining = GATE_MOVE_SECONDS
		GateState.CLOSING:
			remaining -= delta
			if blocked or locked_open:
				next = GateState.OPENING
				remaining = GATE_MOVE_SECONDS
			elif remaining <= 0.0:
				next = GateState.CLOSED
				remaining = 0.0
	return {"state": next, "left": remaining}


## 0 closed ... 1 fully lifted, for the gate's position.
static func gate_openness(state: GateState, left: float) -> float:
	match state:
		GateState.OPENING:
			return 1.0 - clampf(left / GATE_MOVE_SECONDS, 0.0, 1.0)
		GateState.OPEN:
			return 1.0
		GateState.CLOSING:
			return clampf(left / GATE_MOVE_SECONDS, 0.0, 1.0)
	return 0.0


## Health one ram takes: the car's full health divided by the rams that wreck it (25 of 100).
static func ram_damage(max_health: float, players: int) -> float:
	return max_health / float(rams_to_crash(players))


## Health left after a ram; the car is wrecked at 0.
static func health_after(health: float, damage: float) -> float:
	return maxf(health - damage, 0.0)


## Chase start: the car is south of the line with the driver aboard and every living player in it.
static func chase_may_start(car_z: float, driver_aboard: bool, living: int, aboard: int) -> bool:
	return car_z >= float(CHASE["start_line_z"]) and driver_aboard and living > 0 and aboard >= living
