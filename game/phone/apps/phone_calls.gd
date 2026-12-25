class_name PhoneCalls
extends PhoneApp
## The calls that were made.

const SHOWN: int = 6


func key(name: StringName) -> void:
	if name == &"soft_r":
		ui.back()
		return
	var row: int = pick(&"ok" if name == &"call" else name, ui.memory.calls.size(), SHOWN)
	if row >= 0:
		ui.dial(ui.memory.calls[row].number)


func draw() -> void:
	sheet(ui.tr("PHONE_CALLS"))
	rows(ui.memory.calls.size(), SHOWN, 32.0, 19.0, _draw_row, "PHONE_NO_CALLS")
	softs("PHONE_CALL", "PHONE_BACK")


func _draw_row(number: int, y: float, ink: Color) -> void:
	var made: PhoneMessage = ui.memory.calls[number]
	Pixel.text(ui, Vector2(6.0, y), Pixel.RIGHT, Color("2aa85a"))
	Pixel.text(ui, Vector2(18.0, y - 1.0), ui.name_of(made.number), ink)
	Pixel.text(ui, Vector2(18.0, y + 8.0), "%s  %s" % [made.time, ui.tr("PHONE_SECONDS") % made.text.to_int()], Color(ink, 0.7))
