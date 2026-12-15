class_name RadioVoiceFx
extends RefCounted
## Voice that came over a walkie-talkie, made to sound like it (docs/AUDIO_PASS.md section 4), before it reaches the
## Radio bus (which band-limits, overdrives and compresses it). The packets arrive with WalkieNet's static already
## mixed in (more with distance), so this does not add a hiss of its own:
## - an automatic gain, so a quiet talker and a shouter come out at about the same level (fast down, slow up). It
##   measures the voice above the static floor it tracks, and holds in pauses, so it never pumps the static up;
## - the gain glides across each packet (no step at packet edges);
## - a soft saturation instead of hard clipping, so a shout crunches like a small speaker instead of crackling digitally;
## - a short crackle now and then, like a real channel.
## One per handset (it keeps its gain and noise floor between packets).

## The level the voice is brought to (RMS of one packet, 0..1).
const TARGET_RMS: float = 0.16
const MIN_GAIN: float = 0.25
const MAX_GAIN: float = 5.0
## A packet is voice when its RMS is this many times the static floor (and above ABSOLUTE_GATE_RMS); else a pause,
## and the gain is held.
const VOICE_OVER_FLOOR: float = 2.0
const ABSOLUTE_GATE_RMS: float = 0.01
## The floor starts at the static of a handset next to you (WalkieNet.with_static at distance 0 is about 0.017 RMS),
## follows a quieter packet at once and creeps up by this factor per packet (static grows with distance; about
## x1.3 a second at 50 packets a second, slow enough that a long sentence is still voice).
const INITIAL_FLOOR: float = 0.02
const FLOOR_RISE: float = 1.005
## How far the gain moves toward its goal per packet: quickly down (no clipping), slowly up.
const GAIN_DOWN: float = 0.5
const GAIN_UP: float = 0.08
## How often a crackle starts (per second), how long it lasts and how loud its specks are.
const CRACKLE_PER_SECOND: float = 0.5
const CRACKLE_SECONDS: float = 0.035
const CRACKLE_LEVEL: float = 0.12

var gain: float = 1.0
## The RMS of the static between words, as far as this handset has heard.
var noise_floor: float = INITIAL_FLOOR
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _crackle_left: int = 0


func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## A smooth limit to -1..1 that is almost linear for quiet sound (a rational tanh).
static func soft_clip(value: float) -> float:
	var v: float = clampf(value, -3.0, 3.0)
	return v * (27.0 + v * v) / (27.0 + 9.0 * v * v)


## The gain that brings a voice of this RMS to TARGET_RMS, within limits.
static func goal_gain(rms: float) -> float:
	return clampf(TARGET_RMS / maxf(rms, 0.0001), MIN_GAIN, MAX_GAIN)


## The voice's own RMS in a packet of `rms` over static of `floor_rms` (powers add), or 0 for a pause.
static func voice_rms(rms: float, floor_rms: float) -> float:
	if rms < ABSOLUTE_GATE_RMS or rms < floor_rms * VOICE_OVER_FLOOR:
		return 0.0
	return sqrt(maxf(rms * rms - floor_rms * floor_rms, 0.0))


## Root mean square of the left channel.
static func rms_of(frames: PackedVector2Array) -> float:
	if frames.is_empty():
		return 0.0
	var sum: float = 0.0
	for frame: Vector2 in frames:
		sum += frame.x * frame.x
	return sqrt(sum / frames.size())


## The processed copy of one packet (mono in both channels). `rate` is the packet's sample rate.
func process(frames: PackedVector2Array, rate: float = 24000.0) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(frames.size())
	var rms: float = rms_of(frames)
	noise_floor = minf(maxf(rms, 0.0001), noise_floor * FLOOR_RISE)
	var start_gain: float = gain
	var voice: float = voice_rms(rms, noise_floor)
	if voice > 0.0:
		var goal: float = goal_gain(voice)
		gain = lerpf(gain, goal, GAIN_DOWN if goal < gain else GAIN_UP)
	var crackle_chance: float = CRACKLE_PER_SECOND / maxf(rate, 1.0)
	var crackle_frames: int = int(CRACKLE_SECONDS * rate)
	var steps: float = maxf(float(frames.size()), 1.0)
	for index: int in frames.size():
		var value: float = soft_clip(frames[index].x * lerpf(start_gain, gain, (index + 1) / steps))
		if _crackle_left <= 0 and _rng.randf() < crackle_chance:
			_crackle_left = crackle_frames
		if _crackle_left > 0:
			_crackle_left -= 1
			if _rng.randf() < 0.3:
				value += _rng.randf_range(-CRACKLE_LEVEL, CRACKLE_LEVEL)
		value = clampf(value, -1.0, 1.0)
		out[index] = Vector2(value, value)
	return out
