class_name PhoneHome
extends PhoneApp
## The first screen: the wallpaper, the time, what is new. OK opens the menu, a digit starts a number.


func key(name: StringName) -> void:
	match name:
		&"ok", &"soft_l": ui.open(PhoneMenu.new())
		&"soft_r": ui.back()
		&"down": ui.open(PhonePeople.new())
		&"up", &"left": ui.open(PhoneMail.new())
		&"right": ui.open(PhoneSnake.new())
		&"call": ui.open(PhoneCalls.new())
		_: ui.open(PhoneDial.starting_with(PhoneDial.sign_of(name)))


func draw() -> void:
	ui.draw_texture_rect_region(PhoneUi.WALLPAPERS, Rect2(0.0, 0.0, W, H), Rect2(ui.memory.wallpaper * W, 0.0, W, H))
	ui.draw_rect(Rect2(0.0, 0.0, W, 14.0), Color(0.0, 0.0, 0.0, 0.45))
	status()
	_shaded(18.0, ui.tr("PHONE_NET") if ui.bars > 0 else ui.tr("PHONE_NO_SERVICE"), 1)
	_shaded(30.0, ui.clock(), 3)
	_shaded(56.0, PhoneBook.DATE, 1)
	var news: String = _news()
	if news != "":
		var lines: PackedStringArray = Pixel.wrap(news, 98)
		var box: Rect2 = Rect2(10.5, 108.5, 107.0, 8.0 + lines.size() * Pixel.LINE)
		ui.draw_rect(box, Color(0.02, 0.04, 0.12, 0.8))
		ui.draw_rect(box, EDGE, false, 1.0)
		for index: int in lines.size():
			Pixel.centred(ui, Vector2(W * 0.5, 113.0 + index * Pixel.LINE), lines[index], WARM)
	softs("PHONE_MENU", "PHONE_PUT_AWAY")


## The radio first: whoever holds its key has to see that they are heard.
func _news() -> String:
	match ui.radio_state:
		PhoneUi.RadioState.TALKS: return ui.tr("PHONE_RADIO_TALK")
		PhoneUi.RadioState.HEARS: return ui.tr("PHONE_RADIO_HEAR")
	if ui.memory.unread() > 0:
		return "%s %s" % [Pixel.MAIL, ui.tr("PHONE_UNREAD") % ui.memory.unread()]
	return ui.tr("PHONE_RADIO") % ControlBindings.label_of(VoiceChat.WALKIE_ACTION)


func _shaded(y: float, words: String, scale: int) -> void:
	Pixel.centred(ui, Vector2(W * 0.5 + scale, y + scale), words, Color(0.0, 0.0, 0.0, 0.7), scale)
	Pixel.centred(ui, Vector2(W * 0.5, y), words, PAPER, scale)
