class_name SynthSounds
extends RefCounted
## Small sounds made from numbers: static, chewing, a ring, a dial tone. There are no recordings for
## these yet; they are the placeholders that make the radio, the phone and the tape audible.

const RATE: int = 22050

static var _cache: Dictionary[String, AudioStreamWAV] = {}


static func get_sound(sound: String) -> AudioStreamWAV:
	if not _cache.has(sound):
		_cache[sound] = _make(sound)
	return _cache[sound]


static func _make(sound: String) -> AudioStreamWAV:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = sound.hash()
	var seconds: float = 2.0
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(RATE * seconds))
	for index: int in samples.size():
		var t: float = float(index) / RATE
		var value: float = 0.0
		match sound:
			"static":
				value = random.randf_range(-1.0, 1.0) * 0.35
			"chew":
				# Wet noise in bursts: 4 chews per second.
				var gate: float = maxf(sin(t * TAU * 4.0), 0.0)
				value = random.randf_range(-1.0, 1.0) * gate * gate * 0.7
			"ring":
				# A phone bell: 2 s period, rings for the first 0.9 s.
				var on: float = 1.0 if fmod(t, 2.0) < 0.9 else 0.0
				value = (sin(t * TAU * 1400.0) + sin(t * TAU * 1700.0)) * 0.25 * on * (0.6 + 0.4 * sin(t * TAU * 20.0))
			"dial":
				value = (sin(t * TAU * 425.0)) * 0.3
			_:
				value = 0.0
		samples[index] = value
	return _to_wav(samples)


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index: int in samples.size():
		bytes.encode_s16(index * 2, int(clampf(samples[index], -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples.size()
	return wav
