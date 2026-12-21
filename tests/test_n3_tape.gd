extends N3TestBase
## The police TV of the post is the real `TapeScreen` (work package B): the camera in the hands, a hold on E, the clips
## play, `shown(uids)` follows and the story reads the score of what was shown.

const CAMCORDER: ItemData = preload("res://game/items/data/camcorder.tres")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const HOLD_MARGIN: float = 0.6

var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	super()


func _tv() -> TapeScreen:
	return _level.get_node(^"PoliceTV") as TapeScreen


## The team is at the post: tank full, a driver, the story reached POST.
func _to_post() -> void:
	_uaz().fuel.litres = 10.0
	_tick_story(1.0)
	_uaz().occupants[0] = _player.get_multiplayer_authority()
	_tick_story(0.5)
	await _teleport(N3Post.at(-8.0, 1.6, 0.3))
	_tick_story(0.5)


func _camcorder() -> WorldItem:
	var camcorder: WorldItem = ITEM.instantiate() as WorldItem
	camcorder.name = "TvCamcorder"
	camcorder.data = CAMCORDER
	_level.add_child(camcorder)
	_player.inventory.pick_up(camcorder)
	# Picked up into the backpack; the TV wants it in the hand.
	_player.inventory.ask_take_out(camcorder)
	return camcorder


func _hold_on_the_tv() -> void:
	var use: Interactable = _tv().get_node(^"Interactable") as Interactable
	use.set_holding(_player, true)
	await _sim_seconds(TapeScreen.CONNECT_SECONDS + HOLD_MARGIN)
	use.set_holding(_player, false)


func test_the_tv_is_a_police_screen_with_its_own_hold() -> void:
	await _start(1)
	assert_eq(_tv().mode, TapeScreen.Mode.POLICE_TV)
	assert_not_null(_tv().get_node_or_null(^"Interactable"), "the screen builds the hold itself")


func test_without_the_camera_the_tv_refuses_and_nothing_is_shown() -> void:
	await _start(1)
	await _to_post()
	_tape.add_scripted_clip(Filmable.Category.ZORKA_ATTACK, 88, [] as Array[Image])
	await _hold_on_the_tv()
	assert_true(_messages.has(TapeScreen.MSG_NEED_CAMERA))
	assert_false(_story().was_shown)


func test_a_strong_clip_played_on_the_tv_makes_the_police_believe() -> void:
	await _start(1)
	await _to_post()
	_tape.add_scripted_clip(Filmable.Category.ZORKA_ATTACK, 88, [] as Array[Image])
	_camcorder()
	CutscenePlayer.enabled = false
	await _hold_on_the_tv()
	assert_true(_story().was_shown, "shown(uids) reached the story")
	assert_gte(_story().shown_score, int(TapeVerdict.POLICE_BELIEVE))
	_tick_story(N3Story.VERDICT_SECONDS + 0.5)
	assert_eq(_story().verdict, N3Rules.Verdict.BELIEVE)


func test_a_weak_clip_played_on_the_tv_leaves_the_police_sceptical() -> void:
	await _start(1)
	await _to_post()
	_tape.add_scripted_clip(Filmable.Category.ZORKA, 10, [] as Array[Image])
	_camcorder()
	CutscenePlayer.enabled = false
	await _hold_on_the_tv()
	assert_true(_story().was_shown)
	assert_lt(_story().shown_score, int(TapeVerdict.POLICE_BELIEVE))
	_tick_story(N3Story.VERDICT_SECONDS + 0.5)
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL)


func test_an_empty_tape_shows_nothing() -> void:
	await _start(1)
	await _to_post()
	_camcorder()
	await _hold_on_the_tv()
	assert_true(_messages.has(TapeScreen.MSG_EMPTY_TAPE))
	assert_false(_story().was_shown)


func test_with_the_scene_on_the_story_hears_nothing_until_the_playback_ends() -> void:
	await _start(1)
	await _to_post()
	_tape.add_scripted_clip(Filmable.Category.ZORKA_ATTACK, 88, [] as Array[Image])
	_camcorder()
	CutscenePlayer.enabled = true
	await _hold_on_the_tv()
	assert_true(_tv().is_busy(), "the playback runs as a cutscene")
	assert_false(_story().was_shown, "not shown before the scene ends")
	var done: bool = await _until(func() -> bool: return _story().was_shown, 40.0)
	assert_true(done, "shown(uids) after the scene")
	assert_false(_tv().is_busy())
