class_name AudioMix
extends RefCounted
## The bus layout and the mix (docs/AUDIO_PASS.md section 6). Settings.apply() calls ensure_buses() and set_volume().
##
##   Master  <- hard limiter (nothing clips, whatever piles up)
##     SFX       world and object sounds (RoomReverb adds a reverb here inside the barn)
##       Hum     what never stops by itself: lamps, fridges
##     Scare     the hits of the scares (ScareKit), past everything that is hushed for them
##     Ambience  beds and room tone (MusicDirector's ambience loop)
##     Music     the score: pieces for moments, and the hunt
##     Voice     voice chat and dialogue: rumble cut, gentle compressor, limiter (an even, unclipped level)
##       Radio   walkie-talkie speakers: band-limited 300-3200 Hz, a little overdrive, hard radio compression
##
## A slider sets bus level = the bus's base level + the slider (linear 0..1, 0 = muted). The base levels are the mix:
## music and ambience sit under the world sounds so they never cover steps, monsters or voices.

const MASTER: StringName = &"Master"
const SFX: StringName = &"SFX"
const AMBIENCE: StringName = &"Ambience"
const MUSIC: StringName = &"Music"
const VOICE: StringName = &"Voice"
const RADIO: StringName = &"Radio"
const HUM: StringName = &"Hum"
const SCARE: StringName = &"Scare"

## Bus -> the bus it sends to, in creation order (a send target must exist first).
const LAYOUT: Dictionary[StringName, StringName] = {
	SFX: MASTER, AMBIENCE: MASTER, MUSIC: MASTER, VOICE: MASTER, RADIO: VOICE, HUM: SFX, SCARE: MASTER,
}
## Level of each bus at slider 1.0, dB.
const BASE_DB: Dictionary[StringName, float] = {
	MASTER: 0.0, SFX: 0.0, AMBIENCE: -3.0, MUSIC: -5.0, VOICE: 0.0, RADIO: 0.0, HUM: 0.0, SCARE: 0.0,
}
## The beds: a hush (ScareKit) takes these down and leaves the steps and the voices.
const HUSHED: Array[StringName] = [AMBIENCE, MUSIC, HUM]
const HUSH_DB: float = -60.0
## A lull (QuietDirector) takes what goes on by itself down by so much, and leaves the score alone: some air stays.
const LULLED: Array[StringName] = [AMBIENCE, HUM]
const LULL_DB: float = -30.0
## Master limiter: the mix never goes over this. It counts the samples: what the converter draws between them may be up to
## half a decibel more, and that has to stay under -1 dBTP.
const MASTER_CEILING_DB: float = -1.6
## Voice: low cut, compressor (2.5:1 above -18 dB, +3 dB make-up), limiter ceiling.
const VOICE_LOW_CUT_HZ: float = 90.0
const VOICE_THRESHOLD_DB: float = -18.0
const VOICE_RATIO: float = 2.5
const VOICE_MAKEUP_DB: float = 3.0
const VOICE_CEILING_DB: float = -2.0
## Radio: the band a small speaker and a narrow FM channel let through, a hint of overdrive, heavy compression.
const RADIO_LOW_CUT_HZ: float = 300.0
const RADIO_HIGH_CUT_HZ: float = 3200.0
const RADIO_DRIVE: float = 0.22
const RADIO_THRESHOLD_DB: float = -22.0
const RADIO_RATIO: float = 6.0
const RADIO_MAKEUP_DB: float = 4.0

## 0: the beds as the sliders have them; 1: gone.
static var _hush: float = 0.0
## The same for a lull; both may be at work at once.
static var _lull: float = 0.0
## What the sliders gave each bus (dB).
static var _levels: Dictionary[StringName, float] = {}


## Every bus of the layout exists, sends where it should and has its effects (safe to call again).
static func ensure_buses() -> void:
	for bus_name: StringName in LAYOUT:
		var index: int = AudioServer.get_bus_index(bus_name)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, LAYOUT[bus_name])
	_configure_master()
	_configure_voice()
	_configure_radio()


## The level a bus gets for a slider value (linear, 0..1).
static func volume_db_for(bus_name: StringName, linear: float) -> float:
	return BASE_DB.get(bus_name, 0.0) + linear_to_db(maxf(linear, 0.0001))


## Sets a bus from its slider; 0 mutes it.
static func set_volume(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	_levels[bus_name] = volume_db_for(bus_name, linear)
	AudioServer.set_bus_volume_db(index, _levels[bus_name] + lowered_db(bus_name))
	AudioServer.set_bus_mute(index, linear <= 0.0)


## How far the beds are down (0 to 1), on top of the sliders.
static func set_hush(share: float) -> void:
	# Exactly: "about the same" would leave a crumb of a hush that is over, for the rest of the evening.
	if share == _hush:
		return
	_hush = clampf(share, 0.0, 1.0)
	_lower(HUSHED)


static func hush() -> float:
	return _hush


## How far a lull has taken the beds down (0 to 1).
static func set_lull(share: float) -> void:
	if share == _lull:
		return
	_lull = clampf(share, 0.0, 1.0)
	_lower(LULLED)


static func lull() -> float:
	return _lull


## What the hush and the lull take off a bus now (dB).
static func lowered_db(bus_name: StringName) -> float:
	var down: float = hush_db(_hush) if HUSHED.has(bus_name) else 0.0
	return maxf(down + (LULL_DB * _lull if LULLED.has(bus_name) else 0.0), HUSH_DB)


static func _lower(buses: Array[StringName]) -> void:
	for bus_name: StringName in buses:
		var index: int = AudioServer.get_bus_index(bus_name)
		if index >= 0:
			AudioServer.set_bus_volume_db(index, _levels.get(bus_name, BASE_DB[bus_name]) + lowered_db(bus_name))


## Even to the ear on the way down and up.
static func hush_db(share: float) -> float:
	return HUSH_DB if share >= 1.0 else maxf(linear_to_db(pow(1.0 - share, 2.0)), HUSH_DB)


static func _configure_master() -> void:
	var index: int = AudioServer.get_bus_index(MASTER)
	var limiter: AudioEffectHardLimiter = _effect(index, AudioEffectHardLimiter.new()) as AudioEffectHardLimiter
	limiter.ceiling_db = MASTER_CEILING_DB


static func _configure_voice() -> void:
	var index: int = AudioServer.get_bus_index(VOICE)
	var low_cut: AudioEffectHighPassFilter = _effect(index, AudioEffectHighPassFilter.new()) as AudioEffectHighPassFilter
	low_cut.cutoff_hz = VOICE_LOW_CUT_HZ
	low_cut.db = AudioEffectFilter.FILTER_12DB
	var squeeze: AudioEffectCompressor = _effect(index, AudioEffectCompressor.new()) as AudioEffectCompressor
	squeeze.threshold = VOICE_THRESHOLD_DB
	squeeze.ratio = VOICE_RATIO
	squeeze.attack_us = 5000.0
	squeeze.release_ms = 150.0
	squeeze.gain = VOICE_MAKEUP_DB
	var limiter: AudioEffectHardLimiter = _effect(index, AudioEffectHardLimiter.new()) as AudioEffectHardLimiter
	limiter.ceiling_db = VOICE_CEILING_DB


static func _configure_radio() -> void:
	var index: int = AudioServer.get_bus_index(RADIO)
	var low_cut: AudioEffectHighPassFilter = _effect(index, AudioEffectHighPassFilter.new()) as AudioEffectHighPassFilter
	low_cut.cutoff_hz = RADIO_LOW_CUT_HZ
	low_cut.db = AudioEffectFilter.FILTER_12DB
	low_cut.resonance = 0.35
	var high_cut: AudioEffectLowPassFilter = _effect(index, AudioEffectLowPassFilter.new()) as AudioEffectLowPassFilter
	high_cut.cutoff_hz = RADIO_HIGH_CUT_HZ
	high_cut.db = AudioEffectFilter.FILTER_12DB
	high_cut.resonance = 0.35
	var grit: AudioEffectDistortion = _effect(index, AudioEffectDistortion.new()) as AudioEffectDistortion
	grit.mode = AudioEffectDistortion.MODE_OVERDRIVE
	grit.drive = RADIO_DRIVE
	grit.pre_gain = 0.0
	grit.post_gain = -3.0
	var squeeze: AudioEffectCompressor = _effect(index, AudioEffectCompressor.new()) as AudioEffectCompressor
	squeeze.threshold = RADIO_THRESHOLD_DB
	squeeze.ratio = RADIO_RATIO
	squeeze.attack_us = 1000.0
	squeeze.release_ms = 90.0
	squeeze.gain = RADIO_MAKEUP_DB


## The bus's effect of the same class as `fresh`; `fresh` is added at the end if the bus has none yet.
static func _effect(index: int, fresh: AudioEffect) -> AudioEffect:
	for slot: int in AudioServer.get_bus_effect_count(index):
		var existing: AudioEffect = AudioServer.get_bus_effect(index, slot)
		if existing.get_class() == fresh.get_class():
			return existing
	AudioServer.add_bus_effect(index, fresh)
	return fresh
