class_name TapeSounds
extends RefCounted
## The sounds of the camcorder, the VCR and the modem, synthesised in code (no files, no licences): beeps, a zoom
## whirr, a tape click, static and a modem screech. Nobody has heard them yet (docs/chapters/tape_mechanics.md).

const RATE: int = 22050
const NAMES: Array[String] = ["beep_start", "beep_stop", "whirr", "click", "static", "modem", "low_battery", "ding"]

static var _cache: Dictionary[String, AudioStreamWAV] = {}


static func get_sound(sound: String) -> AudioStreamWAV:
	if _cache.has(sound):
		return _cache[sound]
	var made: AudioStreamWAV = _make(sound)
	if made != null:
		_cache[sound] = made
	return made


## A flat (non-positional) one-shot on the SFX bus.
static func play_flat(anchor: Node, sound: String, volume_db: float = 0.0) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = get_sound(sound)
	if stream == null or anchor == null or not anchor.is_inside_tree():
		return null
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = stream
	speaker.volume_db = volume_db
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	anchor.add_child(speaker)
	speaker.play()
	return speaker


## A positional one-shot.
static func play_at(anchor: Node, sound: String, where: Vector3, volume_db: float = 0.0, reach: float = 25.0) -> AudioStreamPlayer3D:
	var stream: AudioStreamWAV = get_sound(sound)
	if stream == null or anchor == null or not anchor.is_inside_tree():
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.volume_db = volume_db
	speaker.max_distance = reach
	speaker.unit_size = 3.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	anchor.add_child(speaker)
	speaker.global_position = where
	speaker.play()
	return speaker


static func _make(sound: String) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(sound)
	match sound:
		"beep_start":
			samples = _tone(1760.0, 0.09, 0.5, 0.005) + _silence(0.04) + _tone(2093.0, 0.09, 0.5, 0.005)
		"beep_stop":
			samples = _tone(2093.0, 0.09, 0.5, 0.005) + _silence(0.04) + _tone(1397.0, 0.12, 0.5, 0.005)
		"low_battery":
			samples = _tone(1200.0, 0.07, 0.4, 0.004) + _silence(0.06) + _tone(1200.0, 0.07, 0.4, 0.004)
		"ding":
			samples = _tone(1568.0, 0.35, 0.5, 0.002, 6.0)
		"whirr":
			samples = _sweep(380.0, 520.0, 0.28, 0.25)
		"click":
			samples = _noise_burst(rng, 0.03, 0.7, 60.0) + _silence(0.04) + _noise_burst(rng, 0.02, 0.5, 80.0)
		"static":
			samples = _noise_burst(rng, 0.6, 0.35, 1.5)
		"modem":
			samples = _tone(1300.0, 0.18, 0.35, 0.01) + _tone(2100.0, 0.18, 0.35, 0.01) + _noise_burst(rng, 0.25, 0.3, 1.0) \
				+ _tone(980.0, 0.14, 0.35, 0.01) + _tone(1800.0, 0.14, 0.35, 0.01) + _noise_burst(rng, 0.2, 0.25, 1.0)
		_:
			return null
	return _to_wav(samples)


static func _tone(freq: float, seconds: float, volume: float, attack: float, decay: float = 0.0) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	for index: int in count:
		var t: float = float(index) / RATE
		var envelope: float = minf(t / maxf(attack, 0.0001), 1.0) * minf((seconds - t) / 0.01, 1.0)
		if decay > 0.0:
			envelope *= exp(-decay * t)
		out[index] = sin(TAU * freq * t) * volume * envelope
	return out


static func _sweep(from_hz: float, to_hz: float, seconds: float, volume: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for index: int in count:
		var t: float = float(index) / count
		phase += TAU * lerpf(from_hz, to_hz, t) / RATE
		out[index] = (sin(phase) + 0.4 * sin(phase * 2.0)) * volume * sin(PI * t)
	return out


static func _noise_burst(rng: RandomNumberGenerator, seconds: float, volume: float, decay: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var last: float = 0.0
	for index: int in count:
		var t: float = float(index) / RATE
		last = lerpf(last, rng.randf_range(-1.0, 1.0), 0.6)
		out[index] = last * volume * exp(-decay * t)
	return out


static func _silence(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index: int in samples.size():
		bytes.encode_s16(index * 2, clampi(int(samples[index] * 32767.0), -32768, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav
