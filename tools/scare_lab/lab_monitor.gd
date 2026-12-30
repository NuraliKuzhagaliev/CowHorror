extends "res://tools/scare_lab/lab_s1.gd"
## The monitor over the till: is he seen on it, and is it seen from where people go? For each of the three times the picture of its lens
## with him and without, how many of its pixels he is and how much of its height, and what the player sees of the tube.

## Where one stands when one looks at it on the usual ways: from the aisle with the tape, on the way to the till, at the till.
const LOOKS_FROM: Array[Vector3] = [Vector3(1577.5, 9.25, -103.0), Vector3(1579.6, 9.25, -103.1), Vector3(1580.6, 9.25, -100.35)]
const GOES: Array[Vector3] = [Vector3(1582.3, 10.6, -101.6), Vector3(1582.6, 10.6, -101.2), Vector3(1582.8, 10.7, -100.0)]


func run() -> void:
	await set_up()
	var monitor: TillMonitor = scare.monitor
	for spot: int in LOOKS_FROM.size():
		# As they go, without a look for it.
		lab.stand(lab.own, _at(LOOKS_FROM[spot]), _at(GOES[spot]))
		await lab.wait(0.6)
		await lab.shot("p%d_passing" % spot)
		monitor.seen = 0
		for time: int in TillMonitor.PLACES.size() + 1:
			lab.look(lab.own, monitor.global_position)
			await lab.wait(0.6)
			var without: Image = _picture()
			await lab.wait(1.1)
			var with_him: Image = _picture()
			await lab.shot("p%d_t%d" % [spot, time])
			with_him.save_png("%s/p%d_t%d_lens.png" % [lab.out, spot, time])
			_count("from %d, time %d, shown %s" % [spot, time, monitor.is_him_shown()], without, with_him)
			lab.look(lab.own, _at(Vector3(1573.2, 10.6, -99.2)))
			await lab.wait(0.4)


func _at(point: Vector3) -> Vector3:
	return RiversideKit.to_world(point)


func _picture() -> Image:
	return scare.monitor._view.get_texture().get_image()


func _count(called: String, without: Image, with_him: Image) -> void:
	var pixels: int = 0
	var rows: Dictionary[int, bool] = {}
	for y: int in with_him.get_height():
		for x: int in with_him.get_width():
			if with_him.get_pixel(x, y).get_luminance() < 0.2 and absf(with_him.get_pixel(x, y).get_luminance() - without.get_pixel(x, y).get_luminance()) > 0.08:
				pixels += 1
				rows[y] = true
	print("LAB monitor %s: %d pixels, %.0f %% of the height" % [called, pixels, 100.0 * rows.size() / with_him.get_height()])
