class_name VehicleRideSound
extends AudioStreamPlayer3D
## What a bicycle or a car sounds like on the move, from layers that follow the speed (docs/AUDIO_PASS.md section 3).
## Sfx.make_loop() hands one out for "engine_bike" and "engine_car", so Vehicle needs no change: it still calls
## play() and stop() and writes pitch_scale every tick; this node runs after it (higher physics priority) and sets
## the pitch and every layer itself, from the parent's `speed` (or from how fast it moved, if it has none).
##
## Bicycle (no motor at all): the tyres rolling (this player; louder and a little higher with speed), the freewheel
## ticking while coasting, the chain and pedal knock while pedalling, a rattle
## on a bump. Car: the engine loop with a narrow pitch range (it never screams), plus the tyres.

enum Kind { BIKE, CAR }

const TYRES_PATH: String = "res://assets/audio/sfx/vehicles/bike_tyres_loop.wav"
const FREEWHEEL_PATH: String = "res://assets/audio/sfx/vehicles/bike_freewheel_loop.wav"
const CHAIN_PATH: String = "res://assets/audio/sfx/vehicles/bike_chain_loop.wav"
const RATTLE_PATH: String = "res://assets/audio/sfx/vehicles/bike_rattle_%d.wav"
const RATTLES: int = 3

## Below this a layer is off (dB); levels move toward their target at FADE_DB_PER_SECOND, so nothing clicks.
const SILENT_DB: float = -60.0
const FADE_DB_PER_SECOND: float = 90.0
## Under this speed (m/s) the wheels are still.
const ROLL_MIN_SPEED: float = 0.3
## Bicycle levels in dB at rest-to-top speed, and the tyre pitch range.
const BIKE_TYRES_DB: Vector2 = Vector2(-26.0, -6.0)
const BIKE_TYRES_PITCH: Vector2 = Vector2(0.85, 1.2)
const FREEWHEEL_DB: Vector2 = Vector2(-20.0, -9.0)
const CHAIN_DB: Vector2 = Vector2(-22.0, -12.0)
## Faster than one can pedal on level ground the wind comes up in the ears (m/s, dB): down a hill.
const WIND_SPEED: Vector2 = Vector2(6.3, 8.6)
const WIND_DB: Vector2 = Vector2(-34.0, -12.0)
## Freewheel: the generated loop ticks 21.3 times a second at pitch 1 (measured); 20 ticks a second are right at
## 5 m/s, so it plays at pitch 1 at this many m/s.
const FREEWHEEL_SPEED_AT_PITCH_1: float = 4.7
const FREEWHEEL_PITCH: Vector2 = Vector2(0.45, 1.6)
## Crank turns per metre: a 2.1 m wheel and a 2.6 gear, so one turn every 5.5 m.
const CRANK_TURNS_PER_METRE: float = 1.0 / 5.5
## The generated chain loop has 2.3 pedal strokes a second (measured), two strokes a crank turn.
const CHAIN_TURNS_AT_PITCH_1: float = 1.15
## The rider pedals while the speed is not falling (smoothed, m/s per second): holding forward keeps it rising or at
## the top; letting go, drag and brakes make it fall, which is coasting and the freewheel ticks.
const PEDAL_ACCEL: float = -0.15
const PEDAL_SMOOTHING: float = 6.0
## Moving further than this in one tick is a respawn or reset, not riding: no speed, no bump.
const TELEPORT_METRES: float = 5.0
## A vertical jolt above this (m/s change in one tick, scaled to 60 Hz) rattles the bike, at most every RATTLE_COOLDOWN s.
const BUMP_JOLT: float = 0.9
const RATTLE_COOLDOWN: float = 0.35
## Braking hard (the smoothed speed falls faster than this, m/s per second) above BRAKE_MIN_SPEED squeals the rim brakes,
## at most every BRAKE_COOLDOWN s. Coasting and drag lose about 3 m/s a second, the brakes 16.
const BRAKE_DECEL: float = 8.0
const BRAKE_MIN_SPEED: float = 2.5
const BRAKE_COOLDOWN: float = 1.5
## Car: engine pitch from idle to top speed, its level, and the tyres under it.
const CAR_ENGINE_PITCH: Vector2 = Vector2(0.8, 1.35)
const CAR_ENGINE_DB: Vector2 = Vector2(-8.0, -2.0)
const CAR_TYRES_DB: Vector2 = Vector2(-30.0, -10.0)
const CAR_TYRES_PITCH: Vector2 = Vector2(0.6, 0.85)

@export var kind: Kind = Kind.BIKE
## Top speed (m/s) for scaling; the parent's `max_speed` wins when it has one.
@export var top_speed: float = 8.0

var _layers: Dictionary[StringName, AudioStreamPlayer3D] = {}
var _levels: Dictionary[StringName, float] = {}
var _one_shot: AudioStreamPlayer3D
var _rattles: Array[AudioStream] = []
var _speed: float = 0.0
var _accel: float = 0.0
var _last_position: Vector3 = Vector3.INF
var _last_vertical: float = 0.0
var _rattle_clock: float = 0.0
var _brake_clock: float = 0.0
var _last_rattle: int = 0


## A ride sound for a vehicle kind: the main stream is the tyres (bike) or `engine` (car).
static func create(vehicle_kind: Kind, engine: AudioStream = null) -> VehicleRideSound:
	var sound: VehicleRideSound = VehicleRideSound.new()
	sound.kind = vehicle_kind
	sound.stream = load(TYRES_PATH) as AudioStream if vehicle_kind == Kind.BIKE else engine
	return sound


## Bicycle tyre level (dB) and pitch at a speed.
static func bike_tyres(speed: float, top: float) -> Vector2:
	if speed < ROLL_MIN_SPEED:
		return Vector2(SILENT_DB, BIKE_TYRES_PITCH.x)
	var t: float = clampf(speed / maxf(top, 0.1), 0.0, 1.0)
	return Vector2(lerpf(BIKE_TYRES_DB.x, BIKE_TYRES_DB.y, pow(t, 0.6)), lerpf(BIKE_TYRES_PITCH.x, BIKE_TYRES_PITCH.y, t))


## Freewheel level (dB) and pitch: it ticks only while rolling without pedalling, faster with speed.
static func freewheel(speed: float, top: float, pedalling: bool) -> Vector2:
	var pitch: float = clampf(speed / FREEWHEEL_SPEED_AT_PITCH_1, FREEWHEEL_PITCH.x, FREEWHEEL_PITCH.y)
	if pedalling or speed < ROLL_MIN_SPEED * 2.0:
		return Vector2(SILENT_DB, pitch)
	var t: float = clampf(speed / maxf(top, 0.1), 0.0, 1.0)
	return Vector2(lerpf(FREEWHEEL_DB.x, FREEWHEEL_DB.y, t), pitch)


## Chain level (dB) and pitch: only while pedalling; the pitch follows the crank speed (the loop's own pedalling rate
## at pitch 1).
static func chain(speed: float, top: float, pedalling: bool) -> Vector2:
	var pitch: float = clampf(speed * CRANK_TURNS_PER_METRE / CHAIN_TURNS_AT_PITCH_1, 0.5, 1.6)
	if not pedalling or speed < ROLL_MIN_SPEED:
		return Vector2(SILENT_DB, pitch)
	var t: float = clampf(speed / maxf(top, 0.1), 0.0, 1.0)
	return Vector2(lerpf(CHAIN_DB.x, CHAIN_DB.y, t), pitch)


## The wind past the rider (dB): none below WIND_SPEED.x.
static func wind(speed: float) -> float:
	if speed <= WIND_SPEED.x:
		return SILENT_DB
	return lerpf(WIND_DB.x, WIND_DB.y, clampf(inverse_lerp(WIND_SPEED.x, WIND_SPEED.y, speed), 0.0, 1.0))


## Car engine pitch and level from idle to top speed (the old range 0.75-1.9 made it whine).
static func car_engine(speed: float, top: float) -> Vector2:
	var t: float = clampf(absf(speed) / maxf(top, 0.1), 0.0, 1.0)
	return Vector2(lerpf(CAR_ENGINE_DB.x, CAR_ENGINE_DB.y, t), lerpf(CAR_ENGINE_PITCH.x, CAR_ENGINE_PITCH.y, sqrt(t)))


## Car tyre level (dB) and pitch.
static func car_tyres(speed: float, top: float) -> Vector2:
	if absf(speed) < ROLL_MIN_SPEED:
		return Vector2(SILENT_DB, CAR_TYRES_PITCH.x)
	var t: float = clampf(absf(speed) / maxf(top, 0.1), 0.0, 1.0)
	return Vector2(lerpf(CAR_TYRES_DB.x, CAR_TYRES_DB.y, t), lerpf(CAR_TYRES_PITCH.x, CAR_TYRES_PITCH.y, t))


## Moves a level toward its target by at most FADE_DB_PER_SECOND * delta.
static func approach_db(current: float, target: float, delta: float) -> float:
	return move_toward(current, target, FADE_DB_PER_SECOND * delta)


func _ready() -> void:
	# Run after the vehicle (priority 0), which writes pitch_scale every tick.
	process_physics_priority = 10
	max_db = 0.0
	if kind == Kind.BIKE:
		unit_size = 3.0
		_add_layer(&"freewheel", load(FREEWHEEL_PATH) as AudioStream)
		_add_layer(&"chain", load(CHAIN_PATH) as AudioStream)
		_add_layer(&"wind", AiSfx.loop("amb_wind_gusts"))
		_one_shot = AudioStreamPlayer3D.new()
		_one_shot.name = "OneShot"
		_one_shot.bus = bus
		_one_shot.unit_size = 3.0
		_one_shot.max_distance = max_distance
		_one_shot.max_polyphony = 2
		add_child(_one_shot)
		for index: int in range(1, RATTLES + 1):
			_rattles.append(load(RATTLE_PATH % index) as AudioStream)
	else:
		_add_layer(&"tyres", load(TYRES_PATH) as AudioStream)
	_levels[&"main"] = SILENT_DB
	volume_db = SILENT_DB


func _add_layer(id: StringName, heard: AudioStream) -> void:
	var layer: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	layer.name = String(id).capitalize()
	layer.stream = heard
	layer.bus = bus
	layer.unit_size = unit_size
	layer.max_db = 0.0
	layer.max_distance = max_distance
	layer.volume_db = SILENT_DB
	add_child(layer)
	_layers[id] = layer
	_levels[id] = SILENT_DB


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_sample_motion(delta)
	if not playing:
		for layer: AudioStreamPlayer3D in _layers.values():
			if layer.playing:
				layer.stop()
		_levels[&"main"] = SILENT_DB
		volume_db = SILENT_DB
		return
	if kind == Kind.BIKE:
		_mix_bike(delta)
	else:
		_mix_car(delta)


## Speed from the parent vehicle when it says, else from how far this node moved; the vertical jolt for bumps.
func _sample_motion(delta: float) -> void:
	var here: Vector3 = global_position
	var moved: Vector3 = Vector3.ZERO if not _last_position.is_finite() else here - _last_position
	_last_position = here
	var parent: Node = get_parent()
	var reported: Variant = parent.get(&"speed") if parent != null else null
	var speed_now: float = Vector2(moved.x, moved.z).length() / delta
	if reported is float:
		var said: float = reported
		speed_now = absf(said)
	var teleported: bool = moved.length() > TELEPORT_METRES
	if teleported:
		speed_now = _speed
	var top: Variant = parent.get(&"max_speed") if parent != null else null
	if top is float:
		var said_top: float = top
		if said_top > 0.0:
			top_speed = said_top
	var gain: float = (speed_now - _speed) / delta
	_accel = lerpf(_accel, gain, clampf(PEDAL_SMOOTHING * delta, 0.0, 1.0))
	_speed = speed_now
	var vertical: float = 0.0 if teleported else moved.y / delta
	var jolt: float = 0.0 if teleported else absf(vertical - _last_vertical) * delta * 60.0
	_last_vertical = vertical
	_rattle_clock = maxf(_rattle_clock - delta, 0.0)
	if kind == Kind.BIKE and playing and jolt > BUMP_JOLT and _speed > 1.5 and _rattle_clock <= 0.0:
		_rattle_clock = RATTLE_COOLDOWN
		_last_rattle = FootstepBank.pick(RATTLES, _last_rattle, randf())
		_play_one_shot(_rattles[_last_rattle - 1], randf_range(-4.0, 0.0))
	_brake_clock = maxf(_brake_clock - delta, 0.0)
	if kind == Kind.BIKE and playing and is_braking_hard(_accel, _speed) and _brake_clock <= 0.0:
		_brake_clock = BRAKE_COOLDOWN
		_play_one_shot(AiSfx.stream("bike_brake"), randf_range(-6.0, -3.0))


## True when the smoothed speed change (m/s per second) at this speed is a hard stop on the brakes, not coasting.
static func is_braking_hard(accel: float, speed: float) -> bool:
	return accel < -BRAKE_DECEL and speed > BRAKE_MIN_SPEED


func _mix_bike(delta: float) -> void:
	var pedalling: bool = _is_pedalling()
	var tyres: Vector2 = bike_tyres(_speed, top_speed)
	_set_main(tyres.x, tyres.y, delta)
	var wheel: Vector2 = freewheel(_speed, top_speed, pedalling)
	_set_layer(&"freewheel", wheel.x, wheel.y, delta)
	var drive: Vector2 = chain(_speed, top_speed, pedalling)
	_set_layer(&"chain", drive.x, drive.y, delta)
	# The wind is in one's own ears only.
	_set_layer(&"wind", wind(_speed) if get_parent().is_multiplayer_authority() else SILENT_DB, 1.0, delta)


## A bike that somebody rides says so itself: down a hill it gets faster with the feet still. Any other is judged by its pace.
func _is_pedalling() -> bool:
	var controls: Variant = get_parent().get(&"controls")
	return (controls as Vector3).y > 0.05 if controls is Vector3 else _accel > PEDAL_ACCEL


func _mix_car(delta: float) -> void:
	var engine: Vector2 = car_engine(_speed, top_speed)
	_set_main(engine.x, engine.y, delta)
	var tyres: Vector2 = car_tyres(_speed, top_speed)
	_set_layer(&"tyres", tyres.x, tyres.y, delta)


func _set_main(target_db: float, pitch: float, delta: float) -> void:
	_levels[&"main"] = approach_db(_levels[&"main"], target_db, delta)
	volume_db = _levels[&"main"]
	pitch_scale = pitch


func _set_layer(id: StringName, target_db: float, pitch: float, delta: float) -> void:
	var layer: AudioStreamPlayer3D = _layers[id]
	_levels[id] = approach_db(_levels[id], target_db, delta)
	layer.volume_db = _levels[id]
	layer.pitch_scale = pitch
	var audible: bool = _levels[id] > SILENT_DB + 0.5
	if audible and not layer.playing:
		layer.play()
	elif not audible and layer.playing:
		layer.stop()


func _play_one_shot(heard: AudioStream, level_db: float) -> void:
	if _one_shot == null:
		return
	_one_shot.stream = heard
	_one_shot.volume_db = level_db
	_one_shot.pitch_scale = randf_range(0.95, 1.05)
	_one_shot.play()
