class_name SpeechTyper
extends RefCounted
## The queue of spoken lines and the typing of the one on the screen, without nodes (the HUD draws and plays). A line that
## comes while another is being typed waits for it; a waiting line shortens the rest of the one before. `cut()` ends all at
## once, in the middle of a word. Keys are translated when they are drawn, so a change of language shows at once.

## One letter in this many makes a sound; spaces and marks never do.
const LETTERS_PER_BLIP: int = 2
## With somebody waiting, a finished line stays only this long, and never more than this many wait: old ones are dropped.
const HOLD_WHEN_AWAITED: float = 0.7
const MOST_WAITING: int = 4

## The line on the screen: speaker, text (keys), colour, mood. Empty: nobody speaks.
var line: Dictionary = {}
var waiting: Array[Dictionary] = []
## Letters shown so far.
var shown: int = 0

var _typed: float = 0.0
var _held: float = 0.0
var _next_blip: int = 0


func say(speaker_key: String, text_key: String, colour: Color) -> void:
	waiting.append({"speaker": speaker_key, "text": text_key, "colour": colour, "mood": SpeechVoice.mood_of(text_key)})
	if line.is_empty():
		_next()
	elif waiting.size() > MOST_WAITING:
		waiting.pop_front()


## Everything stops at once (a cut of the tape in the middle of a word).
func cut() -> void:
	waiting.clear()
	line = {}
	shown = 0


func is_typing(text: String) -> bool:
	return not line.is_empty() and shown < text.length()


## One frame; `text` is the line on the screen in the language of the player. True when a blip is due.
func advance(delta: float, text: String) -> bool:
	if line.is_empty():
		return false
	if shown < text.length():
		_typed += delta * SpeechVoice.letters_per_second(line["speaker"], line["mood"])
		var before: int = shown
		shown = mini(int(_typed), text.length())
		return _is_blip_due(text, before)
	_held += delta
	var hold: float = SpeechVoice.hold_seconds(text.length())
	if _held >= (minf(hold, HOLD_WHEN_AWAITED) if not waiting.is_empty() else hold):
		_next()
	return false


## 1 while it is typed and read; a FADE_OUT line goes away letter by letter as it is said.
func opacity(text: String) -> float:
	if line.is_empty():
		return 0.0
	match line["mood"] as SpeechVoice.Mood:
		SpeechVoice.Mood.WHISPER:
			return 0.75
		SpeechVoice.Mood.FADE_OUT:
			return 1.0 - 0.9 * float(shown) / maxi(text.length(), 1)
	return 1.0


## How much of the voice is heard at this letter (1: as loud as it is): a drowned one goes under in all that is louder.
func loudness(text: String) -> float:
	if line.is_empty() or line["mood"] != SpeechVoice.Mood.DROWNED:
		return opacity(text)
	var under: int = SpeechVoice.drowned().length()
	return 1.0 - 0.94 * smoothstep(0.0, 0.7, float(shown - (text.length() - under)) / under)


func _next() -> void:
	line = waiting.pop_front() if not waiting.is_empty() else {}
	shown = 0
	_typed = 0.0
	_held = 0.0
	_next_blip = 0


func _is_blip_due(text: String, before: int) -> bool:
	for index: int in range(maxi(before, _next_blip), shown):
		var letter: String = text[index]
		if letter.to_upper() != letter.to_lower() or letter.is_valid_int():
			_next_blip = index + LETTERS_PER_BLIP
			return true
	return false
