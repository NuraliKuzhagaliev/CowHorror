class_name SpeechLabel
extends RichTextLabel
## Shows the lines of a SpeechTyper letter by letter and plays the blips of whoever speaks. The HUD has two: what is said to
## the team, and, smaller and quieter, what is said beside the way by somebody else (`make_aside`).

## Another line is on the screen now.
signal began(speaker_key: String, line_key: String, seconds: float)

const LETTER_SIZE: float = 16.0
## Letters of a panicked line tremble this much (times the player's setting for shaking).
const SHAKE_LEVEL: float = 7.0
const OUTLINE: int = 6
const ASIDE_SIZE: float = 0.8
const ASIDE_OPACITY: float = 0.7
## What stands there instead of the letters of a drowned line: signs that crawl like the insects that drown it, new ones so often
## (seconds), and paler than what was said before.
const CRAWLING: String = ",.'`;:-\"~^"
const CRAWLS_EVERY: float = 0.09
const DROWNED_OPACITY: float = 0.62

var typer: SpeechTyper = SpeechTyper.new()

var _size: float = 1.0
var _most: float = 1.0
var _blip: AudioStreamPlayer
var _told: Dictionary = {}
var _crawl_in: float = 0.0


static func make_aside() -> SpeechLabel:
	var label: SpeechLabel = SpeechLabel.new()
	label.name = "Aside"
	label._size = ASIDE_SIZE
	label._most = ASIDE_OPACITY
	label.bbcode_enabled = true
	label.fit_content = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_left = 0.25
	label.anchor_right = 0.75
	# Above the notices (a key told while somebody talks on a bench).
	label.anchor_top = 0.65
	label.anchor_bottom = 0.71
	return label


func _ready() -> void:
	visible = false
	add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	add_theme_constant_override(&"outline_size", OUTLINE)
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	plate.set_corner_radius_all(3)
	plate.set_content_margin_all(6.0)
	add_theme_stylebox_override(&"normal", plate)
	_blip = AudioStreamPlayer.new()
	_blip.bus = Settings.BUS_VOICE
	_blip.max_polyphony = 2
	add_child(_blip)


func say(speaker_key: String, line_key: String, colour: Color) -> void:
	typer.say(speaker_key, line_key, colour)
	write()


## The words stop at once, in the middle of a letter.
func cut() -> void:
	typer.cut()
	visible = false


func advance(delta: float) -> void:
	var before: Dictionary = typer.line
	if typer.advance(delta, _words()) and (get_parent() as Control).is_visible_in_tree():
		_play_blip()
	_crawl_in -= delta
	if not is_same(before, typer.line) or _is_drowned() and _crawl_in <= 0.0:
		_crawl_in = CRAWLS_EVERY
		write()
	if not is_same(_told, typer.line):
		_told = typer.line
		if not _told.is_empty():
			began.emit(_told["speaker"], _told["text"], SpeechVoice.seconds(_told["speaker"], tr(_told["text"]), _told["mood"]))
	visible = not typer.line.is_empty() and Settings.subtitles
	if visible:
		# The name and its colon are there at once.
		visible_characters = tr(typer.line["speaker"]).length() + 2 + typer.shown
		modulate.a = typer.opacity(_words()) * _most


## The line again from its start (a new one, or another language).
func write() -> void:
	if typer.line.is_empty():
		return
	var words: String = (tr(typer.line["text"]) if _is_drowned() else _words()).replace("[", "[lb]")
	if _is_drowned():
		words += "[color=#%s]%s[/color]" % [Color(1.0, 1.0, 1.0, DROWNED_OPACITY).to_html(), _crawl()]
	if typer.line["mood"] == SpeechVoice.Mood.PANIC and Settings.camera_shake > 0.0:
		words = "[shake rate=22 level=%d connected=0]%s[/shake]" % [ceili(SHAKE_LEVEL * Settings.camera_shake), words]
	text = "[font_size=%d][color=#%s]%s:[/color] %s[/font_size]" % [
		roundi(LETTER_SIZE * _size * Settings.subtitle_size), (typer.line["colour"] as Color).to_html(false), tr(typer.line["speaker"]).replace("[", "[lb]"), words]


func _words() -> String:
	return SpeechVoice.whole(tr(typer.line["text"]), typer.line["mood"]) if not typer.line.is_empty() else ""


func _is_drowned() -> bool:
	return not typer.line.is_empty() and typer.line["mood"] == SpeechVoice.Mood.DROWNED


## As many signs as there are letters, so that the typing goes on; the words stay where they are.
static func _crawl() -> String:
	var signs: String = ""
	for letter: String in SpeechVoice.drowned():
		signs += letter if letter == " " else CRAWLING[randi() % CRAWLING.length()]
	return signs


func _play_blip() -> void:
	var speaker: String = typer.line["speaker"]
	var mood: SpeechVoice.Mood = typer.line["mood"]
	var spread: float = SpeechVoice.spread(speaker, mood)
	_blip.stream = SpeechVoice.blip(speaker)
	_blip.volume_db = SpeechVoice.volume_db(speaker, mood) + linear_to_db(maxf(typer.loudness(_words()), 0.05))
	_blip.pitch_scale = 1.0 + randf_range(-spread, spread)
	_blip.play()
