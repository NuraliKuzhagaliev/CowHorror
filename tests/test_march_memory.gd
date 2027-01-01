extends GutTest
## "...Like in March." in the silence after the locusts answers what was said by the river. Whoever raced into the night has not
## heard it, and then he does not say it: also out of a save, and only for this evening.

const RIVER: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const STEPPE: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")

var _narrator: StoryNarrator


func before_each() -> void:
	MarchMemory.forget()
	_narrator = add_child_autofree(StoryNarrator.new()) as StoryNarrator


func after_all() -> void:
	MarchMemory.forget()


func _a_player(at: Vector3 = Vector3.ZERO) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.position = at
	add_child_autofree(player)
	return player


func _run(talk: Conversation, until: String = "") -> void:
	for step: int in 4000:
		if talk.is_over() or until != "" and _narrator.heard.has(until):
			return
		talk.tick(0.1, Vector3.ZERO)


func test_the_whole_talk_by_the_river_is_remembered() -> void:
	_a_player()
	var talk: Conversation = Conversation.new(_narrator)
	MarchMemory.listen(talk)
	talk.play(ChapterOneTalks.BREATHER, Vector3.ZERO)
	_run(talk)
	assert_true(MarchMemory.is_shared())


func test_a_line_that_the_night_broke_off_is_not() -> void:
	_a_player()
	var talk: Conversation = Conversation.new(_narrator)
	MarchMemory.listen(talk)
	talk.play(ChapterOneTalks.BREATHER, Vector3.ZERO)
	_run(talk, "MARCH_SUN_S")
	assert_has(_narrator.heard, "MARCH_SUN_S")
	talk.play(ChapterOneTalks.CUT_OFF, Vector3.ZERO)
	_run(talk)
	assert_false(MarchMemory.is_shared())


## The last word of the silence in the steppe, by what the save of this evening says.
func test_he_says_it_in_the_silence_only_when_they_spoke_of_it() -> void:
	for spoke: bool in [false, true]:
		var level: Node3D = STEPPE.instantiate() as Node3D
		add_child(level)
		await wait_seconds(0.4)
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = "1"
		player.position = level.get(&"spawn_point") as Vector3
		level.add_child(player)
		await wait_physics_frames(4)
		var story: SteppeStory = level.get(&"story") as SteppeStory
		story.set_physics_process(false)
		MarchMemory.restore(spoke)
		story._is_moo_heard = true
		story._is_moo_talked = true
		story.talk.stop()
		story.swarm.skip()
		story._silence = SteppeStory.QUIET_AFTER_SWARM
		story._talk_on_the_ride(0.0)
		for step: int in 400:
			story.talk.tick(0.1, story.friend.global_position)
		assert_has(story.narrator.heard, "SW_WOKE", "the silence is spoken of")
		assert_eq(story.narrator.heard.has("MARCH_AGAIN"), spoke)
		level.free()


func test_it_goes_through_a_save_of_both_levels() -> void:
	for scene: PackedScene in [RIVER, STEPPE]:
		var level: Node3D = add_child_autofree(scene.instantiate()) as Node3D
		await wait_seconds(0.4)
		var story: Node = level.get(&"story") as Node
		story.set_physics_process(false)
		MarchMemory.restore(true)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(story.call(&"get_state"))) as Dictionary
		MarchMemory.forget()
		story.call(&"set_state", saved)
		assert_true(MarchMemory.is_shared(), level.name)
		saved.erase("march")
		story.call(&"set_state", saved)
		assert_false(MarchMemory.is_shared(), "an older save knows nothing of it")


func test_a_broken_save_and_a_new_evening_know_nothing() -> void:
	for rubbish: Variant in [null, "true", 1, {}, NAN]:
		MarchMemory.restore(true)
		MarchMemory.restore(rubbish)
		assert_false(MarchMemory.is_shared(), str(rubbish))
	MarchMemory.restore(true)
	add_child_autofree(RIVER.instantiate())
	assert_false(MarchMemory.is_shared())
