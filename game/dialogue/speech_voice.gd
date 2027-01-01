class_name SpeechVoice
extends RefCounted
## Nobody is voiced (the owner's script of 2026-12-25): a line is typed letter by letter with short blips, and every speaker
## has their own pitch, colour of sound and pace. How a line is felt (`Mood`) changes the pace, the loudness and the
## letters. Pure data and one generated sound per speaker; the HUD types and plays (`SpeechTyper`).

## DROWNED: something else is louder than he is. The line can be read to its end, and he talks on: the letters are still typed, but
## what stands there cannot be read any more.
enum Mood { PLAIN, WHISPER, PANIC, FADE_OUT, DROWNED }

const RATE: int = 22050
const BLIP_SECONDS: float = 0.055

## Speaker key -> pitch of the blip (Hz), letters per second, roughness (0 pure, 1 noise), spread of the pitch, loudness (dB).
const PROFILES: Dictionary[String, Array] = {
	"N1_SPK_ARMAN": [165.0, 38.0, 0.05, 0.05, 0.0],
	"CHAR_TIMUR": [196.0, 32.0, 0.0, 0.02, 0.0],
	"CHAR_DANIL": [220.0, 37.0, 0.12, 0.12, 0.0],
	"CHAR_KIRA": [294.0, 35.0, 0.0, 0.03, 0.0],
	"CHAR_ALINA": [370.0, 29.0, 0.0, 0.05, -1.0],
	"SPK_CASHIER": [82.0, 22.0, 0.35, 0.04, 3.0],
	"SPK_BATARKHAN": [185.0, 30.0, 0.0, 0.04, -9.0],
	"SPK_KARINA": [330.0, 30.0, 0.0, 0.04, -9.0],
}
const OTHER: Array = [208.0, 32.0, 0.05, 0.04, 0.0]
const PACE: Dictionary[Mood, float] = {Mood.PLAIN: 1.0, Mood.WHISPER: 0.55, Mood.PANIC: 1.5, Mood.FADE_OUT: 0.8, Mood.DROWNED: 0.8}
const LOUDER: Dictionary[Mood, float] = {Mood.PLAIN: 0.0, Mood.WHISPER: -8.0, Mood.PANIC: 2.0, Mood.FADE_OUT: -4.0, Mood.DROWNED: -1.0}
## How long a finished line stays: at least, and more for each letter.
const HOLD_SECONDS: float = 0.9
const HOLD_PER_LETTER: float = 0.013
## What he still says when he is drowned, as letters nobody will read: words of these lengths.
const DROWNED_WORDS: Array[int] = [3, 5, 2, 7, 4, 1, 6, 3, 8, 2, 5]

## Text key -> how it is said, besides what ChapterOneTalks lists. Every other line is PLAIN.
static var moods: Dictionary[String, Mood] = {}

static var _blips: Dictionary[String, AudioStreamWAV] = {}


static func profile(speaker_key: String) -> Array:
	return PROFILES.get(speaker_key, OTHER)


static func mood_of(text_key: String) -> Mood:
	if moods.has(text_key):
		return moods[text_key]
	if ChapterOneTalks.is_one_of(text_key, ChapterOneTalks.PANIC):
		return Mood.PANIC
	if ChapterOneTalks.ON_TUESDAY.has(text_key):
		return Mood.DROWNED
	return Mood.WHISPER if ChapterOneTalks.is_one_of(text_key, ChapterOneTalks.WHISPER) else Mood.PLAIN


static func letters_per_second(speaker_key: String, mood: Mood) -> float:
	return float(profile(speaker_key)[1]) * PACE[mood]


static func hold_seconds(letters: int) -> float:
	return HOLD_SECONDS + letters * HOLD_PER_LETTER


## How long a line is on the screen, typing and all: the stories time the next one by it.
static func seconds(speaker_key: String, text: String, mood: Mood = Mood.PLAIN) -> float:
	var typed: int = whole(text, mood).length()
	return typed / letters_per_second(speaker_key, mood) + hold_seconds(typed)


## All that is typed of a line: a drowned one goes on after its last word.
static func whole(text: String, mood: Mood) -> String:
	return text + drowned() if mood == Mood.DROWNED else text


static func drowned() -> String:
	return " ".join(DROWNED_WORDS.map(func(letters: int) -> String: return "x".repeat(letters)))


static func volume_db(speaker_key: String, mood: Mood) -> float:
	return float(profile(speaker_key)[4]) + LOUDER[mood]


static func spread(speaker_key: String, mood: Mood) -> float:
	return float(profile(speaker_key)[3]) * (2.0 if mood == Mood.PANIC else 1.0)


## The one blip of a speaker, made once.
static func blip(speaker_key: String) -> AudioStreamWAV:
	if not _blips.has(speaker_key):
		_blips[speaker_key] = _make(float(profile(speaker_key)[0]), float(profile(speaker_key)[2]))
	return _blips[speaker_key]


static func _make(pitch: float, rough: float) -> AudioStreamWAV:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = roundi(pitch * 10.0)
	var count: int = int(RATE * BLIP_SECONDS)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for index: int in count:
		var t: float = float(index) / RATE
		# A soft square: the first odd harmonics, so that even the cashier's low voice is heard on small speakers.
		var tone: float = 0.0
		for harmonic: int in [1, 3, 5, 7]:
			tone += sin(t * TAU * pitch * harmonic) / harmonic
		var value: float = lerpf(tone * 0.8, random.randf_range(-1.0, 1.0), rough)
		# In over 3 ms, out to nothing at the end: no click.
		var along: float = float(index) / count
		value *= minf(t / 0.003, 1.0) * pow(1.0 - along, 1.5)
		bytes.encode_s16(index * 2, int(clampf(value * 0.42, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
