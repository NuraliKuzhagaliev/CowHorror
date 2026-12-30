extends ScareLabPlace
## The quiet cards of chapter 1, one word for each: fridge, dog, shadow, lane, friend; `lamp`: with the torch on it.

var director: ScareDirector


func at(x: float, y: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, y, z))


func run() -> void:
	if lab.has("lane") or lab.has("friend"):
		await _in_the_corn()
		return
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


func _in_the_corn() -> void:
	await lab.open(SteppeStory.LEVEL_INDEX)
	director = ScareDirector.of(lab.level)
	var story: SteppeStory = lab.level.get(&"story") as SteppeStory
	for tick: int in 60:
		if story.events._loss != null:
			break
		await lab.wait(0.1)
	story.set_physics_process(false)
	await lab.wait(1.5)
	var place: Vector2 = Vector2(180.0, 0.3)
	var stand: Callable = func(metre: float) -> void:
		var here: Vector3 = story.field.ground(Vector2(metre, 0.3)) + Vector3.UP * 0.05
		lab.stand(lab.own, here, story.field.ground(Vector2(metre + 14.0, 0.0)) + Vector3.UP * 1.4)
	stand.call(place.x)
	story.field.begin_in_the_lull()
	if lab.has("bike"):
		var own_lamp: SpotLight3D = SpotLight3D.new()
		own_lamp.light_energy = 3.0
		own_lamp.spot_range = 22.0
		lab.own.camera().add_child(own_lamp)
	await lab.wait(1.0)
	await lab.shot("0_before")
	_go(CornLane.ID if lab.has("lane") else CornFriend.ID)
	if lab.has("lane"):
		lab.look(lab.own, director._run.place.origin.lerp(lab.own.global_position, 0.5) + Vector3.UP * 1.2)
	for index: int in 6:
		await lab.wait(0.8)
		if index == 3 and lab.has("lamp"):
			lab.own.flashlight.follow(true, true)
			lab.look(lab.own, director._run.place.origin + Vector3.UP * 1.0)
		await lab.shot("%d_corn" % (index + 1))
