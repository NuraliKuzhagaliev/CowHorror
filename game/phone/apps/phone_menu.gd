class_name PhoneMenu
extends PhoneApp
## The nine pictures of the menu; a digit opens its picture at once.

const NAMES: Array[String] = [
	"PHONE_CALLS", "PHONE_CONTACTS", "PHONE_MESSAGES", "PHONE_SNAKE", "PHONE_FM", "PHONE_CLOCK", "PHONE_CALC", "PHONE_TORCH", "PHONE_SETTINGS",
]
const TORCH: int = 7
const MAIL: int = 2
const PICTURE: Vector2 = Vector2(24.0, 24.0)


func key(name: StringName) -> void:
	match name:
		&"left": chosen = posmod(chosen - 1, NAMES.size())
		&"right": chosen = posmod(chosen + 1, NAMES.size())
		&"up": chosen = posmod(chosen - 3, NAMES.size())
		&"down": chosen = posmod(chosen + 3, NAMES.size())
		&"ok", &"soft_l": _start()
		&"soft_r": ui.back()
		_:
			if digit(name) > 0:
				chosen = digit(name) - 1
				_start()


func _start() -> void:
	match chosen:
		0: ui.open(PhoneCalls.new())
		1: ui.open(PhonePeople.new())
		MAIL: ui.open(PhoneMail.new())
		3: ui.open(PhoneSnake.new())
		4: ui.open(PhoneRadioFm.new())
		5: ui.open(PhoneClock.new())
		6: ui.open(PhoneCalc.new())
		TORCH:
			ui.lamp_wanted.emit(not ui.is_lamp_on)
			ui.say(ui.tr("PHONE_TORCH_ON" if ui.is_lamp_on else "PHONE_TORCH_OFF"), 1.0)
		8: ui.open(PhoneSettings.new())


func draw() -> void:
	bands(Color("20307a"), Color("0a1030"))
	status()
	Pixel.centred(ui, Vector2(W * 0.5, 17.0), ui.tr(NAMES[chosen]), WARM)
	for index: int in NAMES.size():
		var at: Vector2 = Vector2(13.0 + (index % 3) * 39.0, 31.0 + (index / 3) * 38.0)
		if index == chosen:
			ui.draw_rect(Rect2(at - Vector2(4.0, 4.0), Vector2(33.0, 33.0)), Color("4a78f0"))
			ui.draw_rect(Rect2(at - Vector2(3.5, 3.5), Vector2(32.0, 32.0)), Color("c8dcff"), false, 1.0)
			at.y += roundf(sin(ui.seconds() * 5.0))
		ui.draw_texture_rect_region(PhoneUi.ICONS, Rect2(at, PICTURE), Rect2(Vector2(index * PICTURE.x, 0.0), PICTURE))
		if index == MAIL and ui.memory.unread() > 0:
			ui.draw_circle(at + Vector2(23.0, 2.0), 5.0, ALARM)
			Pixel.centred(ui, at + Vector2(24.0, -2.0), str(ui.memory.unread()), PAPER)
		if index == TORCH and ui.is_lamp_on:
			ui.draw_rect(Rect2(at + Vector2(-4.0, 27.0), Vector2(33.0, 2.0)), Color("fff2a0"))
	softs("PHONE_SELECT", "PHONE_BACK")
