extends GutTest
## The generated sounds of chapter 1 (docs/AI_SOUNDS_CH1.md): every promised file loads, takes never repeat, and the
## rules of the dread sounds, the ambience bed, the breathing layers and the brake squeal.

const BREATHING: GDScript = preload("res://game/player/breathing.gd")


func test_every_generated_sound_exists_and_loads() -> void:
	for path: String in AiSfx.all_paths():
		assert_true(ResourceLoader.exists(path), "missing %s" % path)
		assert_not_null(load(path), "cannot load %s" % path)


func test_loops_loop_and_the_replaced_wav_loops_still_loop() -> void:
	for loop_name: String in AiSfx.LOOPS:
		var heard: AudioStreamOggVorbis = AiSfx.loop(loop_name) as AudioStreamOggVorbis
		assert_not_null(heard, loop_name)
		if heard != null:
			assert_true(heard.loop, loop_name)
	for path: String in [
		VehicleRideSound.TYRES_PATH, VehicleRideSound.FREEWHEEL_PATH, VehicleRideSound.CHAIN_PATH, CowSfx.CHASE_LOOP,
	]:
		assert_eq((load(path) as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD, path)


func test_a_set_never_gives_the_same_take_twice_running() -> void:
	var last: String = AiSfx.path("ai:cow_bell")
	for _i: int in range(20):
		var next: String = AiSfx.path("cow_bell")
		assert_ne(next, last)
		last = next


func test_an_unknown_set_gives_nothing() -> void:
	assert_eq(AiSfx.path("ai:no_such_set"), "")
	assert_null(AiSfx.stream("no_such_set"))
	assert_push_warning_count(2)


func test_the_narrator_turns_a_set_into_a_speaker() -> void:
	var narrator: StoryNarrator = autofree(StoryNarrator.new())
	var speaker: AudioStreamPlayer3D = narrator.make_speaker(StoryNarrator.MOO, 0.0, 1.0, 100.0)
	assert_not_null(speaker)
	if speaker != null:
		assert_true(speaker.stream.resource_path.begins_with("res://assets/audio/sfx/ai/cow_far_"))
		speaker.free()


# ---------------------------------------------------------------- dread sounds

func test_dread_sounds_only_at_night_with_the_cow_out_of_sight_and_no_scripted_quiet() -> void:
	assert_true(DreadDirector.is_allowed(true, false, RiversideStory.Phase.SHOPPING))
	assert_false(DreadDirector.is_allowed(false, false, RiversideStory.Phase.SHOPPING), "evening")
	assert_false(DreadDirector.is_allowed(true, true, RiversideStory.Phase.TAKEN), "she is hunting")
	for phase: RiversideStory.Phase in DreadDirector.QUIET_PHASES:
		assert_false(DreadDirector.is_allowed(true, false, phase), "quiet phase %d" % phase)


func test_the_stalker_only_where_the_corn_grows() -> void:
	assert_false(DreadDirector.corn_near(RiversideStory.Phase.CROSSING))
	assert_true(DreadDirector.corn_near(RiversideStory.Phase.TO_TREE))
	for step: int in range(100):
		assert_ne(DreadDirector.pick(step / 100.0, false), DreadDirector.Kind.STALKER)


func test_every_kind_can_be_picked_by_its_weight() -> void:
	var seen: Dictionary[DreadDirector.Kind, int] = {}
	for step: int in range(1000):
		var kind: DreadDirector.Kind = DreadDirector.pick(step / 1000.0, true)
		seen[kind] = seen.get(kind, 0) + 1
	for kind: DreadDirector.Kind in DreadDirector.WEIGHTS:
		assert_almost_eq(seen.get(kind, 0) / 1000.0, DreadDirector.WEIGHTS[kind], 0.01, "kind %d" % kind)


func test_gaps_and_distances_stay_in_their_ranges() -> void:
	assert_eq(DreadDirector.next_gap(0.0), DreadDirector.GAP.x)
	assert_eq(DreadDirector.next_gap(1.0), DreadDirector.GAP.y)
	for kind: DreadDirector.Kind in DreadDirector.SPECS:
		var spec: Dictionary = DreadDirector.SPECS[kind]
		var near: Vector3 = DreadDirector.offset(kind, 1.0, 0.0)
		var far: Vector3 = DreadDirector.offset(kind, 4.0, 1.0)
		assert_almost_eq(Vector2(near.x, near.z).length(), float(spec["near"]), 0.01)
		assert_almost_eq(Vector2(far.x, far.z).length(), float(spec["far"]), 0.01)
		assert_true(AiSfx.SETS.has(String(spec["set"]).trim_prefix(AiSfx.PREFIX)), "set of kind %d" % kind)


# ---------------------------------------------------------------- ambience, breathing, brakes

func test_the_bed_follows_the_time_of_day_and_the_corn_follows_the_rider() -> void:
	var evening: Dictionary[String, float] = RiversideAmbience.targets(false, false, 0.0)
	assert_eq(evening[RiversideAmbience.DUSK], RiversideAmbience.BED_DB)
	assert_eq(evening[RiversideAmbience.NIGHT], RiversideAmbience.SILENT_DB)
	var night: Dictionary[String, float] = RiversideAmbience.targets(true, false, 5.0)
	assert_eq(night[RiversideAmbience.NIGHT], RiversideAmbience.BED_DB)
	assert_eq(night[RiversideAmbience.CORN], RiversideAmbience.SILENT_DB, "no corn on the road")
	var slow: float = RiversideAmbience.targets(true, true, 1.0)[RiversideAmbience.CORN]
	var fast: float = RiversideAmbience.targets(true, true, 6.0)[RiversideAmbience.CORN]
	assert_gt(fast, slow)
	assert_eq(RiversideAmbience.targets(true, true, 0.0)[RiversideAmbience.CORN], RiversideAmbience.SILENT_DB, "standing")


func test_breathing_gasps_only_near_exhaustion_and_the_voice_follows_the_character() -> void:
	var rested: Vector2 = BREATHING.levels(0.3)
	assert_eq(rested.y, BREATHING.SILENT_DB, "no gasping yet")
	var spent: Vector2 = BREATHING.levels(1.0)
	assert_eq(spent.x, BREATHING.LOUDEST_DB)
	assert_eq(spent.y, BREATHING.LOUDEST_DB)
	assert_eq(BREATHING.voice_of(0), "male")
	assert_eq(BREATHING.voice_of(1), "female")
	assert_eq(BREATHING.voice_of(2), "male")
	assert_eq(BREATHING.voice_of(3), "female")


func test_only_a_hard_stop_squeals_the_brakes() -> void:
	assert_true(VehicleRideSound.is_braking_hard(-12.0, 5.0))
	assert_false(VehicleRideSound.is_braking_hard(-3.0, 5.0), "coasting")
	assert_false(VehicleRideSound.is_braking_hard(-12.0, 1.0), "almost stopped")
