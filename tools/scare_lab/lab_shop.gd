extends ScareLabPlace
## The shop as it stands, from a few places.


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
