extends GutTest
## They knock at the shut door of the toilet: he knocks back to each of them once, says that it is occupied, and then says nothing
## any more; the door stays shut until he bursts out of it (test_riverside_resume). Nobody has to knock.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.05

var _level: Node3D
var _door: Door
var _knock: ToiletKnock
var _talk: Conversation
var _narrator: StoryNarrator
var _team: Array[Player] = []
var _heard: Array[String] = []
var _inside: Vector3


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.story as Node).set_physics_process(false)
	_door = _level.get_node(RiversideStory.DOOR_PATH) as Door
	_inside = RiversideKit.to_world(RiversideStory.WAY_IN[RiversideStory.WAY_IN.size() - 1])
	for index: int in 2:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(index + 1)
		player.character = index
		add_child(player)
		player.set_physics_process(false)
		player.global_position = RiversideKit.to_world(RiversideStory.WAY_IN[3])
		_team.append(player)
	await wait_physics_frames(3)


func after_all() -> void:
	for player: Player in _team:
		player.free()
	_level.free()


func before_each() -> void:
	_narrator = StoryNarrator.new()
	add_child_autofree(_narrator)
	_talk = Conversation.new(_narrator)
	_knock = ToiletKnock.create(self, _door, _level.story.friend, _talk)
	_door.lock(false)
	_door.swing(true, _inside, 0.0)
	_knock.begin()


func after_each() -> void:
	_knock.end()
	_door.halt()
	_knock.free()


func _run(seconds: float) -> bool:
	var done: bool = false
	for step: int in roundi(seconds / STEP):
		_talk.tick(STEP, Vector3.ZERO)
		done = _knock.tick(STEP)
	return done


func _use() -> Interactable:
	return _door.find_child("Interactable", true, false) as Interactable


func _says() -> int:
	return _narrator.heard.count("WC_OCCUPIED")


func test_the_door_is_shut_and_one_can_only_knock() -> void:
	assert_false(_door.is_open)
	assert_true(_door.is_locked)
	assert_eq(_use().prompt_key, ToiletKnock.PROMPT)
	assert_ne(tr(ToiletKnock.PROMPT), ToiletKnock.PROMPT)
	watch_signals(_team[0])
	_door._on_interacted(_team[0])
	assert_signal_not_emitted(_team[0], "message_requested", "no word about a lock")
	assert_eq(_knock._answered.size(), 1)


func test_a_knock_back_then_occupied_then_nothing_and_it_stays_shut() -> void:
	_knock.host_knock(_team[0])
	assert_true(_knock._next.is_valid(), "he will knock back")
	_run(ToiletKnock.BACK_AFTER + 0.1)
	assert_eq(_says(), 0)
	_knock.host_knock(_team[0])
	_run(ToiletKnock.SAYS_AFTER + 0.2)
	assert_eq(_says(), 1)
	_knock.host_knock(_team[0])
	assert_eq(_knock.stage, ToiletKnock.Stage.SHUT, "not in the middle of his word")
	_run(2.6)
	_knock.host_knock(_team[0])
	assert_eq(_knock.stage, ToiletKnock.Stage.SILENT)
	_run(ToiletKnock.SILENCE - 0.2)
	_knock.host_knock(_team[0])
	assert_eq(_knock.stage, ToiletKnock.Stage.SILENT, "they may go on knocking")
	assert_false(_door.is_open, "it is quiet first")
	assert_true(_run(0.4))
	assert_eq(_knock.stage, ToiletKnock.Stage.TAKEN)
	assert_eq(_use().prompt_key, ToiletKnock.PROMPT, "they may still knock")
	var shut: float = _door._closed_angle
	_run(ToiletKnock.APART + 0.1)
	_knock.host_knock(_team[0])
	_run(3.0)
	assert_false(_door.is_open or _door.is_ajar)
	assert_true(_door.is_locked)
	# He shut it behind him a moment ago: nothing swings it again.
	await wait_seconds(1.0)
	assert_almost_eq(_door.rotation.y, shut, 0.0001, "shut to the frame")
	assert_eq(_says(), 1, "and nobody answers")
	_knock.end()
	assert_eq(_use().prompt_key, "PROMPT_CLOSE" if _door.is_wide() else "PROMPT_OPEN")


func test_each_of_them_gets_an_answer_once() -> void:
	_knock.host_knock(_team[0])
	_run(ToiletKnock.BACK_AFTER + 0.1)
	_knock.host_knock(_team[1])
	_run(ToiletKnock.BACK_AFTER + 0.1)
	assert_eq(_says(), 0, "the other one has not been answered yet")
	assert_eq(_knock._answered.size(), 2)
	_knock.host_knock(_team[1])
	_run(ToiletKnock.SAYS_AFTER + 0.2)
	assert_eq(_says(), 1)


func test_whoever_does_not_knock_waits_no_longer_than_this() -> void:
	assert_false(_run(ToiletKnock.NOBODY_FOR - 0.2))
	assert_true(_run(0.4 + ToiletKnock.SILENCE))


func test_nobody_can_keep_him_in_there() -> void:
	var step: int = 0
	while _knock.stage == ToiletKnock.Stage.SHUT and step < 400:
		step += 1
		_knock._answered.clear()
		_knock.host_knock(_team[step % 2])
		_run(STEP)
	assert_lt(step * STEP, ToiletKnock.AT_MOST + 0.2)
