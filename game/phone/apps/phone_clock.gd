class_name PhoneClock
extends PhoneApp
## The clock and the stopwatch (it runs on in the pocket).


func key(name: StringName) -> void:
	match name:
		&"ok", &"soft_l": ui.memory.stopwatch_runs = not ui.memory.stopwatch_runs
		&"0": ui.memory.stopwatch = 0.0
		&"soft_r": ui.back()


func draw() -> void:
	bands(Color("1c2c50"), Color("060a18"))
	status()
	var centre: Vector2 = Vector2(64.0, 58.0)
	ui.draw_circle(centre, 34.0, Color("c8d4f0"))
	ui.draw_circle(centre, 31.0, Color("f8faff"))
	for hour: int in 12:
		var size: float = 3.0 if hour % 3 == 0 else 2.0
		ui.draw_rect(Rect2((centre + _hand(hour / 12.0) * 27.0).round() - Vector2.ONE, Vector2(size, size)), INK)
	ui.draw_line(centre, centre + _hand(fmod(ui.memory.minutes, 720.0) / 720.0) * 15.0, INK, 3.0)
	ui.draw_line(centre, centre + _hand(fmod(ui.memory.minutes, 60.0) / 60.0) * 24.0, INK, 2.0)
	ui.draw_line(centre, centre + _hand(fmod(ui.memory.minutes, 1.0)) * 26.0, Color("e03a3a"), 1.0)
	Pixel.centred(ui, Vector2(64.0, 98.0), "%s  %s" % [ui.clock(), PhoneBook.DATE], PAPER)
	var run: float = ui.memory.stopwatch
	Pixel.centred(ui, Vector2(64.0, 112.0), "%02d:%02d.%d" % [int(run) / 60, int(run) % 60, int(fmod(run, 1.0) * 10.0)], WARM, 2)
	Pixel.centred(ui, Vector2(64.0, 133.0), ui.tr("PHONE_RESET"), Color(PAPER, 0.5))
	softs("PHONE_STOP" if ui.memory.stopwatch_runs else "PHONE_START", "PHONE_BACK")


## The way a hand points, `turn` of the round.
static func _hand(turn: float) -> Vector2:
	return Vector2(sin(turn * TAU), -cos(turn * TAU))
