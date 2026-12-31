extends ScareLabPlace
## One more on the bench of the bus stop.

var story: SteppeStory


func run() -> void:
	await lab.open(SteppeStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as SteppeStory
	for tick: int in 60:
		if story.events._loss != null:
			break
		await lab.wait(0.1)
	story.set_physics_process(false)
	var more: OneMore = story.events.one_more
	if lab.has("free"):
		await _alone(more)
		return
	# The riders stand by him in the black, as the story has them.
	story.friend.place(Vector3(RoadEvents.BUS_STOP_X, story.friend.position.y, 0.0), -PI / 2.0)
	story.lamps.set_dark([RoadLamps.BUS_STOP, 3, 4, 5, 6, 7, 8, 9, 10], true)
	var cast: PackedInt32Array = [0, 1, 2, 3] if lab.has("four") else [0]
	more.prepare(cast)
	var ground: float = RoadFriend.floor_height(lab.own.get_world_3d(), Vector3(-58.0, 6.0, 0.5), 4.0, 10.0)
	lab.stand(lab.own, Vector3(-58.0, ground + 0.05, 0.5), more.global_position + Vector3.UP * 0.4)
	await lab.wait(1.5)
	print("LAB bench ", more.global_transform, " own ", lab.own.global_position)
	await lab.shot("0_dark")
	more.flash(cast)
	await lab.wait(0.1)
	await lab.shot("1_flash")
	var eye: Vector3 = more.global_position + Vector3.UP * 1.2
	await lab.look_from("2_near", eye + more.global_basis.z * 4.5, more.global_position + Vector3.UP * 0.3, 60.0)
	await lab.look_from("3_side", eye + more.global_basis.z * 2.6 + more.global_basis.x * 3.6, more.global_position + Vector3.UP * 0.3, 60.0)
	await lab.wait(0.7)
	await lab.shot("4_dark")
	more.burn()
	await lab.wait(0.3)
	await lab.shot("5_wet")
	await lab.look_from("6_wet_near", eye + more.global_basis.z * 2.6, more.global_position, 60.0)


## Held for as long as one wants to look.
func _alone(more: OneMore) -> void:
	more.flash([0, 1, 2, 3])
	more._left = 100.0
	await lab.wait(0.5)
	var eye: Vector3 = more.global_position + Vector3.UP * 1.0
	for turn: int in 4:
		await lab.look_from("free_%d" % turn, eye + (more.global_basis.z * 3.4).rotated(Vector3.UP, (turn - 1.5) * 0.7), more.global_position + Vector3.UP * 0.25, 60.0)
