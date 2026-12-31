extends ScareLabPlace
## The third bell: his two rings beside the player, then the two out of the dark, far; and once more, near. For the ear of the film
## (loudness.py), with a picture of his face at each.

var story: SteppeStory


func run() -> void:
	await lab.open(SteppeStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as SteppeStory
	for tick: int in 60:
		if story.events._loss != null:
			break
		await lab.wait(0.1)
	story.set_physics_process(false)
	story.swarm.skip()
	story.events.skip(false)
	story.events.silence(1.0 if lab.has("dead") else 0.0)
	story.third_bell.may_come = func() -> bool: return true
	var x: float = 60.0
	var ground: float = RoadFriend.floor_height(lab.own.get_world_3d(), Vector3(x, 6.0, 0.0), 4.0, 10.0)
	story.friend.place(Vector3(x + 1.2, ground, -1.4), PI * 0.5)
	lab.stand(lab.own, Vector3(x, ground + 0.05, 1.0), Vector3(x + 1.2, ground + 1.6, -1.4))
	await lab.wait(4.0)
	for time: int in 2:
		story.friend.ring_bell()
		print("LAB his rings at %.2f" % lab.clock)
		story.bell.answered.emit(1)
		await lab.wait(ThirdBell.AFTER)
		print("LAB hit at %.2f" % lab.clock)
		await lab.wait(0.6)
		await lab.shot("ring_%d" % time)
		await lab.wait(5.0)
