class_name PhoneScreen
extends CanvasLayer
## The little screen of the button phone while it is out (docs/story/SCRIPT_CH1_2026-12-25.md, the basic item): the
## signal, the number that is being dialled and the radio. Enter opens the dialler; then the digit keys type into the phone
## and not into the hands, Backspace takes a digit back, Enter calls, and Backspace on an empty line closes it. One can
## walk meanwhile. Calling needs a network (up to the broken bridge); the radio (`PhoneRadio`) does not.
## Only on the owner's peer; `PocketLight` makes it.

enum Step { IDLE, DIAL, RINGING, ANSWER }

## Numbers that answer something else than "not available": digits -> translation key. For later chapters and secrets.
const ANSWERS: Dictionary[String, String] = {}
const NOT_AVAILABLE: String = "PHONE_NOT_AVAILABLE"
const LONGEST: int = 12
const RING_SECONDS: float = 3.2
const RING_EVERY: float = 1.6
const ANSWER_SECONDS: float = 3.0
const FONT: FontFile = preload("res://assets/fonts/pt_sans/PT_Sans-Web-Regular.ttf")
const GLASS: Color = Color(0.44, 0.53, 0.33)
const INK: Color = Color(0.08, 0.12, 0.06)
const CASE: Color = Color(0.09, 0.1, 0.12)
const SIZE: Vector2 = Vector2(230.0, 128.0)
## The two tones of each key of a real phone: rows (123, 456, 789, 0) and columns (Hz).
const ROWS: Array[float] = [697.0, 770.0, 852.0, 941.0]
const COLUMNS: Array[float] = [1209.0, 1336.0, 1477.0]
const RINGING_HZ: float = 425.0
const RATE: int = 22050

var step: Step = Step.IDLE
var digits: String = ""

var _light: PocketLight
var _clock: float = 0.0
var _rung: int = 0
var _answer: String = ""
## When the network is looked for next (ms).
var _look_again: int = 0
var _signal_text: Label
var _middle: Label
var _bottom: Label
var _voice: AudioStreamPlayer


static func create(light: PocketLight) -> PhoneScreen:
	var made: PhoneScreen = PhoneScreen.new()
	made.name = "PhoneScreen"
	made._light = light
	light.add_child(made)
	return made


func _enter_tree() -> void:
	add_to_group(CutscenePlayer.HUD_GROUP)


func _ready() -> void:
	layer = 6
	visible = false
	_build()
	_light.shone.connect(_on_shone)


func _on_shone(kind: PocketLight.Kind) -> void:
	visible = kind == PocketLight.Kind.PHONE
	if not visible:
		_hang_up()


func _hang_up() -> void:
	step = Step.IDLE
	digits = ""
	_clock = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	match step:
		Step.RINGING:
			if _clock >= _rung * RING_EVERY and _clock < RING_SECONDS:
				_rung += 1
				_play(tone(RINGING_HZ, RINGING_HZ, 0.8))
			if _clock >= RING_SECONDS:
				_say(ANSWERS.get(digits, NOT_AVAILABLE))
		Step.ANSWER:
			if _clock >= ANSWER_SECONDS:
				_hang_up()
	_show()


## Before anything else hears of the key: while a number is typed, a digit is not a place on the belt.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not visible or key == null or not key.pressed or key.alt_pressed or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if press(key.physical_keycode, key.echo):
		get_viewport().set_input_as_handled()


## One key of the keyboard. True when it was meant for the phone.
func press(code: Key, is_echo: bool = false) -> bool:
	var is_enter: bool = code in [KEY_ENTER, KEY_KP_ENTER]
	if step == Step.IDLE:
		if is_enter and not is_echo:
			step = Step.DIAL
		return is_enter
	var digit: int = digit_of(code)
	if digit < 0 and code != KEY_BACKSPACE and not is_enter:
		return false
	if is_echo:
		return true
	if step != Step.DIAL:
		# Any of its keys ends a call.
		_hang_up()
	elif digit >= 0:
		if digits.length() < LONGEST:
			digits += str(digit)
			_play(tone(ROWS[3] if digit == 0 else ROWS[(digit - 1) / 3], COLUMNS[1] if digit == 0 else COLUMNS[(digit - 1) % 3], 0.14))
	elif code == KEY_BACKSPACE:
		if digits.is_empty():
			step = Step.IDLE
		else:
			digits = digits.left(-1)
	elif not digits.is_empty():
		_call()
	return true


static func digit_of(code: Key) -> int:
	if code >= KEY_0 and code <= KEY_9:
		return code - KEY_0
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return code - KEY_KP_0
	return -1


func _call() -> void:
	_clock = 0.0
	_rung = 0
	if PocketLight.finds_network(_light.player):
		step = Step.RINGING
	else:
		_say("PHONE_NO_SERVICE")


func _say(key: String) -> void:
	step = Step.ANSWER
	_clock = 0.0
	_answer = key
	_play(tone(RINGING_HZ, RINGING_HZ, 0.25))


func _show() -> void:
	if Time.get_ticks_msec() >= _look_again:
		_look_again = Time.get_ticks_msec() + 300
		_signal_text.text = "||||" if PocketLight.finds_network(_light.player) else tr("PHONE_NO_SERVICE")
	match step:
		Step.IDLE:
			_middle.text = _radio_line()
			_bottom.text = tr("PHONE_KEYS_IDLE")
		Step.DIAL:
			_middle.text = digits + ("_" if fmod(_clock, 1.0) < 0.5 else " ")
			_bottom.text = tr("PHONE_KEYS_DIAL")
		Step.RINGING:
			_middle.text = digits
			_bottom.text = tr("PHONE_CALLING")
		Step.ANSWER:
			_middle.text = digits
			_bottom.text = tr(_answer)


func _radio_line() -> String:
	var radio: PhoneRadio = _light.radio
	if radio != null and radio.is_on_air:
		return tr("PHONE_RADIO_TALK")
	if radio != null and radio.is_receiving():
		return tr("PHONE_RADIO_HEAR")
	var line: String = tr("PHONE_RADIO")
	return line % ControlBindings.label_of(VoiceChat.WALKIE_ACTION) if line.contains("%s") else line


func _play(sound: AudioStreamWAV) -> void:
	_voice.stream = sound
	_voice.play()


## Two sines together, faded at both ends so that nothing clicks (16-bit mono).
static func tone(low: float, high: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(RATE * seconds)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for index: int in count:
		var t: float = float(index) / RATE
		var edge: float = clampf(minf(t, seconds - t) / 0.01, 0.0, 1.0)
		data.encode_s16(index * 2, int((sin(TAU * low * t) + sin(TAU * high * t)) * 0.5 * edge * 12000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _build() -> void:
	_voice = AudioStreamPlayer.new()
	_voice.name = "Tones"
	_voice.bus = AudioMix.SFX
	_voice.volume_db = -14.0
	add_child(_voice)
	var case: ColorRect = ColorRect.new()
	case.name = "Case"
	case.color = CASE
	case.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	case.offset_left = -SIZE.x - 22.0
	case.offset_top = -SIZE.y - 22.0
	case.offset_right = -14.0
	case.offset_bottom = -14.0
	case.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(case)
	var glass: ColorRect = ColorRect.new()
	glass.name = "Glass"
	glass.color = GLASS
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	case.add_child(glass)
	_signal_text = _label(glass, "Signal", 15, Control.PRESET_TOP_WIDE, HORIZONTAL_ALIGNMENT_RIGHT)
	_middle = _label(glass, "Middle", 23, Control.PRESET_HCENTER_WIDE, HORIZONTAL_ALIGNMENT_CENTER)
	_middle.position.y -= 14.0
	_bottom = _label(glass, "Bottom", 15, Control.PRESET_BOTTOM_WIDE, HORIZONTAL_ALIGNMENT_CENTER)


func _label(glass: Control, title: String, height: int, place: Control.LayoutPreset, side: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.name = title
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_font_size_override(&"font_size", height)
	label.add_theme_color_override(&"font_color", INK)
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	glass.add_child(label)
	label.set_anchors_and_offsets_preset(place, Control.PRESET_MODE_MINSIZE, 6)
	label.grow_vertical = Control.GROW_DIRECTION_BOTH if place == Control.PRESET_HCENTER_WIDE else \
		(Control.GROW_DIRECTION_BEGIN if place == Control.PRESET_BOTTOM_WIDE else Control.GROW_DIRECTION_END)
	return label
