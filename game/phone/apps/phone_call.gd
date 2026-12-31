class_name PhoneCall
extends PhoneApp
## A call that is being made: dial tone, ringing, somebody (or something) that answers. PhoneBook says who. Without a
## network nothing rings.

enum Phase { DIAL, RINGING, BUSY, VOICE, TALK, NO_SERVICE }

const DIAL_SECONDS: float = 1.3
const BUSY_SECONDS: float = 3.2
const VOICE_SECONDS: float = 4.0
const RING_SECONDS: float = 12.0
const NO_SERVICE_SECONDS: float = 3.0
## Before the first word, and a line of so many letters.
const BREATH_SECONDS: float = 0.6
const LINE_SECONDS: float = 1.4
const LETTER_SECONDS: float = 0.055

var number: String = ""
var phase: Phase = Phase.DIAL

var _reply: Array = []
var _clock: float = 0.0
var _talked: float = 0.0
var _line: int = -1
var _said: String = ""


static func to(wanted: String) -> PhoneCall:
	var call: PhoneCall = PhoneCall.new()
	call.number = wanted
	return call


func opened() -> void:
	_reply = PhoneBook.reply_to(number)
	if ui.bars > 0 or _his_phone() != null:
		ui.looped.emit("phone_dialtone")
	else:
		_go(Phase.NO_SERVICE, "")
		_said = ui.tr("PHONE_NO_SERVICE")
		ui.beeped.emit("phone_fail")


## His phone is quite near, though there is no network: this one call gets through (PhoneInHer). Null anywhere else.
func _his_phone() -> PhoneInHer:
	var phone: PhoneInHer = PhoneInHer.near(ui) if number == PhoneBook.ARMAN else null
	return phone if phone != null and phone.is_reached() else null


func closed() -> void:
	ui.looped.emit("")
	PhoneMemory.remember(ui.memory.calls, PhoneMessage.make(number, str(int(_talked)), ui.date(), ui.clock(), true))


func key(name: StringName) -> void:
	if name in [&"end", &"soft_r", &"ok", &"soft_l"]:
		_hang_up()


func _hang_up() -> void:
	ui.back()
	ui.beeped.emit("phone_end")


func _go(next: Phase, loop: String) -> void:
	phase = next
	_clock = 0.0
	ui.looped.emit(loop)


func tick(delta: float) -> void:
	_clock += delta
	match phase:
		Phase.DIAL:
			if _clock > DIAL_SECONDS:
				_connect_or_not()
		Phase.RINGING:
			var answers: bool = _reply[0] == PhoneBook.Reply.ANSWER
			if answers and _clock > float(_reply[1]):
				_go(Phase.TALK, "")
			elif not answers and _clock > RING_SECONDS:
				_voice("PHONE_NO_ANSWER")
		Phase.BUSY, Phase.VOICE, Phase.NO_SERVICE:
			if _clock > {Phase.BUSY: BUSY_SECONDS, Phase.VOICE: VOICE_SECONDS, Phase.NO_SERVICE: NO_SERVICE_SECONDS}[phase]:
				_hang_up()
		Phase.TALK:
			_talk(delta)


func _connect_or_not() -> void:
	match _reply[0]:
		PhoneBook.Reply.BUSY: _go(Phase.BUSY, "phone_busy")
		PhoneBook.Reply.WRONG: _voice("PHONE_NOT_AVAILABLE")
		_:
			_go(Phase.RINGING, "phone_ringback")
			if _his_phone() != null:
				_his_phone().dial()


func _voice(words_key: String) -> void:
	_go(Phase.VOICE, "")
	_said = ui.tr(words_key)


func _talk(delta: float) -> void:
	_talked += delta
	var lines: Array = _reply[2]
	var needs: float = BREATH_SECONDS if _line < 0 else LINE_SECONDS + _said.length() * LETTER_SECONDS
	if _clock < needs:
		return
	_clock = 0.0
	_line += 1
	if _line >= lines.size():
		_hang_up()
		return
	_said = ui.tr(str(lines[_line])).replace("%TIME%", ui.clock())


func draw() -> void:
	bands(Color("123a5a"), Color("050c18"))
	status()
	var who: String = ui.name_of(number)
	ui.draw_circle(Vector2(64.0, 46.0), 19.0, Color("2a6aa0"))
	ui.draw_circle(Vector2(64.0, 46.0), 17.0, Color("0c2238"))
	Pixel.centred(ui, Vector2(64.0, 35.0), who.left(1), Color("bfe4ff"), 3)
	Pixel.centred(ui, Vector2(64.0, 70.0), who, PAPER)
	if who != number:
		Pixel.centred(ui, Vector2(64.0, 81.0), number, Color(PAPER, 0.6))
	Pixel.centred(ui, Vector2(64.0, 93.0), _state(), Color("8affb0") if phase == Phase.TALK else WARM)
	if _said != "":
		var lines: PackedStringArray = Pixel.wrap(_said, int(W) - 12)
		for index: int in mini(4, lines.size()):
			Pixel.centred(ui, Vector2(64.0, 106.0 + index * Pixel.LINE), lines[index], PAPER)
	softs("", "PHONE_HANG_UP")


func _state() -> String:
	match phase:
		Phase.DIAL, Phase.RINGING: return ui.tr("PHONE_CALLING") + ".".repeat(int(ui.seconds() * 2.0) % 4)
		Phase.BUSY: return ui.tr("PHONE_BUSY")
		Phase.TALK: return "%02d:%02d" % [int(_talked) / 60, int(_talked) % 60]
	return ""
