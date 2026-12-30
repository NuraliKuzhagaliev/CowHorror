extends GutTest
## The group picture under the bridge (TeamPhoto) and the moment it is not what it was (SteppeStory._after_the_tape).

const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"


func before_each() -> void:
	ScareDirector.forget_the_evening()


func after_each() -> void:
	ScareDirector.forget_the_evening()


func test_everybody_who_is_there_is_in_it_and_one_more_only_then() -> void:
	for heroes: Array in [[2], [0, 3], [1, 0, 2], [0, 1, 2, 3], [3, 3, 9, -1, 2, 1]]:
		var team: Array[int] = []
		team.assign(heroes)
		var before: Image = TeamPhoto.picture(team, false).get_image()
		var after: Image = TeamPhoto.picture(team, true).get_image()
		assert_eq(before.get_size(), Vector2i(320, 240))
		var changed: Rect2i = Rect2i()
		for x: int in 320:
			for y: int in 240:
				if before.get_pixel(x, y) != after.get_pixel(x, y):
					changed = Rect2i(x, y, 1, 1) if changed.size == Vector2i.ZERO else changed.merge(Rect2i(x, y, 1, 1))
		assert_between(changed.size.y, 30, 115, "he, and nothing else")
		assert_between(changed.size.x, 10, 45)


func test_the_camera_goes_there_by_itself_and_the_state_travels() -> void:
	var browser: CameraBrowser = CameraBrowser.of(2)
	browser.guards_the_last = true
	assert_false(browser.jump_to("NO_SUCH_FILE"))
	assert_true(browser.jump_to(CameraFiles.TEAM_PHOTO))
	browser.has_one_more = true
	var other: CameraBrowser = CameraBrowser.of(2)
	other.restore(browser.state())
	assert_eq(other.current().id, CameraFiles.TEAM_PHOTO)
	assert_true(other.is_viewing and other.has_one_more)
	other.restore(PackedInt32Array([0, 0, 0, 0]))
	assert_true(other.has_one_more, "a state that is none changes nothing")


func _story_at_the_tape() -> SteppeStory:
	var level: Node3D = add_child_autofree(load(STEPPE).instantiate())
	var story: SteppeStory = level.get(&"story") as SteppeStory
	story.set_physics_process(false)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	level.add_child(player)
	player.global_position = story.clues.camera_at + Vector3(0.0, 0.3, 1.0)
	await wait_physics_frames(2)
	story.phase = SteppeStory.Phase.SEARCH
	story.loss.skip_to_end()
	story._on_camera_taken(player)
	story.phase = SteppeStory.Phase.TAPE
	story.circle.play()
	return story


func test_after_his_recording_once_and_then_the_story_goes_on() -> void:
	var story: SteppeStory = await _story_at_the_tape()
	story._after_the_tape()
	assert_true(story.circle.browser.has_one_more)
	assert_eq(story.phase, SteppeStory.Phase.TAPE)
	assert_true(story.circle.is_playing, "nobody leaves meanwhile")
	await wait_seconds(SteppeStory.PHOTO_SECONDS + 0.4)
	assert_false(story.circle.is_on())
	assert_eq(story.phase, SteppeStory.Phase.TAPE, "nothing comes")
	await wait_seconds(SteppeStory.NOTHING_SECONDS)
	assert_eq(story.phase, SteppeStory.Phase.PHONE)
	assert_false(story.circle.browser.has_one_more, "and later it is the picture it was")
	story.phase = SteppeStory.Phase.TAPE
	story._after_the_tape()
	assert_eq(story.phase, SteppeStory.Phase.PHONE, "never twice")


func test_a_checkpoint_in_the_middle_of_it_wins() -> void:
	var story: SteppeStory = await _story_at_the_tape()
	story._after_the_tape()
	await wait_seconds(0.5)
	story.circle.finish()
	story.phase = SteppeStory.Phase.SEARCH
	await wait_seconds(SteppeStory.PHOTO_SECONDS + SteppeStory.NOTHING_SECONDS)
	assert_eq(story.phase, SteppeStory.Phase.SEARCH)
	assert_false(story.tape_seen)


func test_without_the_camera_in_a_hand_there_is_no_picture() -> void:
	var story: SteppeStory = await _story_at_the_tape()
	story.circle.finish()
	story._after_the_tape()
	assert_eq(story.phase, SteppeStory.Phase.PHONE)
	assert_false(ScareDirector.has_been(SteppeStory.PHOTO))
