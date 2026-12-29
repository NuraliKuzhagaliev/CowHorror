extends GutTest
## What the man with the sack carried (`FarmSack`), who is told about it, and Arman seen for the first time (`ArmanRemains`).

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
	_sack._apply_open(0, false)
	assert_eq(_sack.find_children("Mug*", "Node3D", true, false).size(), 5)


## Held for its time it falls open once, and stays open through a checkpoint.
func test_untied_it_stays_open() -> void:
	_sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	watch_signals(_sack)
	_player.global_position = _sack.global_position - _sack.global_basis.z * 0.9 + Vector3.UP * 0.1
	await wait_physics_frames(3)
	var use: Interactable = _sack.get_node(^"Interactable") as Interactable
	assert_eq(use.kind, Interactable.Kind.HOLD)
	use.set_holding(_player, true)
	await wait_seconds(FarmSack.HOLD_SECONDS + 0.4)
	assert_true(_sack.is_open)
	assert_signal_emit_count(_sack, "opened", 1)
	assert_eq(_sack._side, -1.0, "the mugs are before whoever unties it")
	assert_eq(use.kind, Interactable.Kind.TAP, "one can look again")
	watch_signals(_player)
	use.interact(_player)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["FST_SACK_MILK"])
	assert_signal_emit_count(_sack, "opened", 1)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_sack.get_state())) as Dictionary
	_sack.set_state({})
	assert_false(_sack.visible, "a checkpoint before it")
	assert_eq(_sack.collision_layer, 0)
	_sack.set_state(saved)
	assert_true(_sack.is_open and _sack.visible)
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.01)
	assert_eq(_sack.names.size(), 2)
	assert_not_null(_sack.get_node_or_null(^"Inside"))


## A save is a file: nonsense in it lays the sack in its place and writes no strange names on the mugs.
func test_nonsense_in_a_save_does_no_harm() -> void:
	_sack.set_state({"laid": true, "open": true, "at": [INF, "x", 0.0], "yaw": NAN, "side": "left", "names": ["CHAR_TIMUR", 7, "<b>", "CHAR_TIMUR", FarmSack.ARMAN]})
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.001)
	assert_almost_eq(_sack.rotation.y, FarmSack.PLACE_YAW, 0.001)
	assert_eq(_sack.names, ["CHAR_TIMUR", FarmSack.ARMAN] as Array[String])
	_sack.set_state({"laid": true, "at": 5, "yaw": [], "names": "all"})
	assert_almost_eq(_sack.position, FarmSack.PLACE, Vector3.ONE * 0.001)
	assert_eq(_sack.names.size(), 0)


func test_whoever_has_not_seen_arman_hopes() -> void:
	_sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	_story._on_sack_opened(_player)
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
	_story._on_sack_opened(_player)
	var heard: Array[String] = await _hear_out()
	assert_eq(heard, ["FST_SACK_1_G", "FST_SACK_2", "FST_SACK_3", "FST_SACK_4", "FST_SACK_5_G"] as Array[String])
	assert_eq(SpeechVoice.mood_of("FST_SACK_5_G"), SpeechVoice.Mood.WHISPER)


func test_every_word_of_the_farm_is_there_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	var words: Dictionary[String, String] = {}
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for table: Array in [FarmTalks.YARD, FarmTalks.DOWN, FarmTalks.CLINK, FarmTalks.SACK, FarmTalks.SACK_HOPE, FarmTalks.SACK_LATE,
				FarmTalks.ARMAN_SEEN, FarmTalks.ARMAN_BLANKET, FarmTalks.ARMAN_LATE]:
			for beat: Array in table:
				for solo: bool in [true, false]:
					for character: int in 4:
						assert_ne(DialogueDirector.resolve(str(beat[1]), character, solo), "", "%s %s" % [locale, beat[1]])
		for key: String in FarmSack.AGAIN + ArmanRemains.AGAIN + (["FST_PROMPT_SACK", "FST_PROMPT_MUGS"] as Array[String]):
			assert_ne(tr(key), key, "%s %s" % [locale, key])
			assert_ne(words.get(key, ""), tr(key), "%s is translated" % key)
			words[key] = tr(key)
	TranslationServer.set_locale(before)


# ---- Arman -----------------------------------------------------------------------------------------------------------

func _look(at: Vector3) -> void:
	var to: Vector3 = at - (_player.global_position + Vector3.UP * 1.6)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func test_arman_is_seen_once_from_the_aisle_and_not_through_a_wall() -> void:
	var arman: ArmanRemains = _level.arman
	var chest: Vector3 = arman.body.bone_position(&"chest")
	watch_signals(arman)
	# Outside, behind the wall of the cowshed, turned to him.
	_player.global_position = Vector3(chest.x, 0.3, -1.0)
	_look(chest)
	await wait_seconds(0.6)
	assert_signal_not_emitted(arman, "seen")
	# In the aisle, with one's back to him.
	_player.global_position = Vector3(37.6, 0.2, -7.6)
	_look(chest + (Vector3(37.6, 0.0, -7.6) - chest) * 2.0)
	await wait_seconds(0.6)
	assert_signal_not_emitted(arman, "seen")
	_look(chest)
	await wait_seconds(0.6)
	assert_signal_emit_count(arman, "seen", 1)
	assert_not_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL), "the night stands still")
	await wait_seconds(0.6)
	assert_signal_emit_count(arman, "seen", 1)
	assert_has(await _hear_out(), "FST_ARMAN_SEE")


func test_the_night_goes_on_after_a_while() -> void:
	var beds: RiversideAmbience = _level.get_node(^"RiversideAmbience") as RiversideAmbience
	var bed: AudioStreamPlayer = beds._players[RiversideAmbience.NIGHT]
	await wait_seconds(0.3)
	bed.volume_db = RiversideAmbience.BED_DB
	_player.global_position = _level.arman.global_position + Vector3(0.0, 0.3, 2.0)
	_level.arman._apply_seen()
	await wait_seconds(1.0)
	assert_lt(bed.volume_db, -30.0, "within a second")
	_level.arman._still.free()
	await wait_seconds(1.0)
	assert_gt(bed.volume_db, -30.0, "and it comes back slowly")
