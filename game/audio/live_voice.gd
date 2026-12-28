class_name LiveVoice
extends RefCounted
## The sound sources that voices are poured into (a friend, a walkie, a phone, a voice heard in a dream): one for each kind,
## shared by every speaker of that kind and never let go.
##
## Never `AudioStreamGenerator.new()` for a speaker of its own. When such a speaker is freed (a friend leaves, the level
## changes, a dream ends), Godot 4.7 plays it a moment longer on the sound thread and asks the generator for its rate; that
## generator is freed already, whatever lies there now is taken for the rate, and the sound thread counts for ever with the
## lock of the whole sound in its hand: the game stands still. (Found on 2026-12-28 in a frozen copy: `generator` in
## AudioStreamGeneratorPlayback is a bare pointer.)

const USUAL_RATE: float = 24000.0

static var _streams: Dictionary[String, AudioStreamGenerator] = {}


## The source with a buffer of `seconds`, at the rate voices come in from Steam.
static func stream(seconds: float) -> AudioStreamGenerator:
	var rate: float = float(Net.steam.voice_rate) if Net != null and Net.steam != null else USUAL_RATE
	if rate <= 0.0:
		rate = USUAL_RATE
	var key: String = "%d %.3f" % [int(rate), seconds]
	if not _streams.has(key):
		var made: AudioStreamGenerator = AudioStreamGenerator.new()
		made.mix_rate = rate
		made.buffer_length = seconds
		_streams[key] = made
	return _streams[key]
