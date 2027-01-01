class_name TrafficSound
extends Node
## The cars of `CityTraffic` are heard: tyres and an old engine under the nearest of them, and a horn when somebody is in
## the way of one, or just so, somewhere in the town. A few voices go from car to car; every peer for itself, as its cars.

const VOICES: int = 3
const LOOP: String = "car_road_loop"
const HORN: String = "car_horn"
## At full speed so loud, standing so loud (dB); heard from here and at its own level from there (metres).
const FAST_DB: float = -3.0
const SLOW_DB: float = -20.0
const SILENT_DB: float = -60.0
const REACH: float = 75.0
const NEAR: float = 9.0
const PITCH: Vector2 = Vector2(0.72, 1.12)
const HEAVY_PITCH: float = 0.78
const FULL_SPEED: float = 13.0
const FADES: float = 70.0
const LOOK_EVERY: float = 0.3
## A car hoots no oftener than this; and the town by itself, from no further than this (seconds, metres).
const HORN_EVERY: float = 5.0
const HORN_DB: float = 1.0
const HORN_REACH: float = 130.0
const BY_ITSELF: Vector2 = Vector2(16.0, 34.0)
const BY_ITSELF_DB: float = -7.0
const BY_ITSELF_FROM: float = 45.0

## Horns heard so far (tests).
var hooted: int = 0

var _traffic: CityTraffic
var _voices: Array[AudioStreamPlayer3D] = []
var _at: Array[CityTraffic.Car] = []
var _look_in: float = 0.0
var _hoot_in: float = 9.0
var _rests: Dictionary[CityTraffic.Car, float] = {}
var _clock: float = 0.0


static func add_to(traffic: CityTraffic) -> TrafficSound:
	var made: TrafficSound = TrafficSound.new()
	made.name = "TrafficSound"
	made._traffic = traffic
	traffic.add_child(made)
	return made


func _ready() -> void:
	for index: int in VOICES:
		var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		voice.stream = AiSfx.loop(LOOP)
		# With the lamps and the fridges: a hush (ScareKit) takes it along.
		voice.bus = AudioMix.HUM
		voice.unit_size = NEAR
		voice.max_distance = REACH
		voice.volume_db = SILENT_DB
		voice.area_mask = 1
		add_child(voice)
		_voices.append(voice)
		_at.append(null)


func _process(delta: float) -> void:
	_clock += delta
	if not _traffic.visible:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera != null:
			_follow(_nearest(camera.global_position))
	for index: int in VOICES:
		_play(index, delta)
	_hoot_in -= delta
	if _hoot_in <= 0.0 and not _traffic.is_night():
		_hoot_in = randf_range(BY_ITSELF.x, BY_ITSELF.y)
		_hoot_somewhere()


func _play(index: int, delta: float) -> void:
	var car: CityTraffic.Car = _at[index]
	var voice: AudioStreamPlayer3D = _voices[index]
	var is_there: bool = car != null and is_instance_valid(car.body)
	var share: float = clampf(car.speed / FULL_SPEED, 0.0, 1.0) if is_there else 0.0
	voice.volume_db = move_toward(voice.volume_db, lerpf(SLOW_DB, FAST_DB, sqrt(share)) if is_there else SILENT_DB, FADES * delta)
	if is_there:
		voice.global_position = car.body.global_position + Vector3.UP * 0.5
		voice.pitch_scale = lerpf(PITCH.x, PITCH.y, share) * (HEAVY_PITCH if car.half_length > 3.2 else 1.0) * (0.95 + 0.05 * index)
		if not voice.playing:
			voice.play(randf() * 3.0)
	elif voice.playing and voice.volume_db <= SILENT_DB:
		voice.stop()


func _nearest(eye: Vector3) -> Array[CityTraffic.Car]:
	var found: Array[CityTraffic.Car] = []
	var far: Dictionary[CityTraffic.Car, float] = {}
	for lane: CityTraffic.Lane in _traffic.lanes.values():
		for car: CityTraffic.Car in lane.cars:
			var away: float = car.body.global_position.distance_to(eye)
			if away < REACH:
				far[car] = away
				found.append(car)
	found.sort_custom(func(one: CityTraffic.Car, other: CityTraffic.Car) -> bool: return far[one] < far[other])
	return found.slice(0, VOICES)


## A voice that is at one of them stays there.
func _follow(cars: Array[CityTraffic.Car]) -> void:
	for index: int in VOICES:
		if not cars.has(_at[index]):
			_at[index] = null
	for car: CityTraffic.Car in cars:
		var free: int = _at.find(null)
		if _at.has(car) or free < 0:
			continue
		_at[free] = car
		_voices[free].volume_db = SILENT_DB


## Somebody is in this one's way.
func hoot(car: CityTraffic.Car, volume_db: float = HORN_DB) -> void:
	if _clock < _rests.get(car, 0.0) or not is_inside_tree():
		return
	_rests[car] = _clock + HORN_EVERY
	hooted += 1
	var horn: AudioStreamPlayer3D = AiSfx.play_at(self, HORN, car.body.global_position + Vector3.UP, volume_db, HORN_REACH)
	if horn != null:
		horn.unit_size = 12.0
		horn.pitch_scale = 0.82 if car.half_length > 3.2 else randf_range(0.94, 1.08)


func _hoot_somewhere() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _traffic.lanes.is_empty():
		return
	var lane: CityTraffic.Lane = _traffic.lanes.values().pick_random()
	for car: CityTraffic.Car in lane.cars:
		var away: float = car.body.global_position.distance_to(camera.global_position)
		if away > BY_ITSELF_FROM and away < HORN_REACH:
			hoot(car, BY_ITSELF_DB)
			return
