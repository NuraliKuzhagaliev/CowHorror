class_name PhoneUi
extends Control
## What runs in the button phone M2: a screen of 128 x 160 with the screens of `PhoneApp` one over the other. It
## lives in a SubViewport (`PhoneScreen`) and only draws and thinks; keys come through `press`, the rest of the game hears
## its signals. After the artist's phone (items pack v22), in our words and with our network.

## The player wants the lamp on or off / this message sent to a hero / the phone in the pocket.
signal lamp_wanted(on: bool)
signal sms_wanted(character: int, text: String)
signal pocket_wanted
## A sound of ItemSounds, once; or one that goes on until it is stopped ("" stops).
signal beeped(sound: String)
signal looped(sound: String)

enum RadioState { SILENT, TALKS, HEARS }

const SIZE: Vector2i = Vector2i(128, 160)
const KEYS: Array[StringName] = [
	&"0", &"1", &"2", &"3", &"4", &"5", &"6", &"7", &"8", &"9", &"star", &"hash", &"soft_l", &"soft_r", &"call", &"end",
	&"up", &"down", &"left", &"right", &"ok",
]
const SAID_SECONDS: float = 1.8
const ICONS: Texture2D = preload("res://assets/items/phone/phone_icons.png")
const WALLPAPERS: Texture2D = preload("res://assets/items/phone/phone_wallpapers.png")

var memory: PhoneMemory = PhoneMemory.of(0)
## The network, 0 to 4.
var bars: int = 4:
	set(value):
		if bars != value:
			bars = value
			queue_redraw()
var is_lamp_on: bool = true:
	set(value):
		if is_lamp_on != value:
			is_lamp_on = value
			queue_redraw()
var radio_state: RadioState = RadioState.SILENT:
	set(value):
		if radio_state != value:
			radio_state = value
			queue_redraw()
## The screens, the one in use last.
var stack: Array[PhoneApp] = []

var _time: float = 0.0
var _said: String = ""
var _said_left: float = 0.0


func _init() -> void:
	size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	stack = [_with_ui(PhoneHome.new())]


func _with_ui(app: PhoneApp) -> PhoneApp:
	app.ui = self
	return app


func top() -> PhoneApp:
	return stack.back()


func open(app: PhoneApp) -> void:
	stack.append(_with_ui(app))
	app.opened()
	queue_redraw()


## Out of this screen; from the first one into the pocket.
func back() -> void:
	if stack.size() > 1:
		(stack.pop_back() as PhoneApp).closed()
	else:
		pocket_wanted.emit()
	queue_redraw()


func home() -> void:
	while stack.size() > 1:
		(stack.pop_back() as PhoneApp).closed()
	queue_redraw()


## A message over the screen for a moment (words, not a key).
func say(words: String, seconds: float = SAID_SECONDS) -> void:
	_said = words
	_said_left = seconds
	queue_redraw()


func press(name: StringName) -> void:
	if not KEYS.has(name):
		return
	if memory.key_tones:
		beeped.emit("phone_key_" + _tone_of(name))
	queue_redraw()
	if _said_left > 0.0 and not top() is PhoneCall:
		_said_left = 0.0
		if name in [&"ok", &"soft_l", &"soft_r", &"end"]:
			return
	if name == &"end" and not top() is PhoneCall:
		if stack.size() > 1:
			home()
		else:
			pocket_wanted.emit()
		return
	top().key(name)


## A sign typed on the keyboard, while words are being written. False when nothing is.
func type_sign(sign: String) -> bool:
	var page: PhoneMail.Write = top() as PhoneMail.Write
	if page == null:
		return false
	page.type_sign(sign)
	if memory.key_tones:
		beeped.emit("phone_key_" + _tone_of(PhoneMail.Write.key_with(sign)))
	queue_redraw()
	return true


static func _tone_of(name: StringName) -> String:
	match name:
		&"star": return "s"
		&"hash": return "h"
	return String(name) if String(name).length() == 1 else "nav"


## Somebody's message arrives, wherever one is in the phone.
func receive(character: int, words: String, is_key: bool = false) -> void:
	var message: PhoneMessage = PhoneMessage.make(PhoneBook.number_of(character), words, date(), clock(), false)
	message.is_key = is_key
	PhoneMemory.remember(memory.inbox, message)
	say(tr("PHONE_NEW_MESSAGE"))


func send(number: String, words: String) -> void:
	while stack.size() > 1 and (top() is PhoneMail.Write or top() is PhoneMail.Pick or top() is PhoneMail.Ready):
		(stack.pop_back() as PhoneApp).closed()
	if bars <= 0:
		beeped.emit("phone_fail")
		say(tr("PHONE_NOT_SENT"))
		return
	PhoneMemory.remember(memory.sent, PhoneMessage.make(number, words, date(), clock(), true))
	beeped.emit("phone_sent")
	say(tr("PHONE_SENT"))
	if PhoneBook.hero_of(number) >= 0:
		sms_wanted.emit(PhoneBook.hero_of(number), words)


func dial(number: String) -> void:
	if number != "":
		open(PhoneCall.to(number))


## Whom a number belongs to; the number itself when nobody knows it.
func name_of(number: String) -> String:
	var name_key: String = PhoneBook.name_key(number)
	return tr(name_key) if name_key != "" else number


func clock() -> String:
	var whole: int = int(memory.minutes) % 1440
	return "%02d:%02d" % [whole / 60, whole % 60]


func date() -> String:
	return PhoneBook.DATE if memory.minutes < PhoneMemory.DAY else PhoneBook.NEXT_DATE


## True for the first `share` of every `period` seconds.
func blink(period: float, share: float) -> bool:
	return fmod(_time, period) < share


func seconds() -> float:
	return _time


## Everything is as when it is first taken out (the phone is put away): no call goes on in the pocket.
func rest() -> void:
	home()
	looped.emit("")


func _process(delta: float) -> void:
	_time += delta
	if memory.stopwatch_runs:
		memory.stopwatch += delta
	_said_left = maxf(_said_left - delta, 0.0)
	top().tick(delta)
	queue_redraw()


func _draw() -> void:
	top().draw()
	if _said_left > 0.0:
		_draw_said()


func _draw_said() -> void:
	var lines: PackedStringArray = Pixel.wrap(_said, 100)
	var height: float = 16.0 + lines.size() * Pixel.LINE
	var box: Rect2 = Rect2(5.0, roundf(74.0 - height * 0.5), SIZE.x - 10.0, height)
	draw_rect(Rect2(box.position + Vector2(2.0, 2.0), box.size), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(box, Color("f7f3d8"))
	draw_rect(box.grow(-1.5), PhoneApp.INK, false, 1.0)
	for index: int in lines.size():
		Pixel.centred(self, Vector2(SIZE.x * 0.5, box.position.y + 9.0 + index * Pixel.LINE), lines[index], PhoneApp.INK)
