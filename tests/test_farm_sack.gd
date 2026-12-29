extends GutTest
## What the man with the sack carried (`FarmSack`), what is left of it, who is told about it, and Arman seen for the first
## time (`ArmanRemains`).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _sack: FarmSack
var _story: FarmsteadStory
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = Vector3(60.0, 0.3, -20.0)
	await wait_physics_frames(4)
	_sack = _level.sack
	_story = _level.story
	_story.set_physics_process(false)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _join(peer: int, character: int) -> void:
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = str(peer)
	friend.character = character
	friend.set_multiplayer_authority(peer)
	add_child_autofree(friend)
	friend.global_position = Vector3(60.0 + peer, 0.3, -20.0)
	await wait_physics_frames(2)


func _friend(peer: int) -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer:
			return player
	return null


## Says everything that is to be said, without the seconds of it.
func _hear_out() -> Array[String]:
	var team: Array[Player] = Graybox.players(get_tree())
	for step: int in 200:
		if _story._talk.is_over():
			break
		_story._talk.tick(1.0, team[0].global_position)
	return _story.narrator.heard


func test_delivered_it_lies_in_the_barn_and_he_is_the_farmer_again() -> void:
	assert_false(_sack.visible, "nothing lies there before he has come")
	_story._enter(FarmsteadStory.Phase.MEETING)
	_level.walk.play()
	_level.walk._walked = SackWalk.length()
	await wait_seconds(SackWalk.LAY_SECONDS + 0.2)
	assert_true(_sack.is_laid, "on the ground while he still bends over it")
	assert_true(_level.walk.is_playing)
	assert_false(_level.walk._sack.visible, "not twice")
	await wait_seconds(SackWalk.RISE_SECONDS + 0.2)
	assert_eq(_story.phase, FarmsteadStory.Phase.SEARCH)
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.01)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for end: float in [-FarmSack.HALF.x, FarmSack.HALF.x]:
		var from: Vector3 = _sack.global_position + Vector3.UP * 0.4
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + _sack.global_basis.x * end * 1.2, 1)
		assert_true(space.intersect_ray(ray).is_empty(), "room for it")


func test_dropped_it_lies_where_he_was() -> void:
	_story._enter(FarmsteadStory.Phase.MEETING)
	_level.walk.play()
	_level.walk._walked = 45.0
	await wait_physics_frames(3)
	var at: Vector3 = _level.walk.global_position
	_player.global_position = at + Vector3(0.0, 0.2, 3.0)
	_story.tick(0.1)
	assert_eq(_story.phase, FarmsteadStory.Phase.SEARCH)
	assert_true(_sack.is_laid)
	assert_lt(_sack.global_position.distance_to(at), 1.6)
	assert_almost_eq(_sack.global_position.y, 0.0, 0.25, "on the ground")


func test_a_mug_for_each_of_them_and_the_last_one_for_arman() -> void:
	_sack.lay(FarmSack.PLACE, 0.0)
	assert_eq(_sack.names, [PlayerRegistry.CHARACTERS[_player.character], FarmSack.ARMAN] as Array[String], "alone: two")
	_sack.is_laid = false
	for friend: Array in [[2, 1], [3, 2], [4, 3]]:
		await _join(friend[0], friend[1])
	_sack.lay(FarmSack.PLACE, 0.0)
	assert_eq(_sack.names.size(), 5)
	assert_eq(_sack.names[-1], FarmSack.ARMAN)
	assert_eq(_sack.find_children("Mug*", "Node3D", true, false).size(), 0, "tied, it shows nothing")
	_sack._apply_empty()
	assert_eq(_sack.find_children("Mug*", "Node3D", true, false).size(), 5)


## The knots do not open, and nobody finds out while they look; as soon as they do not, only the cloth is left.
func test_it_is_empty_as_soon_as_nobody_looks() -> void:
	_sack.lay(Vector3(60.0, 0.02, -30.0), 0.0)
	_player.global_position = Vector3(60.0, 0.1, -27.0)
	_look(_sack.global_position)
	await wait_physics_frames(3)
	var use: Interactable = _sack.get_node(^"Interactable") as Interactable
	assert_eq(use.kind, Interactable.Kind.TAP)
	watch_signals(_player)
	watch_signals(_sack)
	use.interact(_player)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["FST_SACK_TIED"])
	assert_signal_not_emitted(_sack, "read")
	for step: int in 60:
		_sack._physics_process(FarmSack.LOOK_EVERY)
	assert_false(_sack.is_empty, "half a minute beside it")
	_player.global_position = Vector3(60.0, 0.1, -10.0)
	await wait_physics_frames(2)
	for step: int in 60:
		_sack._physics_process(FarmSack.LOOK_EVERY)
	assert_false(_sack.is_empty, "from further off, their eyes on it")
	_player.rotation.y += PI
	await wait_physics_frames(2)
	for step: int in ceili(FarmSack.EMPTY_AFTER / FarmSack.LOOK_EVERY) - 1:
		_sack._physics_process(FarmSack.LOOK_EVERY)
	assert_false(_sack.is_empty)
	_sack._physics_process(FarmSack.LOOK_EVERY)
	assert_true(_sack.is_empty)
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.01, "in the barn, wherever it fell")


func test_the_names_are_read_once_and_stay_through_a_checkpoint() -> void:
	_sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	_sack._apply_empty()
	_player.global_position = _sack.global_position + _sack.global_basis.z * 0.9 + Vector3.UP * 0.1
	await wait_physics_frames(3)
	var use: Interactable = _sack.get_node(^"Interactable") as Interactable
	assert_eq(use.prompt_key, "FST_PROMPT_MUGS")
	watch_signals(_sack)
	watch_signals(_player)
	use.interact(_player)
	assert_signal_emit_count(_sack, "read", 1)
	use.interact(_player)
	assert_signal_emit_count(_sack, "read", 1)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["FST_SACK_MARKS"])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_sack.get_state())) as Dictionary
	_sack.set_state({})
	assert_false(_sack.visible, "a checkpoint before it")
	assert_eq(_sack.collision_layer, 0)
	assert_null(_sack.get_node_or_null(^"LeftBehind"))
	_sack.set_state(saved)
	assert_true(_sack.is_empty and _sack.is_read and _sack.visible)
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.01)
	assert_eq(_sack.names.size(), 2)
	assert_not_null(_sack.get_node_or_null(^"LeftBehind"))
	_sack.set_state({"laid": true, "open": true, "at": [1.0, 0.0, 1.0], "names": ["CHAR_TIMUR"]})
	assert_true(_sack.is_empty, "untied in an older save")
	_sack.set_state({"laid": true, "open": false, "at": [1.0, 0.0, 1.0], "names": ["CHAR_TIMUR"]})
	assert_false(_sack.is_empty)


## A save is a file: nonsense in it lays the sack in its place and writes no strange names on the mugs.
func test_nonsense_in_a_save_does_no_harm() -> void:
	_sack.set_state({"laid": true, "at": [INF, "x", 0.0], "yaw": NAN, "names": ["CHAR_TIMUR", 7, "<b>", "CHAR_TIMUR", FarmSack.ARMAN]})
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.001)
	assert_almost_eq(_sack.rotation.y, FarmSack.PLACE_YAW, 0.001)
	assert_eq(_sack.names, ["CHAR_TIMUR", FarmSack.ARMAN] as Array[String])
	_sack.set_state({"laid": true, "at": 5, "yaw": [], "names": "all"})
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.001)
	assert_eq(_sack.names.size(), 0)


func test_whoever_has_not_seen_arman_hopes() -> void:
	_sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	_story._on_sack_read(_player)
	var heard: Array[String] = await _hear_out()
	assert_true(_story._talk.is_over())
	assert_has(heard, "FST_SACK_1_S")
	assert_has(heard, "FST_SACK_4")
	assert_eq(heard[-1], "FST_SACK_HOPE")
	assert_eq(SpeechVoice.mood_of("FST_SACK_HOPE"), SpeechVoice.Mood.PANIC)


func test_four_of_them_say_it_when_he_is_dead() -> void:
	for friend: Array in [[2, 1], [3, 2], [4, 3]]:
		await _join(friend[0], friend[1])
	_story.body_found = true
	_story._on_sack_read(_player)
	var heard: Array[String] = await _hear_out()
	assert_eq(heard, ["FST_SACK_1_G", "FST_SACK_2", "FST_SACK_3", "FST_SACK_4", "FST_SACK_5_G"] as Array[String])
	assert_eq(SpeechVoice.mood_of("FST_SACK_5_G"), SpeechVoice.Mood.WHISPER)


func test_every_word_of_the_farm_is_there_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	var words: Dictionary[String, String] = {}
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for table: Array in [FarmTalks.YARD, FarmTalks.DOWN, FarmTalks.CLINK, FarmTalks.SACK, FarmTalks.SACK_HOPE, FarmTalks.SACK_LATE,
				FarmTalks.ARMAN_SEEN, FarmTalks.ARMAN_CARRIED]:
			for beat: Array in table:
				for solo: bool in [true, false]:
					for character: int in 4:
						assert_ne(DialogueDirector.resolve(str(beat[1]), character, solo), "", "%s %s" % [locale, beat[1]])
		for key: String in FarmSack.TIED + FarmSack.AGAIN + ArmanRemains.AGAIN + (["FST_PROMPT_SACK", "FST_PROMPT_MUGS"] as Array[String]):
			assert_ne(tr(key), key, "%s %s" % [locale, key])
			assert_ne(words.get(key, ""), tr(key), "%s is translated" % key)
			words[key] = tr(key)
	TranslationServer.set_locale(before)


# ---- Arman -----------------------------------------------------------------------------------------------------------

func _look(at: Vector3) -> void:
	var to: Vector3 = at - (_player.global_position + Vector3.UP * 1.6)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func test_arman_is_seen_once_by_whoever_wakes_and_not_from_above() -> void:
	var arman: ArmanRemains = _level.arman
	var chest: Vector3 = arman.body.bone_position(&"chest")
	watch_signals(arman)
	# In the slaughterhouse, right over him.
	_player.global_position = Vector3(chest.x, 0.3, chest.z - 1.0)
	_look(chest)
	await wait_seconds(0.6)
	assert_signal_not_emitted(arman, "seen")
	# In a cage, asleep.
	_player.global_position = Vector3(83.6, -2.85, -96.8)
	_player.is_asleep = true
	_look(chest)
	await wait_seconds(0.6)
	assert_signal_not_emitted(arman, "seen")
	_player.is_asleep = false
	arman.may_be_seen = func() -> bool: return false
	await wait_seconds(0.6)
	assert_signal_not_emitted(arman, "seen", "the farmer still stands at the bars")
	arman.may_be_seen = func() -> bool: return true
	_sack.lay(FarmSack.PLACE, 0.0)
	await wait_seconds(0.6)
	assert_signal_emit_count(arman, "seen", 1)
	assert_not_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "the night stands still")
	await wait_seconds(0.6)
	assert_signal_emit_count(arman, "seen", 1)
	var heard: Array[String] = await _hear_out()
	assert_has(heard, "FST_ARMAN_SEE")
	assert_has(heard, "FST_ARMAN_CARRIED_S", "now they know whom he carried")


func test_the_eyes_of_whoever_looks_past_him_are_drawn_to_him() -> void:
	var arman: ArmanRemains = _level.arman
	arman.may_be_seen = Callable()
	watch_signals(arman)
	_player.global_position = Vector3(83.6, -2.85, -96.8)
	_look(Vector3(83.6, -2.0, -99.0))
	await wait_seconds(ArmanRemains.DRAWN_AFTER - 0.6)
	assert_signal_not_emitted(arman, "seen")
	await wait_seconds(1.8)
	assert_signal_emit_count(arman, "seen", 1)
	assert_true(arman._looks_at_him(_player), "his eyes are on him")


## While a friend sees him, whoever sleeps still, or has the pillar of the fourth cage between, has nothing to look at. On
## their way out they have the moment too.
func test_whoever_could_not_see_him_has_the_moment_on_the_way_out() -> void:
	var arman: ArmanRemains = _level.arman
	watch_signals(arman)
	var cage: int = FarmCages.COUNT + FarmCages.BASEMENT_COUNT - 1
	_player.put_down(_level.cages.bed(cage), PI)
	_player.set_physics_process(false)
	_player.is_asleep = true
	await wait_physics_frames(3)
	await _join(7, 3)
	arman._be_seen_by(_friend(7), true)
	await wait_seconds(0.6)
	assert_does_not_have(arman.had(), _player.character)
	assert_false(arman._gaze.is_on(), "nobody stares at a pillar")
	assert_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL))
	# The checkpoint is loaded before they are out: as a file has it, and into a level built anew.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_story.get_state())) as Dictionary
	saved["phase"] = float(FarmsteadStory.Phase.KEY)
	arman.restore(false, null)
	_story.set_state(saved)
	assert_does_not_have(arman.had(), _player.character, "it still waits for them")
	_player.is_asleep = false
	_player.global_position = arman.global_position + Vector3(0.0, 0.15, -2.5)
	_look(arman.global_position + Vector3(4.0, 1.5, -2.5))
	await wait_seconds(1.4)
	assert_has(arman.had(), _player.character)
	assert_true(arman._looks_at_him(_player), "the eyes are drawn to him now")
	assert_not_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "and the night stands still")


## Up in the yard when the first one sees him (or not in the game yet): it is before them when they come down. Once.
func test_whoever_was_far_away_has_the_moment_too_and_only_once() -> void:
	var arman: ArmanRemains = _level.arman
	await _join(7, 3)
	arman._be_seen_by(_friend(7), true)
	await wait_seconds(0.4)
	assert_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "nothing up there")
	_player.set_physics_process(false)
	_player.global_position = arman.global_position + Vector3(0.0, 0.15, -2.5)
	await wait_seconds(0.6)
	assert_not_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "the night stands still for them")
	arman._still.free()
	await wait_seconds(0.6)
	assert_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "once")


## They die after it and get up at the point from before it: that point knows by then that they have had it. An older
## point of the run does not: whoever goes back there by choice has everything before them again.
func test_the_last_checkpoint_does_not_give_the_moment_again() -> void:
	var points: CheckpointService = add_child_autofree(CheckpointService.new()) as CheckpointService
	var path: String = str(_level.get_path_to(_story))
	points.last = {"world": {path: _story.get_state()}}
	points.history.add(points.last)
	var arman: ArmanRemains = _level.arman
	_player.set_physics_process(false)
	_player.global_position = arman.global_position + Vector3(0.0, 0.15, -2.5)
	_look(arman.global_position + Vector3.UP)
	await wait_until(func() -> bool: return is_instance_valid(arman._still), 5.0)
	var kept: Dictionary = (points.last["world"] as Dictionary)[path]
	assert_eq(kept["arman_had"], [_player.character] as Array[int])
	assert_eq(((points.history.saves[0]["world"] as Dictionary)[path] as Dictionary)["arman_had"], [] as Array[int])
	arman._still.free()
	kept = JSON.parse_string(JSON.stringify(kept)) as Dictionary
	kept["phase"] = float(FarmsteadStory.Phase.KEY)
	_story.set_state(kept)
	assert_false(arman.was_seen)
	_player.global_position = arman.global_position + Vector3(0.0, 0.15, -2.5)
	_look(arman.global_position + Vector3.UP)
	await wait_seconds(0.8)
	assert_true(arman.was_seen, "the story goes on from there")
	assert_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "but it does not stand still twice")
	SaveData.remove(SaveData.PATH)


## The lamp beside him is a broken one: it burns steadily while they look, then flickers as before.
func test_he_is_never_shown_in_the_dark() -> void:
	var arman: ArmanRemains = _level.arman
	var lamp: LampFlicker = null
	for node: Node in _level.find_children("*", "Light3D", true, false):
		if node is LampFlicker and (node as LampFlicker).global_position.distance_to(arman.global_position) < 5.0:
			lamp = node as LampFlicker
	assert_not_null(lamp, "there is one")
	if lamp == null:
		return
	lamp.on_chance = 0.0
	await wait_seconds(2.2)
	assert_eq(lamp.light_energy, 0.0)
	arman._stand_still(false)
	var darkest: float = INF
	for look: int in 25:
		await wait_seconds(0.1)
		darkest = minf(darkest, lamp.light_energy)
	assert_almost_eq(darkest, lamp.full(), 0.001)
	await wait_seconds(ArmanRemains.STILL_SECONDS)
	assert_eq(lamp.light_energy, 0.0, "it is broken again")


## In older saves he lay in the cowshed and may have been seen there: in the basement he is new to them.
func test_an_older_save_of_before_the_basement_has_not_seen_him() -> void:
	_story.set_state({"phase": FarmsteadStory.Phase.SEARCH, "body_found": true, "arman_seen": true})
	assert_false(_story.body_found or _level.arman.was_seen)
	_story.set_state({"phase": FarmsteadStory.Phase.KEY, "body_found": false, "arman_seen": true})
	assert_true(_level.arman.was_seen)


func test_the_night_goes_on_after_a_while() -> void:
	var beds: RiversideAmbience = _level.get_node(^"RiversideAmbience") as RiversideAmbience
	var bed: AudioStreamPlayer = beds._players[RiversideAmbience.NIGHT]
	await wait_seconds(0.3)
	bed.volume_db = RiversideAmbience.BED_DB
	_player.global_position = _level.arman.global_position + Vector3(0.0, 0.15, -2.0)
	_level.arman._be_seen_by(_player, false)
	await wait_seconds(1.0)
	assert_lt(bed.volume_db, -30.0, "within a second")
	_level.arman._still.free()
	await wait_seconds(1.0)
	assert_gt(bed.volume_db, -30.0, "and it comes back slowly")
