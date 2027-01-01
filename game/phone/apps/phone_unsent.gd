class_name PhoneUnsent
extends PhoneApp
## Behind the tree: a friend at home has written, back when there was a network. Under it their own answer, already on its way, and it
## does not get there. The phone opens it by itself, once.

const SENDING: float = 1.3
const WORDS: String = "AF_HELP"

var message: PhoneMessage
var _clock: float = 0.0


static func to(answered: PhoneMessage) -> PhoneUnsent:
	var page: PhoneUnsent = PhoneUnsent.new()
	page.message = answered
	return page


func has_failed() -> bool:
	return _clock >= SENDING


func tick(delta: float) -> void:
	var was: bool = has_failed()
	_clock += delta
	if has_failed() and not was:
		ui.beeped.emit("phone_fail")


func key(name: StringName) -> void:
	if name in [&"soft_r", &"ok", &"soft_l"]:
		ui.back()


func draw() -> void:
	sheet(ui.name_of(message.number))
	var y: float = 32.0
	Pixel.text(ui, Vector2(6.0, y), message.time, Color(INK, 0.5))
	y += 10.0
	for line: String in Pixel.wrap(message.words(), int(W) - 12):
		Pixel.text(ui, Vector2(6.0, y), line, Color(INK, 0.75))
		y += Pixel.LINE
	y += 5.0
	var mine: PackedStringArray = Pixel.wrap(ui.tr(WORDS), int(W) - 22)
	var box: Rect2 = Rect2(8.5, y + 0.5, W - 13.0, mine.size() * Pixel.LINE + 7.0)
	ui.draw_rect(box, Color.WHITE)
	ui.draw_rect(box, ALARM if has_failed() else BLUE, false, 1.0)
	for line: String in mine:
		Pixel.text(ui, Vector2(13.0, y + 4.0), line, INK)
		y += Pixel.LINE
	y = box.end.y + 5.0
	if has_failed():
		var strip: Rect2 = Rect2(4.0, y, W - 8.0, 21.0)
		# It goes on and off: whoever looks past the phone sees it too.
		ui.draw_rect(strip, ALARM if ui.blink(0.9, 0.6) else BAR)
		Pixel.centred(ui, Vector2(W * 0.5, y + 7.0), ui.tr("AF_NOT_SENT"), Color.WHITE)
	else:
		Pixel.text(ui, Vector2(9.0, y + 3.0), ui.tr("AF_SENDING") + ".".repeat(1 + int(_clock * 4.0) % 3), BLUE)
	softs("", "PHONE_BACK")
