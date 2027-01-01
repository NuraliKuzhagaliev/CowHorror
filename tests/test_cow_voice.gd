extends GutTest
## The layered voice of the cow (docs/COW_VOICE.md): which layer at which distance, that each is heard over the night,
## that nothing is said twice running, that the bell stops when she hunts, and that the farmer keeps his own voice.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## The night bed at the ear, LUFS: amb_night_field (-26.1) on the Ambience bus (-3), and with the strongest gust.
const BED: float = -29.1
const BED_IN_A_GUST: float = -27.3
## Integrated loudness of the quietest take of each set (tools/audio_measure.py; the steps and the bell by their loudest 400 ms).
const LUFS: Dictionary[StringName, float] = {
	&"cow_far": -18.5, &"cow_moo": -17.3, &"cow_bell": -22.6, &"cow_breath": -21.0, &"cow_growl": -18.1,
	&"cow_step": -18.3, &"cow_alert": -14.9, &"cow_roar": -16.9,
}

var _player: Player
var _cow: N1Zorka


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(600.0, 1.0, 600.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child_autofree(ground)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_cow = N1Zorka.new()
	_cow.name = "Cow"
	add_child_autofree(_cow)
	_cow.voice.set_physics_process(false)
	await wait_physics_frames(2)


func _ear(set_name: StringName, distance: float) -> float:
	return LUFS[set_name] + CowVoice.gain_at(set_name, distance)


func _talk(seconds: float) -> Array[StringName]:
	_cow.voice.said.clear()
	for step: int in int(seconds * 10.0):
		_cow.voice.advance(0.1)
	return _cow.voice.said.duplicate()


func test_the_layers_by_distance_and_hunt() -> void:
	assert_eq(CowVoice.layer_for(120.0, false), CowVoice.Layer.FAR)
	assert_eq(CowVoice.layer_for(50.0, false), CowVoice.Layer.ROAM)
	assert_eq(CowVoice.layer_for(30.0, false), CowVoice.Layer.NEAR)
	for distance: float in [5.0, 25.0, 60.0]:
		assert_eq(CowVoice.layer_for(distance, true), CowVoice.Layer.HUNT)


func test_every_layer_is_heard_over_the_night_at_its_distance() -> void:
	for named: Array in [
			[&"cow_far", 110.0, 0.5], [&"cow_moo", 60.0, 1.0], [&"cow_moo", 30.0, 6.0], [&"cow_bell", 40.0, 1.0],
			[&"cow_breath", 15.0, 4.0], [&"cow_growl", 20.0, 4.0], [&"cow_step", 20.0, 3.0], [&"cow_roar", 30.0, 8.0], [&"cow_alert", 30.0, 8.0]]:
		var at_ear: float = _ear(named[0], named[1])
		assert_gt(at_ear, BED_IN_A_GUST + float(named[2]), "%s at %d m: %.1f LUFS" % [named[0], named[1], at_ear])


func test_the_nearer_she_is_the_louder_and_the_hunt_is_the_loudest() -> void:
	assert_gt(_ear(&"cow_roar", 25.0), _ear(&"cow_growl", 25.0) + 6.0)
	assert_gt(_ear(&"cow_roar", 25.0), _ear(&"cow_far", 110.0) + 6.0, "the far call stays far")
	for set_name: StringName in CowVoice.SPECS:
		assert_gt(CowVoice.gain_at(set_name, 10.0), CowVoice.gain_at(set_name, 40.0), set_name)


## What the player of the old build got: the far call under the wind (the reason nobody ever heard the cow).
func test_the_dread_sounds_come_over_the_bed_now() -> void:
	var old_call: float = -16.0 + CowVoice.speaker_gain(10.0, 4.0, 260.0, 125.0)
	assert_lt(old_call, BED - 8.0, "before: %.1f LUFS under a bed of %.1f" % [old_call, BED])
	var loudness: Dictionary[DreadDirector.Kind, float] = {
		DreadDirector.Kind.FAR_CALL: -16.0, DreadDirector.Kind.WIND: -24.1, DreadDirector.Kind.STALKER: -24.4}
	for kind: DreadDirector.Kind in DreadDirector.SPECS:
		var spec: Dictionary = DreadDirector.SPECS[kind]
		var middle: float = lerpf(float(spec["near"]), float(spec["far"]), 0.5)
		var at_ear: float = loudness[kind] + CowVoice.speaker_gain(float(spec["db"]), 4.0, float(spec["reach"]), middle)
		assert_gt(at_ear, BED + 1.0, "kind %d: %.1f LUFS" % [kind, at_ear])
	assert_gt(-16.0 + CowVoice.speaker_gain(25.0, 4.0, 500.0, 160.0), BED, "the farthest call too")


func test_the_engine_speakers_get_the_levels_of_the_table() -> void:
	_cow.place(Vector3(0.0, 0.1, -20.0), 0.0)
	_cow.voice.speak(&"cow_growl")
	var mouth: AudioStreamPlayer3D = _cow.voice._mouth
	assert_eq(mouth.volume_db, 7.0)
	assert_eq(mouth.max_distance, 100.0)
	assert_eq(mouth.bus, Settings.BUS_SFX)
	assert_eq(mouth.area_mask, 1)


func test_a_hunt_starts_with_a_roar_and_goes_on_roaring() -> void:
	_cow.place(Vector3(0.0, 0.1, -25.0), 0.0)
	_talk(3.0)
	_cow.drive_to(_player.global_position, 13.0)
	_cow._enter(Zorka.State.CHASE, 0.0)
	var first: Array[StringName] = _talk(0.3)
	assert_eq(first.size(), 1, "within a third of a second")
	assert_true(first[0] in [&"cow_roar", &"cow_alert"])
	var hunt: Array[StringName] = _talk(30.0)
	assert_between(hunt.size(), 4, 12)
	for one: StringName in hunt:
		assert_true(one in [&"cow_roar", &"cow_alert"], "no bell, no moo: %s" % one)


func test_about_the_place_she_moos_and_near_she_breathes() -> void:
	_cow.place(Vector3(0.0, 0.1, -50.0), 0.0)
	var about: Array[StringName] = _talk(60.0)
	assert_has(about, &"cow_moo")
	assert_has(about, &"cow_bell", "she tosses her head")
	assert_lt(about.count(&"cow_moo"), 6, "with silence between")
	_cow.place(Vector3(0.0, 0.1, -15.0), 0.0)
	var near: Array[StringName] = _talk(60.0)
	assert_has(near, &"cow_breath")
	assert_has(near, &"cow_growl")


func test_far_away_she_only_calls_now_and_then() -> void:
	_cow.place(Vector3(0.0, 0.1, -130.0), 0.0)
	var calls: int = _talk(180.0).count(&"cow_far")
	assert_between(calls, 2, 7, "in three minutes")


func test_hidden_she_is_silent_unless_the_story_walks_her_unseen() -> void:
	_cow.go_away()
	assert_eq(_talk(60.0).size(), 0)
	_cow.voice.ghost = Vector3(0.0, 0.3, -50.0)
	var heard: Array[StringName] = _talk(1200.0)
	assert_between(heard.count(&"cow_bell"), 12, 90, "the bell goes along the fence now and then, in twenty minutes")
	assert_between(heard.count(&"cow_moo"), 4, 18)
	var longest: float = 0.0
	var silent_for: float = 0.0
	for step: int in 6000:
		var before: int = _cow.voice.said.size()
		_cow.voice.advance(0.1)
		silent_for = silent_for + 0.1 if _cow.voice.said.size() == before else 0.0
		longest = maxf(longest, silent_for)
	assert_gt(longest, 60.0, "a minute and more with nothing of her at all")
	_cow.voice.ghost = Vector3(0.0, 0.3, -20.0)
	assert_gt(_talk(60.0).count(&"cow_bell"), 3, "at the edge of her corn it is a warning")
	_cow.voice.ghost = Vector3(0.0, 0.3, -50.0)
	_cow.voice.is_hushed = true
	assert_eq(_talk(60.0).size(), 0, "not while the story keeps a quiet")
	_cow.voice.is_hushed = false
	_cow.voice.ghost = Vector3.INF
	assert_eq(_talk(30.0).size(), 0, "and stops: she is coming")


func test_no_take_twice_running() -> void:
	for set_name: StringName in CowVoice.SPECS:
		var last: String = AiSfx.path(set_name)
		for _i: int in range(12):
			var next: String = AiSfx.path(set_name)
			assert_ne(next, last)
			last = next


func test_her_bell_stops_when_she_hunts() -> void:
	_cow.place(Vector3(0.0, 0.1, -25.0), 0.0)
	_cow.bell_ringing = true
	_cow.set_physics_process(false)
	_cow._enter(Zorka.State.CHASE, 0.0)
	await wait_seconds(1.5)
	assert_does_not_have(_cow.sound_log, "bell")
	_cow._enter(Zorka.State.PATROL, 0.0)
	_cow.bell_ringing = true
	await wait_seconds(1.5)
	assert_has(_cow.sound_log, "bell")


func test_her_steps_are_heard_as_she_walks() -> void:
	_cow.place(Vector3(0.0, 0.1, -20.0), 0.0)
	await wait_physics_frames(2)
	_cow.voice.said.clear()
	_cow.drive_to(Vector3(0.0, 0.0, -60.0), 3.0)
	await wait_seconds(2.5)
	assert_between(_cow.voice.said.count(&"cow_step"), 4, 12)


## On a screen faster than the physics the gallop used to fade out between two steps.
func test_the_gallop_is_heard_at_any_frame_rate() -> void:
	_cow.place(Vector3(0.0, 0.1, -20.0), 0.0)
	_cow.drive_to(Vector3(0.0, 0.0, -200.0), 13.0)
	await wait_seconds(1.5)
	assert_between(_cow.voice.pace, 8.0, 15.0)
	assert_true(_cow._hooves.playing)
	assert_almost_eq(_cow._hooves.volume_db, Zorka.HOOVES_DB, 0.5)


func test_the_farmer_keeps_his_own_voice() -> void:
	var farmer: Farmer = Farmer.new()
	farmer.name = "Farmer"
	add_child_autofree(farmer)
	assert_null(farmer.voice)
	assert_eq((farmer._sounds["bell"] as AudioStreamPlayer3D).unit_size, 6.0)
	assert_eq((farmer._sounds["bellow"] as AudioStreamPlayer3D).max_distance, 120.0)


func test_her_call_is_never_missing_for_long() -> void:
	var director: DreadDirector = autofree(DreadDirector.new())
	for _i: int in range(40):
		director.played.append(director.next_kind(0.99, true))
	assert_eq(director.played.count(DreadDirector.Kind.FAR_CALL), 13, "every third sound at the least")
