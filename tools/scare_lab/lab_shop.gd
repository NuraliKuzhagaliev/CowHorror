extends ScareLabPlace
## The shop as it stands, from a few places. Word `cost`: what the monitor over the till and the mirror in the door take, in real time.


func at(x: float, y: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, y, z))


func run() -> void:
	await lab.open(RiversideStory.LEVEL_INDEX)
	var story: RiversideStory = lab.level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	story.intro.end()
	lab.level.call(&"set_night", true)
	lab.level.call(&"cover", false, 0.0)
	(lab.main.get_node(^"UI/Hud") as Control).visible = false
	if lab.has("cost"):
		await _measure(story.scare)
		return
	lab.stand(lab.own, at(1576.6, 9.25, -99.6), at(1576.7, 10.7, -97.7))
	await lab.wait(1.0)
	await lab.shot("a_own_to_door")
	lab.look(lab.own, at(1577.6, 10.6, -106.0))
	await lab.wait(0.3)
	await lab.shot("b_own_to_hall")
	lab.look(lab.own, at(1582.8, 10.8, -100.0))
	await lab.wait(0.3)
	await lab.shot("c_own_to_till")
	lab.stand(lab.own, at(1580.3, 9.25, -101.0), at(1583.9, 11.7, -98.9))
	await lab.wait(0.3)
	await lab.shot("d_corner_right")
	lab.look(lab.own, at(1584.2, 11.6, -102.5))
	await lab.wait(0.3)
	await lab.shot("e_corner_left")
	lab.stand(lab.own, at(1575.3, 9.25, -94.5), at(1577.0, 10.7, -97.7))
	await lab.wait(1.2)
	await lab.shot("f_outside")
	await lab.look_from("g_top", at(1577.0, 11.9, -98.0), at(1577.0, 9.2, -104.5), 110.0)
	await lab.look_from("h_yard", at(1573.0, 10.8, -90.0), at(1577.0, 10.6, -98.0))


func _measure(scare: CashierScare) -> void:
	lab.stand(lab.own, at(1580.3, 9.25, -101.2), scare.monitor.global_position)
	await _cost("monitor", scare.monitor._view, 4.0)
	lab.stand(lab.own, at(1576.75, 9.25, -99.25), at(1576.65, 10.72, -97.8))
	await lab.wait(0.5)
	scare.power.cut()
	scare.mirror.switch(true)
	await _cost("mirror", scare.mirror._view, 2.0)


## The time of one picture of such a view, the dearest and the middle one, on the card and for the engine.
func _cost(called: String, view: SubViewport, seconds: float) -> void:
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	var card: Array[float] = []
	var engine: Array[float] = []
	var until: float = lab.clock + seconds
	while lab.clock < until:
		# Every frame, whatever it does in the game: a view drawn now and then reports nothing.
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await lab.get_tree().process_frame
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))
		engine.append(RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid()))
	card.sort()
	engine.sort()
	print("LAB %s: card %.2f ms (dearest %.2f), engine %.2f ms (dearest %.2f)" % [
		called, card[card.size() / 2], card.back(), engine[engine.size() / 2], engine.back(),
	])
