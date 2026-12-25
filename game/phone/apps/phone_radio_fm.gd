class_name PhoneRadioFm
extends PhoneApp
## The FM radio: hiss, and where a station is, music. It needs the masts as the calls do: past the bridge only hiss.

const FINE: int = 1
const COARSE: int = 5

var tenths: int = 1024


func opened() -> void:
	_tune()


func closed() -> void:
	ui.looped.emit("")


func station() -> String:
	return PhoneBook.STATIONS.get(tenths, "") if ui.bars > 0 else ""


func key(name: StringName) -> void:
	match name:
		&"soft_r":
			ui.back()
			return
		&"left", &"4": tenths -= FINE
		&"right", &"6": tenths += FINE
		&"up", &"2": tenths += COARSE
		&"down", &"8": tenths -= COARSE
		&"ok", &"soft_l": _seek()
		_: return
	tenths = clampi(tenths, PhoneBook.FROM_FM, PhoneBook.TO_FM)
	_tune()


## On to the next station.
func _seek() -> void:
	var known: Array = PhoneBook.STATIONS.keys()
	known.sort()
	for at: int in known:
		if at > tenths:
			tenths = at
			return
	tenths = known[0]


func _tune() -> void:
	ui.looped.emit("radio_station" if station() != "" else "radio_static")


func draw() -> void:
	bands(Color("5a1e1a"), Color("1a0808"))
	status()
	Pixel.centred(ui, Vector2(64.0, 18.0), ui.tr("PHONE_FM"), Color("ffd0a0"))
	Pixel.centred(ui, Vector2(64.0, 36.0), "%d.%d" % [tenths / 10, tenths % 10], WARM, 3)
	Pixel.centred(ui, Vector2(64.0, 63.0), "MHz", Color("ffd0a0"))
	ui.draw_rect(Rect2(8.0, 78.0, 112.0, 20.0), Color("2a0e0c"))
	for mark: int in 23:
		ui.draw_rect(Rect2(roundf(8.0 + mark * 5.0), 80.0, 1.0, 8.0 if mark % 5 == 0 else 4.0), Color("ffb080"))
	var along: float = float(tenths - PhoneBook.FROM_FM) / (PhoneBook.TO_FM - PhoneBook.FROM_FM)
	ui.draw_rect(Rect2(roundf(8.0 + along * 110.0), 78.0, 2.0, 20.0), Color("ff4030"))
	var name: String = station()
	Pixel.centred(ui, Vector2(64.0, 104.0), name if name != "" else "- - -", PAPER if name != "" else Color(PAPER, 0.4))
	for bar: int in 22:
		var wave: float = sin(ui.seconds() * 9.0 + bar * 0.9) * sin(ui.seconds() * 4.0 + bar * 0.4) if name != "" else randf_range(-0.5, 0.5)
		var height: float = roundf(2.0 + 10.0 * absf(wave))
		ui.draw_rect(Rect2(9.0 + bar * 5.0, roundf(129.0 - height * 0.5), 3.0, height), Color("ff8a50") if name != "" else Color("7a4a40"))
	softs("PHONE_SEEK", "PHONE_BACK")
