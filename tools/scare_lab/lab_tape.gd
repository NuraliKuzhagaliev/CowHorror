extends ScareLabPlace
## His last recording, filmed in a minute without the evening before it: the wave by the bikes, the repair, himself, the grass; then the
## tape as they watch it. Words: `four` (three more heroes by the bikes), `hero=0..3` (who is in it alone), `no_show` (the frames only).

var story: SteppeStory


func run() -> void:
	await lab.open(SteppeStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as SteppeStory
	for tick: int in 60:
		if story.events._loss != null:
			break
		await lab.wait(0.1)
	story.set_physics_process(false)
	story.fog.level = 1.0
	story.fog.cleared = RoadFog.THICK
	var at: Vector3 = (story.get(&"_marks") as Dictionary)["marker_bikes_parked"]
	var ride: Vehicle = Vehicle.of_peer(1, lab.get_tree())
	if ride != null:
		ride.dismount_to_walk(1)
		await lab.wait(0.5)
	lab.own.character = int(lab._value("hero", "0"))
	lab.stand(lab.own, at + Vector3(0.6, 0.2, 0.9), at + Vector3(4.0, 1.5, 6.0))
	if lab.has("four"):
		for index: int in 3:
			lab.friend(at + Vector3(-1.4 + index * 1.5, 0.1, 1.6 - 0.5 * index), index + 1, index + 2)
			lab.other.rotation.y = PI + 0.5 * (index - 1)
	var footage: ArmanFootage = story.footage
	# The wave: he stands on the slope and looks back.
	story.friend.dismount(Transform3D(Basis(Vector3.UP, PathWalker.yaw_of(lab.own.global_position - at - Vector3(4.0, 0.0, 6.5))), at + Vector3(4.0, -0.4, 6.5)))
	story.friend.film(true)
	story.loss.set_lamp(true)
	await lab.wait(2.0)
	footage.start(ArmanFootage.Part.RIDE)
	await lab.wait(1.0)
	lab.own.signals.wave()
	await lab.wait(3.0)
	footage.close(ArmanFootage.Part.RIDE)
	# The repair, from behind the tree.
	story.friend.place(story.hiding_place(), PathWalker.yaw_of(SteppeStory.TRUNK - story.hiding_place()))
	story.friend.stand_with(ArmanNpc.CLIP_AT_TREE)
	footage.start(ArmanFootage.Part.TREE)
	await lab.wait(4.2)
	footage.hold(ArmanFootage.Part.TREE)
	await lab.wait(1.5)
	story.loss.scream()
	while not story.loss.has_fallen():
		await lab.frames(1)
	footage.close(ArmanFootage.Part.TREE)
	footage.start(ArmanFootage.Part.TAKEN)
	await lab.wait(10.8)
	footage.close(ArmanFootage.Part.TAKEN)
	print("LAB counts ", footage.counts())
	for part: int in ArmanFootage.Part.size():
		for index: int in footage.counts()[part]:
			footage.image(part, index).save_png("%s/footage_%d_%02d.png" % [lab.out, part, index])
	if lab.has("no_show"):
		return
	lab.hit_at = lab.clock
	print("LAB hit at %.2f" % lab.clock)
	story._play_the_tape()
	await lab.wait(float(RoadScenes.layout(footage.counts())["total"]) + 1.0)
