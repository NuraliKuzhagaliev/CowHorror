class_name FootstepBank
extends RefCounted
## Footstep sounds and how loud they play (docs/AUDIO_PASS.md section 2). Six recorded variants per surface in
## assets/audio/sfx/steps (CC0 recordings layered by tools/make_audio_pass.py, levelled to about -24 LUFS), picked
## without playing the same one twice in a row, with a little pitch and level jitter so steps never sound machine-made.
## Loudness depends on the gait; your own steps are quieter than other people's.

const FOLDER: String = "res://assets/audio/sfx/steps/step_%s_%d.wav"
const VARIANTS: int = 6
const SURFACES: Array[StringName] = [&"concrete", &"wood", &"metal", &"gravel", &"grass", &"hay", &"water"]

## Level offset per gait, dB, on top of the file's level.
const GAIT_DB: Dictionary[FootstepEmitter.Gait, float] = {
	FootstepEmitter.Gait.CROUCH: -9.0, FootstepEmitter.Gait.WALK: -2.0, FootstepEmitter.Gait.SPRINT: 2.0,
}
## Your own feet are close to your ears and always there: keep them in the background.
const OWN_DB: float = -7.0
## A landing (a drop of LANDING_HEIGHT or more) and a fall (more than FALL_HEIGHT) hit harder.
const LANDING_DB: float = 2.0
const FALL_DB: float = 5.0
## A foot set round or closed up while standing.
const SCUFF_DB: float = -14.0
const LANDING_PITCH: float = 0.9
## Random spread of every step: +-5 % pitch, +-1.5 dB level.
const PITCH_JITTER: float = 0.05
const VOLUME_JITTER_DB: float = 1.5
## 3D: full level within UNIT_SIZE metres, then inverse distance, silent at the gait's reach.
const UNIT_SIZE: float = 2.0
const REACH: Dictionary[FootstepEmitter.Gait, float] = {
	FootstepEmitter.Gait.CROUCH: 8.0, FootstepEmitter.Gait.WALK: 12.0, FootstepEmitter.Gait.SPRINT: 15.0,
}
const LANDING_REACH: float = 15.0

static var _cache: Dictionary[String, AudioStream] = {}


## Every file the bank promises, for the test that keeps it honest.
static func all_paths() -> Array[String]:
	var paths: Array[String] = []
	for surface: StringName in SURFACES:
		for index: int in range(1, VARIANTS + 1):
			paths.append(FOLDER % [surface, index])
	return paths


## A variant from 1 to `count`, never `last` again (unless there is only one). `roll` is a number in [0, 1).
static func pick(count: int, last: int, roll: float) -> int:
	if count <= 1:
		return 1
	var choices: int = count - 1 if last >= 1 and last <= count else count
	var index: int = clampi(int(roll * choices), 0, choices - 1) + 1
	if last >= 1 and last <= count and index >= last:
		index += 1
	return index


## The level of one step in dB. `jitter` in [-1, 1] spreads it by VOLUME_JITTER_DB.
static func volume_db(gait: FootstepEmitter.Gait, is_own: bool, jitter: float) -> float:
	return GAIT_DB[gait] + (OWN_DB if is_own else 0.0) + clampf(jitter, -1.0, 1.0) * VOLUME_JITTER_DB


## The level of a landing in dB: a fall is louder than a hop down.
static func landing_db(is_fall: bool, is_own: bool, jitter: float) -> float:
	return (FALL_DB if is_fall else LANDING_DB) + (OWN_DB if is_own else 0.0) + clampf(jitter, -1.0, 1.0) * VOLUME_JITTER_DB


## The pitch of one step. `jitter` in [-1, 1] spreads it by PITCH_JITTER.
static func pitch(jitter: float) -> float:
	return 1.0 + clampf(jitter, -1.0, 1.0) * PITCH_JITTER


## The stream of a surface's variant; an unknown surface plays concrete.
static func stream(surface: StringName, index: int) -> AudioStream:
	var known: StringName = surface if SURFACES.has(surface) else &"concrete"
	var path: String = FOLDER % [known, clampi(index, 1, VARIANTS)]
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream
	return _cache[path]
