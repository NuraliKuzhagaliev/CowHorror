extends GutTest
## The light out in the steppe: it answers whoever blinks at it, each of them once, and counts them all by itself.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.1

var _light: FarLight
var _light_talk: LightTalk
var _talk: Conversation
var _narrator: StoryNarrator
var _team: Array[Player] = []


func before_each() -> void:
	LightTalk.forget()
	# The first evening, whatever a test before this one has watched to its end.
	if FileAccess.file_exists(EveningCount.TEST_PATH):
		DirAccess.remove_absolute(EveningCount.TEST_PATH)
	_narrator = StoryNarrator.new()
	add_child_autofree(_narrator)
	_talk = Conversation.new(_narrator)
	_light = FarLight.create(self, Vector3(0.0, 0.0, -900.0), 0.05)
	_light_talk = LightTalk.create(self, _light, _talk)
	_team = []
	for index: int in 2:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(index + 1)
		player.character = index
		add_child_autofree(player)
		player.set_physics_process(false)
		player.global_position = Vector3(index * 3.0, 0.0, 0.0)
		player.rotation.y = 0.0
		player.flashlight.is_on = false
		_team.append(player)
	# The second one is nobody's machine here: the hint would go there.
	_light_talk._is_hinted = true
	await wait_physics_frames(1)


func after_each() -> void:
	_light.free()
	_light_talk.free()
	LightTalk.forget()


func _run(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_light_talk.tick(_team, _team.size() + 1, STEP)
		_light._process(STEP)


func _blink(player: Player) -> void:
	for on: bool in [true, false]:
		player.flashlight.is_on = on
		_run(STEP * 2.0)


func test_it_answers_after_a_moment_of_nothing() -> void:
	_run(0.2)
	_blink(_team[0])
	_run(0.5)
	assert_false(_light.is_blinking(), "a second of nothing")
	_run(0.9)
	assert_true(_light.is_blinking())
	assert_eq(_light._blinks, LightTalk.ANSWERS)


func test_each_of_them_once() -> void:
	_run(0.2)
	_blink(_team[0])
	_run(3.5)
	assert_true(LightTalk._done.has(1))
	_blink(_team[0])
	_run(1.6)
	assert_false(_light.is_blinking(), "it has answered them")
	_blink(_team[1])
	_run(1.3)
	assert_true(_light.is_blinking(), "but not the other one")


func test_who_looks_away_or_only_switches_a_light_on_does_not_blink() -> void:
	_run(0.2)
	_team[0].rotation.y = PI
	await wait_physics_frames(3)
	await wait_process_frames(3)
	_blink(_team[0])
	_run(2.0)
	assert_true(LightTalk._done.is_empty(), "the other way")
	_team[1].flashlight.is_on = true
	_run(LightTalk.WITHIN + 0.5)
	_team[1].flashlight.is_on = false
	_run(2.0)
	assert_true(LightTalk._done.is_empty(), "on, and off much later")


func test_it_counts_them_and_him_even_when_nobody_blinks() -> void:
	_run(LightTalk.COUNTS_ANYWAY + 0.2)
	assert_true(_light.is_blinking())
	assert_eq(_light._blinks, 3, "two of them and Arman")
	assert_true(LightTalk.has_counted())
	_run(10.0)
	assert_false(_light.is_blinking())
	_talk.tick(STEP, Vector3.ZERO)
	assert_true(_narrator.heard.any(func(key: String) -> bool: return key.begins_with("FL_ONE_EACH")), str(_narrator.heard))
	_finish_talking()
	_run(LightTalk.ONE_TOO_MANY_AFTER + 4.0)
	_run(LightTalk.COUNTS_ANYWAY * 2.0)
	assert_false(_light.is_blinking(), "once an evening")


func test_then_once_more_and_nobody_says_a_word() -> void:
	_run(LightTalk.COUNTS_ANYWAY + 0.2)
	_run(10.0)
	_finish_talking()
	var heard: int = _narrator.heard.size()
	_run(LightTalk.WORDS["FL_HM"] + LightTalk.ONE_TOO_MANY_AFTER - 0.5)
	assert_false(_light.is_blinking(), "it is quiet first")
	_run(0.7)
	assert_eq(_light._blinks, 1, "one too many")
	_run(3.0)
	_finish_talking()
	assert_eq(_narrator.heard.size(), heard)
	_run(LightTalk.COUNTS_ANYWAY)
	assert_false(_light.is_blinking(), "only the once")


func test_it_does_not_begin_to_count_when_it_could_not_end() -> void:
	for step: int in roundi((LightTalk.COUNTS_ANYWAY + 1.0) / STEP):
		_light_talk.tick(_team, 3, STEP, 4.0)
	assert_false(LightTalk.has_counted(), "the picture changes before that")
	_run(STEP * 2.0)
	assert_true(LightTalk.has_counted(), "in the next one it does")


func test_the_one_too_many_is_not_taken_for_an_answer() -> void:
	_run(LightTalk.COUNTS_ANYWAY + 0.2)
	_run(10.0)
	_finish_talking()
	_run(LightTalk.ONE_TOO_MANY_AFTER - 0.8)
	_blink(_team[0])
	_run(LightTalk.ANSWERS_AFTER + 0.2)
	assert_eq(_light._blinks, LightTalk.ANSWERS, "whoever blinks now is answered first")
	_run(2.0)
	_finish_talking()
	_run(LightTalk.ONE_TOO_MANY_AFTER + 0.3)
	assert_eq(_light._blinks, 1)


func _finish_talking() -> void:
	for step: int in 400:
		if _talk.is_over():
			return
		_talk.tick(STEP, Vector3.ZERO)
	fail_test("they never stop talking")


func test_what_is_dark_when() -> void:
	assert_true(FarLight.is_dark(0.1, 2, FarLight.QUICK))
	assert_false(FarLight.is_dark(FarLight.QUICK.x + 0.05, 2, FarLight.QUICK))
	assert_true(FarLight.is_dark(FarLight.QUICK.x + FarLight.QUICK.y + 0.05, 2, FarLight.QUICK))
	assert_false(FarLight.is_dark(2.0 * (FarLight.QUICK.x + FarLight.QUICK.y) + 0.05, 2, FarLight.QUICK))


## Before the bus stop the fog takes it, behind the tree it shines through again, in the field the farm's own lights replace it.
func test_what_stands_before_it() -> void:
	assert_eq(FarLight.cover_at(-250.0, 0.0, 0.0), 0.0)
	assert_eq(FarLight.cover_at(RoadEvents.BUS_STOP_X, 0.0, 0.0), 1.0)
	assert_eq(FarLight.cover_at(180.0, 1.0, 0.0), 1.0)
	assert_lt(FarLight.cover_at(180.0, 1.0 - RoadFog.CLEAR_TAPE, 0.0), 0.4)
	assert_eq(FarLight.cover_at(230.0, 0.0, 1.0), 1.0)
