extends GutTest
## The bench of the bus stop (OneMore): once, for half a second, everybody who came and one more; then it is empty and wet.

const STEP: float = 0.1
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _peers: TwoPeers


func before_each() -> void:
	ScareDirector.forget_the_evening()


func after_each() -> void:
	ScareDirector.forget_the_evening()
	if is_instance_valid(_peers):
		await _peers.close()


# ---- in the story ------------------------------------------------------------------------------------------------------

func _story_in_the_dark(at: Vector3) -> SteppeStory:
	var level: Node3D = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	var story: SteppeStory = level.get(&"story") as SteppeStory
	story.set_physics_process(false)
	await wait_physics_frames(4)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = 3
	add_child_autofree(player)
	player.set_physics_process(false)
	player.global_position = at
	story.friend.place(Vector3(RoadEvents.BUS_STOP_X, 5.5, 0.0), -PI / 2.0)
	story.events.state = RoadEvents.State.DARK
	return story


func _run(story: SteppeStory, until: float) -> void:
	var team: Array[Player] = [get_child(get_child_count() - 1) as Player]
	while story.events.state == RoadEvents.State.DARK and story.events.clock < until:
		story.events.tick(STEP, team, true)


func test_it_comes_once_between_the_last_lamp_and_the_first_step() -> void:
	var story: SteppeStory = await _story_in_the_dark(Vector3(-58.0, 4.0, 0.0))
	var more: OneMore = story.events.one_more
	watch_signals(story.events)
	_run(story, RoadEvents.ONE_MORE.x - 0.05)
	assert_false(more.is_shown)
	assert_true(story.lamps.out.has(RoadLamps.BUS_STOP))
	_run(story, RoadEvents.ONE_MORE.y + STEP)
	assert_true(more.is_shown)
	assert_lt(RoadEvents.ONE_MORE.y + OneMore.SECONDS, RoadEvents.STEPS[0].x, "dark again before the first step")
	assert_gt(RoadEvents.ONE_MORE.x, RoadEvents.DYING[-1].y + RoadLamps.DIES_IN, "the last lamp has died before")
	assert_true(more._stranger.visible)
	assert_true(more._bodies.has_all([3, 4]) and more._bodies.size() == 2, "she who came, and Arman")
	assert_eq(more.wet, 3, "and one more")
	assert_false(story.lamps.out.has(RoadLamps.BUS_STOP))
	assert_eq(story.events._friend, story.friend)
	await wait_seconds(OneMore.SECONDS + 0.1)
	assert_false(more.is_shown)
	assert_true(more._bodies.is_empty())
	assert_true(story.lamps.out.has(RoadLamps.BUS_STOP), "dark again")
	_run(story, RoadEvents.BURNS_AGAIN_AT + STEP)
	assert_false(story.lamps.out.has(RoadLamps.BUS_STOP), "it burns, and nobody is there")
	assert_eq(more._stains.size(), 3 * 4, "dark, a gleam on it, and what has run down")
	more.flash([0])
	assert_false(more.is_shown, "once only")
	assert_signal_emit_count(story.events, "counted", 1)
	assert_eq(ScareDirector.rhythm.count(ScareRhythm.Kind.MEDIUM), 1, "and it counts as one of the evening")


func test_nobody_finds_himself_beside_him_on_the_bench() -> void:
	var story: SteppeStory = await _story_in_the_dark(Vector3(-52.0, 4.0, 11.5))
	_run(story, RoadEvents.LIGHTS_ON_AT)
	assert_false(story.events.one_more.is_shown)
	assert_eq(story.events.one_more.wet, 0)
	_run(story, INF)
	assert_eq(story.events.state, RoadEvents.State.GOING_OUT, "they ride on all the same")


func test_after_a_checkpoint_the_bench_is_wet_and_nothing_is_shown() -> void:
	var story: SteppeStory = await _story_in_the_dark(Vector3(-58.0, 4.0, 0.0))
	story.events.skip(false)
	assert_eq(story.events.one_more.wet, 3)
	assert_false(story.events.one_more.is_shown)


func test_the_places_do_not_meet_and_the_bench_holds_five_and_one() -> void:
	var places: PackedFloat32Array = OneMore.places(5)
	assert_eq(places.size(), 6)
	for index: int in range(1, 6):
		assert_gt(places[index] - places[index - 1], 0.5)
	assert_lt(places[5] - places[0], 3.4)


# ---- two peers ----------------------------------------------------------------------------------------------------------

func _build(side: SubViewport) -> OneMore:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	var bench: MeshInstance3D = MeshInstance3D.new()
	bench.name = OneMore.BENCH
	var board: BoxMesh = BoxMesh.new()
	board.size = Vector3(3.4, 0.04, 0.4)
	bench.mesh = board
	level.add_child(bench)
	var lamp: Node3D = Node3D.new()
	lamp.name = RoadLamps.BUS_STOP_LIGHT
	lamp.add_child(OmniLight3D.new())
	level.add_child(lamp)
	side.add_child(level)
	return OneMore.create(level, level, RoadLamps.create(level, level))


func test_the_guest_sees_the_same_and_who_comes_late_only_the_wet_bench() -> void:
	_peers = add_child_autofree(TwoPeers.new()) as TwoPeers
	await _peers.open()
	var here: OneMore = _build(_peers.host)
	var there: OneMore = _build(_peers.guest)
	there.flash([1])
	assert_false(there.is_shown, "a guest cannot call it")
	here.flash([0, 2])
	await wait_seconds(0.15)
	assert_true(there.is_shown)
	assert_eq(there._bodies.keys(), here._bodies.keys())
	assert_eq(there.wet, 4)
	await wait_seconds(OneMore.SECONDS)
	assert_false(there.is_shown)
	var late: Array[OneMore] = []
	await _peers.join_late(func(side: SubViewport) -> void: late.append(_build(side)))
	here.send_state(_peers.id_of(_peers.late))
	await wait_seconds(0.2)
	assert_eq(late[0].wet, 4)
	assert_false(late[0].is_shown)
