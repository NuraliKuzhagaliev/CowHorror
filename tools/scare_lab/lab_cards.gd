extends ScareLabPlace
## The quiet cards of chapter 1, one word for each: fridge, dog, shadow.

var director: ScareDirector


func at(x: float, y: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, y, z))


func run() -> void:
	await lab.open(RiversideStory.LEVEL_INDEX)
	director = ScareDirector.of(lab.level)
	var story: RiversideStory = lab.level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	story.intro.end()
	lab.level.call(&"set_night", true)
	lab.level.call(&"cover", false, 0.0)
	story.phase = RiversideStory.Phase.SHOPPING
	if lab.has("fridge"):
		lab.stand(lab.own, at(1576.6, 9.25, -94.0), at(1576.7, 10.7, -90.7))
		await lab.wait(1.0)
		_go(FridgeNumber.ID)
		lab.stand(lab.own, at(1576.6, 9.25, -99.6), at(1576.4, 10.6, -106.0))
		await lab.wait(1.0)
		await lab.shot("0_far")
		lab.stand(lab.own, at(1576.2, 9.25, -104.2), at(1575.95, 10.55, -106.0))
		await lab.wait(0.6)
		await lab.shot("1_near")
	elif lab.has("dog"):
		var dog: StrayDog = lab.level.get(&"dog") as StrayDog
		var ahead: Vector3 = dog.global_basis.z
		lab.stand(lab.own, dog.global_position + ahead * 2.4 + Vector3.UP * 0.1, dog.global_position + Vector3.UP * 0.4)
		await lab.wait(1.0)
		await lab.shot("0_sleeps")
		_go(DogGrowl.ID)
		for index: int in 4:
			await lab.wait(1.0)
			await lab.shot("%d_growls" % (index + 1))
		await lab.wait(3.0)
		await lab.shot("5_sleeps")
	else:
		story.friend.place(story.on_ground([RiversideStory.WAY_TO_WAIT[2]])[0], PI)
		lab.stand(lab.own, at(1577.4, 9.25, -101.4), at(1578.9, 10.7, -97.9))
		await lab.wait(1.0)
		await lab.shot("0_before")
		_go(WindowShadow.ID)
		for index: int in 3:
			await lab.wait(1.3)
			await lab.shot("%d_shadow" % (index + 1))
		lab.look(lab.own, story.friend.global_position + Vector3.UP * 1.4)
		await lab.wait(0.3)
		await lab.shot("4_whose")


func _go(id: String) -> void:
	var card: ScareCard = director._cards[id]
	var run_now: ScareRun = director._new_run(1, Transform3D.IDENTITY, 1)
	print("LAB hit at %.2f, %s ready %s" % [lab.clock, id, card.is_ready(run_now)])
	director.start(id, 1)
