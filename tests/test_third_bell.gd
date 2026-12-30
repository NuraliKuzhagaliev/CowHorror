extends GutTest
## The third bell (ThirdBell): only after Arman has answered somebody who rang by themselves, twice in an evening, the second
## time nearer; never before the locusts are over, and he does not ring first any more.

var _peers: TwoPeers


func before_each() -> void:
	ScareDirector.forget_the_evening()


func after_each() -> void:
	ScareDirector.forget_the_evening()
	if is_instance_valid(_peers):
		await _peers.close()


func _build(side: Node, peers: Array[int]) -> ThirdBell:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	side.add_child(level)
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	level.add_child(friend)
	var third: ThirdBell = ThirdBell.create(level, ArmanBell.create(level, friend), friend)
	for peer: int in peers:
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = str(peer)
		level.add_child(player)
		player.set_physics_process(false)
		player.global_position = Vector3(100.0 + peer % 7, 0.0, 0.0)
	return third


func _sounds(third: ThirdBell) -> Array[AudioStreamPlayer3D]:
	var found: Array[AudioStreamPlayer3D] = []
	for child: Node in ScareKit.of(third.get_parent()).get_children():
		if str(child.get_meta(ScareKit.SOUND, "")).begins_with("bell_behind"):
			found.append(child as AudioStreamPlayer3D)
	return found


func _alone() -> ThirdBell:
	return _build(add_child_autofree(Node3D.new()), [1])


func test_two_seconds_after_his_answer_from_behind_and_the_second_time_nearer() -> void:
	var third: ThirdBell = _alone()
	assert_eq(ThirdBell.hurry(), 1.0)
	var fell_behind: Array[float] = []
	for time: int in 2:
		third._bell.answered.emit(1)
		await wait_seconds(ThirdBell.AFTER - 0.3)
		assert_eq(_sounds(third).size(), time, "not yet")
		await wait_seconds(0.5)
		assert_eq(_sounds(third).size(), time + 1)
		fell_behind.append(101.0 - _sounds(third)[time].global_position.x)
	assert_almost_eq(fell_behind[0], ThirdBell.BEHIND[0], 1.0)
	assert_almost_eq(fell_behind[1], ThirdBell.BEHIND[1], 1.0)
	assert_gt(ThirdBell.hurry(), 1.0, "he rides faster")
	assert_eq(third._friend.body.face, ArmanNpc.Face.AFRAID)
	third._bell.answered.emit(1)
	await wait_seconds(ThirdBell.AFTER + 0.3)
	assert_eq(ThirdBell.heard(), 2)
	assert_lt(_sounds(third).size(), 2, "no third time, and the first has died away")


func test_never_when_the_story_says_no_and_not_when_it_says_no_meanwhile() -> void:
	var third: ThirdBell = _alone()
	var may: Array[bool] = [false]
	third.may_come = func() -> bool: return may[0]
	third._bell.answered.emit(1)
	await wait_seconds(ThirdBell.AFTER + 0.3)
	may[0] = true
	third._bell.answered.emit(1)
	await wait_seconds(0.4)
	may[0] = false
	await wait_seconds(ThirdBell.AFTER)
	assert_eq(_sounds(third).size(), 0)
	assert_eq(ThirdBell.heard(), 0)


func test_his_own_ring_calls_nothing_and_afterwards_he_never_rings_first() -> void:
	var third: ThirdBell = _alone()
	watch_signals(third._bell)
	third._bell.call_them()
	await wait_seconds(ThirdBell.AFTER + 0.3)
	assert_signal_not_emitted(third._bell, "answered")
	assert_eq(_sounds(third).size(), 0)
	third._bell.answered.emit(1)
	await wait_seconds(ThirdBell.AFTER + 0.3)
	assert_false(third._bell.calls_first)


func test_a_saved_evening_knows_that_it_has_been() -> void:
	var level: Node3D = add_child_autofree(Node3D.new())
	var director: ScareDirector = ScareDirector.create(level, null)
	ScareDirector.tell(level, "bell_behind_far", ScareRhythm.Kind.ODD)
	var state: Dictionary = director.get_state()
	ScareDirector.forget_the_evening()
	assert_eq(ThirdBell.heard(), 0)
	director.set_state(state)
	assert_eq(ThirdBell.heard(), 1)
	director.set_state({"evening": ["rubbish", 4, "bell_behind_far"]})
	assert_eq(ThirdBell.heard(), 1)
	assert_false(ScareDirector.has_been("rubbish"))


## Only after the locusts, and only while they are under way.
func test_the_story_lets_it_come_only_on_the_ride_after_the_locusts() -> void:
	var level: Node3D = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	var story: SteppeStory = level.get(&"story") as SteppeStory
	story.set_physics_process(false)
	await wait_physics_frames(4)
	story.phase = SteppeStory.Phase.RIDE
	story.friend.is_moving = true
	story.friend.speed = 4.0
	assert_false(story.is_followed(), "the locusts are still to come")
	story.swarm.skip()
	assert_true(story.is_followed())
	story.events.state = RoadEvents.State.DARK
	assert_false(story.is_followed(), "not in the black at the bus stop")
	story.events.state = RoadEvents.State.PAST
	assert_true(story.is_followed())
	story.phase = SteppeStory.Phase.STOP
	assert_false(story.is_followed())


func test_the_guest_hears_it_from_the_same_place() -> void:
	_peers = add_child_autofree(TwoPeers.new()) as TwoPeers
	await _peers.open()
	var both: Array[int] = [1, _peers.id_of(_peers.guest)]
	var here: ThirdBell = _build(_peers.host, both)
	var there: ThirdBell = _build(_peers.guest, both)
	there._on_answered(1)
	here._bell.answered.emit(both[1])
	await wait_seconds(ThirdBell.AFTER + 0.4)
	assert_eq(_sounds(there).size(), 1)
	assert_almost_eq(_sounds(there)[0].global_position, _sounds(here)[0].global_position, Vector3.ONE * 0.01)
