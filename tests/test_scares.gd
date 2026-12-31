extends GutTest
## The rhythm of the scares, the deck and what the team has seen, the hush and the soft mode (docs/SCARES.md, sections 3, 5 and 6).

const PROFILE: String = "user://test_scare_memory.cfg"
const LOG: String = "user://test_scares_log.csv"


## A card that says what is done with it.
class Told:
	extends ScareCard
	var log: PackedStringArray = []
	var ready: bool = true
	var stays: bool = false

	func _init(called: String, of_kind: ScareRhythm.Kind = ScareRhythm.Kind.ODD) -> void:
		id = called
		kind = of_kind
		delay = Vector2.ZERO
		longest = 1.0

	func is_ready(_run: ScareRun) -> bool:
		return ready

	func begin(run: ScareRun) -> void:
		log.append("begin %d" % run.victim_id)

	func tick(_run: ScareRun, _delta: float) -> bool:
		return false

	func end(_run: ScareRun) -> void:
		log.append("end")

	func leaves_something() -> bool:
		return stays

	func settle(_run: ScareRun) -> void:
		log.append("settle")


class Teller:
	extends Node
	var phase: int = 0
	var waits: bool = false

	func scares_wait() -> bool:
		return waits


var _level: Node3D
var _story: Teller
var _director: ScareDirector
var _player: Player


func before_each() -> void:
	ScareDirector.forget_the_evening()
	Settings.scares = Settings.Scares.FULL
	DirAccess.remove_absolute(ScareMemory.TEST_PATH)
	_level = add_child_autofree(Node3D.new())
	_level.name = "ScareLevel"
	_story = Teller.new()
	_level.add_child(_story)
	_director = ScareDirector.create(_level, _story)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.set_physics_process(false)
	await wait_physics_frames(2)
	_calm_over()


func after_each() -> void:
	Settings.scares = Settings.Scares.FULL
	ScareDirector.forget_the_evening()
	DirAccess.remove_absolute(ScareMemory.TEST_PATH)
	DirAccess.remove_absolute(PROFILE)
	AudioMix.set_hush(0.0)


func _calm_over() -> void:
	ScareDirector.rhythm.advance(ScareDirector.rhythm.calm_left() + 0.1)


# ---- the rhythm --------------------------------------------------------------------------------------------------------

func test_after_a_hit_there_is_quiet_and_then_the_gaps_hold() -> void:
	var rhythm: ScareRhythm = ScareRhythm.new(7)
	assert_true(rhythm.may(ScareRhythm.Kind.BIG))
	rhythm.note(ScareRhythm.Kind.BIG, ScareRhythm.Way.BEHIND, &"face")
	rhythm.advance(59.0)
	for kind: ScareRhythm.Kind in ScareRhythm.Kind.values():
		assert_false(rhythm.may(kind))
	rhythm.advance(62.0)
	assert_true(rhythm.may(ScareRhythm.Kind.ODD))
	assert_false(rhythm.may(ScareRhythm.Kind.MEDIUM))
	rhythm.advance(30.0)
	assert_true(rhythm.may(ScareRhythm.Kind.MEDIUM))
	assert_false(rhythm.may(ScareRhythm.Kind.BIG))
	rhythm.advance(330.0)
	assert_true(rhythm.may(ScareRhythm.Kind.BIG))
	assert_false(rhythm.is_new(ScareRhythm.Way.BEHIND, &"hand"), "not twice running from one side")
	assert_false(rhythm.is_new(ScareRhythm.Way.ABOVE, &"face"), "nor the same thing")
	assert_true(rhythm.is_new(ScareRhythm.Way.ABOVE, &"hand"))


func test_an_evening_has_room_for_so_many() -> void:
	var rhythm: ScareRhythm = ScareRhythm.new(3)
	var hits: PackedFloat32Array = []
	for second: int in 90 * 60:
		rhythm.advance(1.0)
		for kind: ScareRhythm.Kind in ScareRhythm.Kind.values():
			if rhythm.may(kind):
				rhythm.note(kind)
				if ScareRhythm.is_hit(kind):
					hits.append(rhythm.now)
	var counts: Array = ScareRhythm.Kind.values().map(func(kind: ScareRhythm.Kind) -> int: return rhythm.count(kind))
	gut.p("90 minutes with a deck that always has one: %s, hits at %s" % [counts, hits])
	for kind: ScareRhythm.Kind in [ScareRhythm.Kind.BIG, ScareRhythm.Kind.MEDIUM]:
		assert_lte(rhythm.count(kind), ScareRhythm.AN_EVENING[kind])
	for index: int in range(1, hits.size()):
		assert_gte(hits[index] - hits[index - 1], ScareRhythm.NUMBERS[&"quiet_least"])


func test_a_share_of_the_hushes_is_empty_and_never_the_first() -> void:
	var rhythm: ScareRhythm = ScareRhythm.new(3)
	assert_false(rhythm.next_hush_is_empty())
	var empty: int = 0
	for one: int in 99:
		empty += int(rhythm.next_hush_is_empty())
	assert_almost_eq(empty / 100.0, ScareRhythm.EMPTY_SHARE, 0.02)


func test_after_a_very_long_calm_there_is_a_sign_but_no_hit() -> void:
	var rhythm: ScareRhythm = ScareRhythm.new(3)
	for kind: ScareRhythm.Kind in ScareRhythm.Kind.values():
		for one: int in ScareRhythm.AN_EVENING[kind]:
			rhythm.note(kind)
	rhythm.advance(ScareRhythm.NUMBERS[&"longest_calm"] - 1.0)
	assert_false(rhythm.may(ScareRhythm.Kind.ODD))
	rhythm.advance(2.0)
	assert_true(rhythm.may(ScareRhythm.Kind.ODD))
	assert_false(rhythm.may(ScareRhythm.Kind.MEDIUM))


func test_nothing_comes_near_the_story() -> void:
	var rhythm: ScareRhythm = ScareRhythm.new(3)
	rhythm.story_beat()
	rhythm.advance(ScareRhythm.NUMBERS[&"story_gap"] - 1.0)
	assert_false(rhythm.may(ScareRhythm.Kind.ODD))
	rhythm.advance(2.0)
	assert_true(rhythm.may(ScareRhythm.Kind.ODD))


## The scares a story has of its own are named by its phases: one that is renamed must be renamed there too.
func test_the_storys_own_scares_are_phases_it_has() -> void:
	for named: String in ScareDirector.OF_THE_STORY:
		var path: String = ""
		for one: Dictionary in ProjectSettings.get_global_class_list():
			if one["class"] == named:
				path = one["path"]
		var phases: Dictionary = (load(path) as Script).get_script_constant_map()["Phase"]
		for phase: String in ScareDirector.OF_THE_STORY[named]:
			assert_has(phases, phase, named)


func test_a_hunt_and_a_catch_push_the_next_one_back_and_use_up_nothing() -> void:
	for tick: int in 5:
		_director.note_world(tick > 0, 1 if tick in [2, 3] else 0, tick > 3)
	assert_eq(ScareDirector.rhythm.count(ScareRhythm.Kind.BIG), 0)
	assert_eq(ScareDirector.rhythm.count(ScareRhythm.Kind.MEDIUM), 1, "the locusts")
	assert_gt(ScareDirector.rhythm.calm_left(), 50.0)
	_calm_over()
	assert_false(ScareDirector.rhythm.may(ScareRhythm.Kind.BIG))


func test_the_log_has_a_time_an_id_and_a_seat_and_no_names() -> void:
	DirAccess.remove_absolute(LOG)
	ScareLog.note(61.25, ScareRhythm.Kind.BIG, "S1", 2, LOG)
	ScareLog.note(700.0, ScareRhythm.Kind.ODD, "dog", 0, LOG)
	var lines: PackedStringArray = FileAccess.get_file_as_string(LOG).strip_edges().split("\n")
	assert_eq(lines.size(), 3)
	assert_eq(lines[0], ScareLog.HEAD)
	assert_true(lines[1].ends_with(",61.3,BIG,S1,2") or lines[1].ends_with(",61.2,BIG,S1,2"), lines[1])
	assert_false(ScareLog.is_kept(), "a test writes none of its own")
	DirAccess.remove_absolute(LOG)


# ---- what has been seen -------------------------------------------------------------------------------------------------

func test_the_profile_keeps_the_last_sixty_and_nothing_else_is_lost() -> void:
	var other: Profile = Profile.new(PROFILE)
	other.record_win("barn", 90)
	var memory: ScareMemory = ScareMemory.new(PROFILE)
	for number: int in 65:
		memory.record("scare_%d" % number)
	memory.record("scare_30")
	var again: ScareMemory = ScareMemory.new(PROFILE)
	assert_eq(again.seen().size(), ScareMemory.MOST)
	assert_eq(again.age_of("scare_2"), 0, "the oldest are forgotten")
	assert_eq(again.age_of("scare_30"), ScareMemory.MOST, "the newest is the last to come again")
	assert_true(Profile.new(PROFILE).has_won("barn"))


func test_a_list_from_elsewhere_is_cleaned() -> void:
	var list: PackedStringArray = ["a", "", "a b", "x".repeat(50), "b", "a", "../c"]
	assert_eq(ScareMemory.clean(list), PackedStringArray(["b", "a"]))


# ---- the deck -----------------------------------------------------------------------------------------------------------

func test_the_one_nobody_has_seen_comes_first_and_only_once_an_evening() -> void:
	var known: Told = Told.new("known")
	var guests: Told = Told.new("known_to_a_guest")
	var fresh: Told = Told.new("fresh")
	for card: Told in [known, guests, fresh]:
		_director.add(card)
	_director.memory.record("known")
	_director.guests[2] = PackedStringArray(["known_to_a_guest"])
	await wait_until(func() -> bool: return _director.is_playing(), 2.0)
	assert_eq(_director.playing(), "fresh")
	assert_eq(fresh.log, PackedStringArray(["begin 1"]))
	await wait_until(func() -> bool: return not _director.is_playing(), 2.0)
	assert_eq(fresh.log, PackedStringArray(["begin 1", "end"]))
	known.ready = false
	guests.ready = false
	_calm_over()
	await wait_physics_frames(80)
	assert_false(_director.is_playing(), "it has been")


func test_the_deck_waits_for_the_story() -> void:
	var card: Told = Told.new("one")
	_story.waits = true
	_director.add(card)
	await wait_physics_frames(80)
	assert_false(_director.is_playing(), "it said no")
	_story.waits = false
	_story.phase = 1
	await wait_physics_frames(80)
	assert_false(_director.is_playing(), "a new part of the story has just begun")
	_calm_over()
	await wait_until(func() -> bool: return _director.is_playing(), 2.0)
	assert_true(_director.is_playing())


func test_a_big_scare_of_the_story_stops_a_card_and_brings_calm() -> void:
	var card: Told = Told.new("one")
	_director.add(card)
	_director.start("one", 1)
	assert_true(_director.is_playing())
	_director.story_scare("S1")
	assert_eq(card.log, PackedStringArray(["begin 1", "end"]))
	_director.story_scare_over()
	assert_false(_director.is_playing())
	assert_gt(ScareDirector.rhythm.calm_left(), 50.0)
	assert_eq(_director.memory.age_of("S1"), _director.memory.seen().size(), "the newest of all")


func test_a_victim_who_leaves_ends_it() -> void:
	var friend: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	friend.name = "2"
	add_child(friend)
	var card: Told = Told.new("one")
	_director.add(card)
	_director.start("one", 2)
	await wait_physics_frames(3)
	assert_eq(card.log, PackedStringArray(["begin 2"]))
	friend.free()
	await wait_physics_frames(3)
	assert_eq(card.log, PackedStringArray(["begin 2", "end"]))
	assert_false(_director.is_playing())


func test_what_is_left_of_one_comes_back_with_a_save_and_the_scare_does_not() -> void:
	var card: Told = Told.new("one")
	card.stays = true
	_director.add(card)
	_director.start("one", 1)
	await wait_seconds(1.2)
	var state: Dictionary = JSON.parse_string(JSON.stringify(_director.get_state())) as Dictionary
	card.log.clear()
	ScareDirector.forget_the_evening()
	_director.set_state(state)
	assert_eq(card.log, PackedStringArray(["settle"]))
	_calm_over()
	await wait_physics_frames(80)
	assert_eq(card.log, PackedStringArray(["settle"]))
	_director.set_state({"left": {"one": ["x", 1]}, "evening": 3})
	assert_eq(card.log, PackedStringArray(["settle"]), "a damaged save does nothing")


func test_in_a_pause_nothing_goes_on() -> void:
	var card: Told = Told.new("one")
	_director.add(card)
	_director.start("one", 1)
	await wait_physics_frames(5)
	var clock: float = _director._run.clock
	_director.kit.hush(0.1, 0.1, 0.1)
	GameClock.stop(get_tree())
	for frame: int in 30:
		await get_tree().process_frame
	var hush: float = _director.kit.hushed()
	assert_almost_eq(_director._run.clock, clock, 0.05)
	GameClock.go(get_tree())
	await wait_seconds(0.6)
	assert_almost_eq(hush, 0.0, 0.3)
	assert_almost_eq(_director.kit.hushed(), 0.0, 0.01)


# ---- the kit -------------------------------------------------------------------------------------------------------------

func test_the_hush_takes_the_beds_and_gives_them_back() -> void:
	var index: int = AudioServer.get_bus_index(AudioMix.AMBIENCE)
	var steps: int = AudioServer.get_bus_index(AudioMix.SFX)
	var before: float = AudioServer.get_bus_volume_db(index)
	var steps_before: float = AudioServer.get_bus_volume_db(steps)
	_director.kit.hush(0.2, 0.3, 0.4)
	await wait_seconds(0.35)
	assert_lt(AudioServer.get_bus_volume_db(index), before - 40.0)
	assert_eq(AudioServer.get_bus_volume_db(steps), steps_before, "one hears one's own steps")
	Settings.apply()
	assert_lt(AudioServer.get_bus_volume_db(index), before - 40.0, "a slider moved meanwhile does not end it")
	await wait_seconds(1.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(index), before, 0.1)


func test_a_level_that_goes_leaves_no_silence_and_no_hidden_screen() -> void:
	var hud: Control = add_child_autofree(Control.new())
	hud.add_to_group(CutscenePlayer.HUD_GROUP)
	var level: Node3D = Node3D.new()
	add_child(level)
	var kit: ScareKit = ScareKit.of(level)
	assert_eq(ScareKit.of(level), kit)
	kit.hush(0.05, 9.0)
	kit.hide_screen(9.0)
	await wait_seconds(0.2)
	assert_eq(AudioMix.hush(), 1.0)
	assert_false(hud.visible)
	level.free()
	assert_eq(AudioMix.hush(), 0.0)
	assert_true(hud.visible)


func test_a_face_fills_the_picture_and_in_the_soft_mode_much_less() -> void:
	var near: float = _director.kit.face_distance(0.26)
	Settings.scares = Settings.Scares.SOFT
	var far: float = _director.kit.face_distance(0.26)
	assert_between(near, 0.2, 0.45)
	assert_gt(far, near * 1.9)
	assert_almost_eq(ScareKit.distance_for(1.0, 1.0, 90.0), 0.5, 0.001)


func test_the_look_is_taken_once_a_chapter_and_never_softly() -> void:
	var kit: ScareKit = _director.kit
	assert_true(kit.seize("S1", Vector3(5.0, 1.0, 0.0), 9.0))
	assert_lte(kit._look_left, ScareKit.SEIZE_MOST)
	assert_true(kit.seize("S1", Vector3(5.0, 1.0, 0.0), 0.5), "the same again, after a death")
	assert_false(kit.seize("S7", Vector3(5.0, 1.0, 0.0), 0.5))
	ScareKit.forget_seized()
	Settings.scares = Settings.Scares.SOFT
	assert_false(kit.seize("S1", Vector3(5.0, 1.0, 0.0), 0.5))


func test_every_sound_of_the_table_is_there_and_the_mix_stays_under_the_ceiling() -> void:
	for sound: String in ScareSounds.TABLE:
		assert_gt(ScareSounds.layers(sound).size(), 0, sound)
	for sound: String in ScareSounds.LOOPS:
		assert_not_null(ScareSounds.loop(sound), sound)
	var master: int = AudioServer.get_bus_index(AudioMix.MASTER)
	var last: AudioEffectHardLimiter = AudioServer.get_bus_effect(master, AudioServer.get_bus_effect_count(master) - 1) as AudioEffectHardLimiter
	assert_not_null(last, "the limiter is the last thing on the way out")
	assert_lte(last.ceiling_db, -1.0)


func test_the_setting_is_kept_and_a_wrong_value_is_the_full_one() -> void:
	Settings.scares = Settings.Scares.SOFT
	Settings.save()
	Settings.scares = Settings.Scares.FULL
	Settings.load_from_disk()
	assert_true(Settings.soft_scares())
	Settings.scares = 7
	Settings.save()
	Settings.load_from_disk()
	assert_false(Settings.soft_scares())


# ---- what the player has before the face --------------------------------------------------------------------------------

func test_at_the_hit_nothing_is_held_before_the_face() -> void:
	var thing: Node3D = Node3D.new()
	FarmThings.box(thing, Vector3.ONE * 0.1, Vector3.ZERO, Color.WHITE)
	assert_true(_player.inspect.open_model(thing, "PROMPT_INSPECT"))
	var light: PocketLight = _player.pocket_light
	light._apply_kind(PocketLight.Kind.PHONE, true, true)
	light.lift = 1.0
	var strap: CameraStrap = _player.camera_strap
	strap.is_raised = true
	strap.lift = CamcorderPose.AT_EYE
	_player.fov_override = 40.0
	NotebookPanel._reading = true
	ScareKit.of(_level).hide_screen(0.2)
	assert_false(light.is_reading, "the phone is not before the eyes")
	assert_eq(light.lift, 0.0, "and it takes no time")
	assert_eq(light.kind, PocketLight.Kind.PHONE, "it is still in the hand and gives light")
	assert_false(strap.is_raised)
	assert_eq(strap.lift, 0.0)
	assert_eq(_player.fov_override, 0.0, "the eye has its own angle of view again")
	assert_false(_player.inspect.is_open())
	assert_null(_player.inspect._going, "nor is the thing on its way back")
	assert_false(NotebookPanel._reading)
	await wait_seconds(0.4)
	assert_false(strap.is_raised or light.is_reading, "it does not come up again by itself")


func test_in_the_soft_mode_he_keeps_further_off() -> void:
	assert_eq(ScareKit.stand_off(1.0), 1.0)
	Settings.scares = Settings.Scares.SOFT
	assert_gt(ScareKit.stand_off(1.0), 2.0)
	Settings.scares = Settings.Scares.FULL
