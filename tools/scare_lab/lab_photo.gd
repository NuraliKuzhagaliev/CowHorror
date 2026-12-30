extends ScareLabPlace
## The picture at the tree: his recording is over, and the camera goes back by itself.

var story: SteppeStory


func run() -> void:
	await lab.open(SteppeStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as SteppeStory
	for tick: int in 60:
		if story.events._loss != null:
			break
		await lab.wait(0.1)
	story.set_physics_process(false)
	var at: Vector3 = story.clues.camera_at + Vector3(0.0, 0.3, 1.0)
	lab.stand(lab.own, at, story.clues.camera_at)
	lab.own.reset_physics_interpolation()
	await lab.wait(1.0)
	print("LAB own ", lab.own.global_position)
	story.phase = SteppeStory.Phase.SEARCH
	story.loss.skip_to_end()
	story._on_camera_taken(lab.own)
	var team: Array[Player] = [lab.own]
	story.circle.tick(0.1, team, false)
	print("LAB own ", lab.own.global_position, " raised ", lab.own.camera_strap.is_raised)
	await lab.wait(2.5)
	story.circle.browser.jump_to(CameraFiles.TEAM_PHOTO)
	await lab.wait(0.4)
	await lab.shot("0_before")
	story.circle.browser.is_viewing = false
	story.phase = SteppeStory.Phase.TAPE
	story.circle.play()
	await lab.wait(0.5)
	story._after_the_tape()
	print("LAB hit at %.2f" % lab.clock)
	await lab.wait(0.3)
	await lab.shot("1_one_more")
	await lab.wait(2.6)
	await lab.shot("2_still")
	await lab.wait(1.3)
	await lab.shot("3_nothing")
	await lab.wait(3.0)
	await lab.shot("4_after")
