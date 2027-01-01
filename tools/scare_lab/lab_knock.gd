extends ScareLabPlace
## The shut door of the toilet: knock, he knocks back; knock, "Occupied!"; knock, nothing, and it comes open by itself. `nobody`: they
## do not knock.

var story: RiversideStory


func run() -> void:
	await lab.open(RiversideStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as RiversideStory
	story.intro.end()
	story.talk.stop()
	var door: Door = lab.level.get_node(RiversideStory.DOOR_PATH) as Door
	var inside: Vector3 = RiversideKit.to_world(RiversideStory.WAY_IN[RiversideStory.WAY_IN.size() - 1])
	story.friend.place(inside, 0.0)
	story.friend.film(false)
	lab.level.call(&"set_night", true)
	lab.level.call(&"cover", false, 0.0)
	var stands: Vector3 = RiversideKit.to_world(Vector3(1573.0, 9.25, -102.9))
	lab.stand(lab.own, stands, door.middle() + Vector3.UP * 0.35)
	door.swing(true, inside, 0.0)
	await lab.wait(2.0)
	story._enter(RiversideStory.Phase.GOING_IN)
	await lab.wait(1.6)
	await lab.shot("0_shut")
	if not lab.has("nobody"):
		for turn: int in 3:
			print("LAB knock %d at %.2f" % [turn, lab.clock])
			await lab.press(&"interact")
			await lab.wait(0.12)
			await lab.shot("%d_knock" % (turn + 1))
			await lab.wait(1.6)
			await lab.shot("%d_after" % (turn + 1))
	while story.phase != RiversideStory.Phase.INSIDE:
		await lab.wait(0.1)
	print("LAB inside at %.2f" % lab.clock)
	await lab.wait(1.2)
	await lab.shot("4_ajar")
	await lab.wait(2.4)
	await lab.shot("5_in_there")
	await lab.wait(1.6)
	print("LAB hit at %.2f" % lab.clock)
	await lab.wait(1.5)
	await lab.shot("6_out")
