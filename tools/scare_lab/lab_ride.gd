extends ScareLabPlace
## The two of the first road at night (docs/SCARES.md, section 8), on the road itself: a bicycle, the W key, and nothing started by hand.
## `friend`: the one who rides is somebody else, and one stands by the road. `left`: looks to the side the other rides on.

const SPEED: float = 4.6

var victim: Player
var bike: Vehicle
var post: Ambushes


func run() -> void:
	await lab.open(RiversideStory.LEVEL_INDEX)
	var story: RiversideStory = lab.level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	story.intro.end()
	lab.level.call(&"set_night", true)
	lab.level.call(&"cover", false, 0.0)
	story.phase = RiversideStory.Phase.FAR_RIDE
	story.talk.stop()
	story.phase_time = Ambushes.ROAD_IS_QUIET
	post = Ambushes.of(lab.level)
	post.only = GuessWho.ID if String(lab.words[0]) == "guess" else RidesBeside.ID
	post.struck.connect(func(id: String) -> void:
		lab.hit_at = lab.clock
		print("LAB hit at %.2f (%s)" % [lab.clock, id]))
	victim = lab.own
	bike = lab.level.find_child("Bike0", true, false) as Vehicle
	var from: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_FAR[0]) + Vector3.UP * 0.3
	bike.rotation.y = PathWalker.yaw_of(RiversideKit.to_world(RiversideStory.ROUTE_FAR[1]) - from)
	bike.return_to(from)
	if lab.has("friend"):
		victim = lab.friend(from + Vector3.RIGHT)
		lab.stand(lab.own, _along(30.0) + bike.global_basis.x * 2.6, from + Vector3.UP * 1.2)
	await lab.wait(0.5)
	if victim == lab.own:
		bike.seat(victim)
	await lab.wait(0.5)
	print("LAB drives %d, rides %s" % [bike.driver(), victim.vehicle])
	if victim == lab.own:
		Input.action_press(&"move_forward")
	var done: float = 0.0
	var gone: float = 0.0
	for tick: int in 1500:
		await lab.get_tree().physics_frame
		_ride(gone)
		gone += SPEED / Engine.physics_ticks_per_second
		if ScareDirector.has_been(post.only) and post.director.playing() == "":
			done += 1.0
		if done > 120.0:
			break
	Input.action_release(&"move_forward")
	print("LAB evening %s" % [ScareDirector.evening])


## A point of the road so many metres from its beginning.
func _along(metres: float) -> Vector3:
	var left: float = metres
	for index: int in RiversideStory.ROUTE_FAR.size() - 1:
		var from: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_FAR[index])
		var to: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_FAR[index + 1])
		if left <= from.distance_to(to):
			return from.move_toward(to, left)
		left -= from.distance_to(to)
	return RiversideKit.to_world(RiversideStory.PARKING)


func _ride(gone: float) -> void:
	if victim == lab.own:
		var done: float = bike.global_position.distance_to(_along(0.0))
		bike.rotation.y = rotate_toward(bike.rotation.y, PathWalker.yaw_of(_along(done + 5.0) - bike.global_position), 0.02)
		if lab.has("left") and post.director.playing() != "":
			victim.view_yaw_offset = move_toward(victim.view_yaw_offset, 0.85, 0.012)
		return
	# Nobody is at the other end: the bench puts them in the saddle itself, and keeps them there.
	bike.occupants[0] = victim.get_multiplayer_authority()
	victim.vehicle = bike
	bike.speed = SPEED
	bike.global_position = StruckMarks.ground(lab.level, _along(gone), 1.5, 3.0)
	bike.rotation.y = PathWalker.yaw_of(_along(gone + 2.0) - _along(gone))
	victim.global_transform = bike.seat_transform(0)
	lab.look(lab.own, bike.global_position + Vector3.UP * 1.3)
