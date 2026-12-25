class_name PhoneSettings
extends PhoneApp
## The ringing tone, the tones of the keys, the wallpaper, and what the phone says of itself.

const NAMES: Array[String] = ["PHONE_TONE", "PHONE_KEY_TONES", "PHONE_WALLPAPER", "PHONE_ABOUT"]


func key(name: StringName) -> void:
	if name == &"soft_r":
		ui.back()
		return
	var memory: PhoneMemory = ui.memory
	match pick(&"ok" if name == &"right" else name, NAMES.size(), NAMES.size()):
		0:
			memory.tone = (memory.tone + 1) % PhoneMemory.TONES
			ui.beeped.emit("phone_ring_%d" % memory.tone)
		1: memory.key_tones = not memory.key_tones
		2: memory.wallpaper = (memory.wallpaper + 1) % PhoneMemory.WALLPAPERS
		3: ui.open(About.new())


func draw() -> void:
	sheet(ui.tr("PHONE_SETTINGS"))
	var values: Array[String] = [str(ui.memory.tone + 1), ui.tr("PHONE_YES" if ui.memory.key_tones else "PHONE_NO"), str(ui.memory.wallpaper + 1), ""]
	rows(NAMES.size(), NAMES.size(), 38.0, 20.0, func(row: int, y: float, ink: Color) -> void:
		Pixel.text(ui, Vector2(8.0, y + 3.0), ui.tr(NAMES[row]), ink)
		Pixel.to_the_right(ui, Vector2(W - 11.0, y + 3.0), values[row], Color(ink, 0.65)))
	softs("PHONE_CHANGE", "PHONE_BACK")


class About:
	extends PhoneApp

	func key(name: StringName) -> void:
		if name == &"soft_r":
			ui.back()

	func draw() -> void:
		sheet(ui.tr("PHONE_ABOUT"))
		var lines: Array[Array] = [
			["PHONE_MODEL", "TELKO M2"], ["PHONE_MY_NUMBER", PhoneBook.number_of(ui.memory.character)], ["PHONE_MADE", "08.2005"],
			["PHONE_SNAKE", str(ui.memory.snake_best)],
		]
		for index: int in lines.size():
			Pixel.text(ui, Vector2(8.0, 38.0 + index * 16.0), ui.tr(str(lines[index][0])), Color(INK, 0.55))
			Pixel.to_the_right(ui, Vector2(W - 8.0, 38.0 + index * 16.0), str(lines[index][1]), INK)
		softs("", "PHONE_BACK")
