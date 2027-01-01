extends GutTest
## The audio pass (docs/AUDIO_PASS.md): footstep variants and levels, the bicycle and car ride layers, the radio voice,
## the bus mix and the cow sounds.


# ---------------------------------------------------------------- footsteps

func test_every_footstep_file_exists_is_mono_and_loads() -> void:
	assert_eq(FootstepBank.all_paths().size(), FootstepBank.SURFACES.size() * FootstepBank.VARIANTS)
	for path: String in FootstepBank.all_paths():
		var heard: AudioStreamWAV = load(path) as AudioStreamWAV
		assert_not_null(heard, path)
		if heard != null:
			assert_false(heard.stereo, "3D sounds must be mono: %s" % path)
			assert_eq(heard.loop_mode, AudioStreamWAV.LOOP_DISABLED, path)


func test_every_surface_has_at_least_four_variants() -> void:
	assert_gte(FootstepBank.VARIANTS, 4)
	for surface: StringName in FootstepEmitter.SURFACE_FACTOR:
		assert_true(FootstepBank.SURFACES.has(surface), "no steps for %s" % surface)


func test_a_variant_never_plays_twice_in_a_row() -> void:
	var last: int = 0
	var seen: Dictionary[int, bool] = {}
	for step: int in 400:
		var roll: float = fmod(step * 0.618034, 1.0)
		var index: int = FootstepBank.pick(FootstepBank.VARIANTS, last, roll)
		assert_between(index, 1, FootstepBank.VARIANTS)
		assert_ne(index, last)
		seen[index] = true
		last = index
	assert_eq(seen.size(), FootstepBank.VARIANTS, "every variant comes up")


func test_pick_edge_rolls_stay_in_range() -> void:
	for last: int in range(0, FootstepBank.VARIANTS + 1):
		for roll: float in [0.0, 0.5, 0.999999]:
			var index: int = FootstepBank.pick(FootstepBank.VARIANTS, last, roll)
			assert_between(index, 1, FootstepBank.VARIANTS)
			assert_ne(index, last)
	assert_eq(FootstepBank.pick(1, 1, 0.7), 1, "one variant has no choice")


func test_steps_get_louder_with_the_gait_and_own_steps_are_quieter() -> void:
	var crouch: float = FootstepBank.volume_db(FootstepEmitter.Gait.CROUCH, false, 0.0)
	var walk: float = FootstepBank.volume_db(FootstepEmitter.Gait.WALK, false, 0.0)
	var sprint: float = FootstepBank.volume_db(FootstepEmitter.Gait.SPRINT, false, 0.0)
	assert_lt(crouch, walk)
	assert_lt(walk, sprint)
	assert_almost_eq(FootstepBank.volume_db(FootstepEmitter.Gait.WALK, true, 0.0), walk + FootstepBank.OWN_DB, 0.001)
	assert_lt(FootstepBank.OWN_DB, -6.0)
	assert_gt(FootstepBank.landing_db(true, false, 0.0), FootstepBank.landing_db(false, false, 0.0))


func test_step_jitter_is_five_percent_pitch_and_one_and_a_half_db() -> void:
	assert_almost_eq(FootstepBank.pitch(1.0), 1.05, 0.0001)
	assert_almost_eq(FootstepBank.pitch(-1.0), 0.95, 0.0001)
	assert_almost_eq(FootstepBank.pitch(5.0), 1.05, 0.0001, "clamped")
	var walk: float = FootstepBank.volume_db(FootstepEmitter.Gait.WALK, false, 0.0)
	assert_almost_eq(FootstepBank.volume_db(FootstepEmitter.Gait.WALK, false, 1.0) - walk, 1.5, 0.0001)
	assert_almost_eq(FootstepBank.volume_db(FootstepEmitter.Gait.WALK, false, -9.0) - walk, -1.5, 0.0001)


func test_steps_fade_out_between_eight_and_fifteen_metres() -> void:
	for gait: FootstepEmitter.Gait in FootstepBank.REACH:
		assert_between(FootstepBank.REACH[gait], 8.0, 15.0)
	assert_lt(FootstepBank.REACH[FootstepEmitter.Gait.CROUCH], FootstepBank.REACH[FootstepEmitter.Gait.SPRINT])


func test_an_unknown_surface_plays_concrete() -> void:
	assert_eq(FootstepBank.stream(&"lava", 2), FootstepBank.stream(&"concrete", 2))


# ---------------------------------------------------------------- bicycle and car

func test_the_bike_has_no_motor_loop_any_more() -> void:
	assert_false(Sfx.SINGLE.has("engine_bike"))
	assert_false(ResourceLoader.exists(Sfx.FOLDER % "engine_bike"))
	var parent: Node3D = autofree(Node3D.new())
	add_child(parent)
	var ride: AudioStreamPlayer3D = Sfx.make_loop("engine_bike", parent, -6.0)
	assert_true(ride is VehicleRideSound)
	assert_eq(ride.stream.resource_path, VehicleRideSound.TYRES_PATH)
	assert_eq(ride.bus, Settings.BUS_SFX)


func test_ride_loops_loop() -> void:
	for path: String in [VehicleRideSound.TYRES_PATH, VehicleRideSound.FREEWHEEL_PATH, VehicleRideSound.CHAIN_PATH]:
		var heard: AudioStreamWAV = load(path) as AudioStreamWAV
		assert_eq(heard.loop_mode, AudioStreamWAV.LOOP_FORWARD, path)
		assert_false(heard.stereo, path)


func test_tyres_are_silent_at_rest_and_grow_with_speed() -> void:
	assert_eq(VehicleRideSound.bike_tyres(0.0, 8.0).x, VehicleRideSound.SILENT_DB)
	var last_db: float = VehicleRideSound.SILENT_DB
	var last_pitch: float = 0.0
	for speed: float in [1.0, 2.0, 4.0, 6.0, 8.0]:
		var layer: Vector2 = VehicleRideSound.bike_tyres(speed, 8.0)
		assert_gt(layer.x, last_db, "louder at %s m/s" % speed)
		assert_gt(layer.y, last_pitch, "higher at %s m/s" % speed)
		last_db = layer.x
		last_pitch = layer.y
	assert_almost_eq(VehicleRideSound.bike_tyres(20.0, 8.0).x, VehicleRideSound.BIKE_TYRES_DB.y, 0.001, "capped at top speed")


func test_the_freewheel_ticks_only_when_coasting_and_faster_with_speed() -> void:
	assert_eq(VehicleRideSound.freewheel(5.0, 8.0, true).x, VehicleRideSound.SILENT_DB, "pedalling: no ticks")
	assert_gt(VehicleRideSound.freewheel(5.0, 8.0, false).x, VehicleRideSound.SILENT_DB, "coasting: ticks")
	assert_eq(VehicleRideSound.freewheel(0.1, 8.0, false).x, VehicleRideSound.SILENT_DB, "standing still: none")
	assert_gt(VehicleRideSound.freewheel(7.0, 8.0, false).y, VehicleRideSound.freewheel(2.0, 8.0, false).y)


func test_the_chain_runs_only_while_pedalling() -> void:
	assert_gt(VehicleRideSound.chain(4.0, 8.0, true).x, VehicleRideSound.SILENT_DB)
	assert_eq(VehicleRideSound.chain(4.0, 8.0, false).x, VehicleRideSound.SILENT_DB)
	assert_gt(VehicleRideSound.chain(7.0, 8.0, true).y, VehicleRideSound.chain(2.0, 8.0, true).y, "crank turns faster")


func test_the_car_engine_never_screams() -> void:
	var idle: Vector2 = VehicleRideSound.car_engine(0.0, 20.0)
	var top: Vector2 = VehicleRideSound.car_engine(40.0, 20.0)
	assert_almost_eq(idle.y, VehicleRideSound.CAR_ENGINE_PITCH.x, 0.001)
	assert_almost_eq(top.y, VehicleRideSound.CAR_ENGINE_PITCH.y, 0.001)
	assert_lt(top.y, 1.5, "the old range reached 1.9")
	assert_gt(top.x, idle.x)


func test_levels_move_smoothly() -> void:
	assert_almost_eq(VehicleRideSound.approach_db(-60.0, 0.0, 0.1), -60.0 + VehicleRideSound.FADE_DB_PER_SECOND * 0.1, 0.001)
	assert_eq(VehicleRideSound.approach_db(-10.0, -12.0, 1.0), -12.0)


func test_a_ridden_bike_rolls_pedals_and_coasts() -> void:
	var bike: Node3D = autofree(Node3D.new())
	add_child(bike)
	var ride: VehicleRideSound = Sfx.make_loop("engine_bike", bike, 0.0) as VehicleRideSound
	ride.top_speed = 8.0
	ride.play()
	var tick: float = 1.0 / 60.0
	# Pedalling up to 6 m/s and holding it.
	for step: int in 90:
		bike.position.x += minf(6.0, 1.0 + step * 0.1) * tick
		ride._physics_process(tick)
	var freewheel: AudioStreamPlayer3D = ride.get_node(^"Freewheel") as AudioStreamPlayer3D
	var chain: AudioStreamPlayer3D = ride.get_node(^"Chain") as AudioStreamPlayer3D
	assert_gt(ride.volume_db, VehicleRideSound.SILENT_DB + 10.0, "tyres roll")
	assert_true(chain.playing, "the chain runs while pedalling")
	assert_false(freewheel.playing, "no freewheel while pedalling")
	# Letting go: the speed falls, the freewheel ticks and the chain stops.
	var speed: float = 6.0
	for _step: int in 90:
		speed = maxf(speed - 2.0 * tick, 0.0)
		bike.position.x += speed * tick
		ride._physics_process(tick)
	assert_true(freewheel.playing, "the freewheel ticks when coasting")
	assert_false(chain.playing, "the chain is quiet when coasting")
	ride.stop()
	ride._physics_process(tick)
	assert_false(freewheel.playing, "stopping the ride stops every layer")
	assert_eq(ride.volume_db, VehicleRideSound.SILENT_DB, "a restart begins silent and fades in")


func test_a_teleport_is_not_a_bump_or_a_speed() -> void:
	var bike: Node3D = autofree(Node3D.new())
	add_child(bike)
	var ride: VehicleRideSound = Sfx.make_loop("engine_bike", bike, 0.0) as VehicleRideSound
	ride.play()
	var tick: float = 1.0 / 60.0
	for _step: int in 60:
		bike.position.x += 6.0 * tick
		ride._physics_process(tick)
	var rattle: AudioStreamPlayer3D = ride.get_node(^"OneShot") as AudioStreamPlayer3D
	rattle.stop()
	bike.position += Vector3(30.0, 20.0, 0.0)
	ride._physics_process(tick)
	bike.position.x += 6.0 * tick
	ride._physics_process(tick)
	assert_almost_eq(ride._speed, 6.0, 0.5, "the jump did not count as speed")
	assert_false(rattle.playing, "the jump did not rattle the bike")


func test_a_car_gets_its_engine_and_tyres() -> void:
	var car: Node3D = autofree(Node3D.new())
	add_child(car)
	var ride: VehicleRideSound = Sfx.make_loop("engine_car", car, 0.0) as VehicleRideSound
	assert_eq(ride.kind, VehicleRideSound.Kind.CAR)
	assert_not_null(ride.get_node_or_null(^"Tyres"))
	ride.play()
	for _step: int in 60:
		car.position.z += 10.0 / 60.0
		ride._physics_process(1.0 / 60.0)
	assert_between(ride.pitch_scale, VehicleRideSound.CAR_ENGINE_PITCH.x, VehicleRideSound.CAR_ENGINE_PITCH.y)
	assert_true((ride.get_node(^"Tyres") as AudioStreamPlayer3D).playing)


func test_a_bike_reads_the_vehicle_speed_sent_in_steps() -> void:
	var bike: Node3D = autofree(_SpeedyParent.new())
	add_child(bike)
	var ride: VehicleRideSound = Sfx.make_loop("engine_bike", bike, 0.0) as VehicleRideSound
	ride.play()
	var parent: _SpeedyParent = bike as _SpeedyParent
	for step: int in 120:
		if step % 2 == 0:
			parent.speed = minf(6.0, step * 0.1)
		ride._physics_process(1.0 / 60.0)
	assert_almost_eq(ride.top_speed, 8.0, 0.001, "max_speed of the vehicle")
	assert_true((ride.get_node(^"Chain") as AudioStreamPlayer3D).playing, "speed reported in steps still reads as pedalling")


class _SpeedyParent extends Node3D:
	var speed: float = 0.0
	var max_speed: float = 8.0


# ---------------------------------------------------------------- radio voice

func _sine(amplitude: float, frames: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(frames)
	for index: int in frames:
		var value: float = amplitude * sin(TAU * 440.0 * index / 24000.0)
		out[index] = Vector2(value, value)
	return out


func test_soft_clip_is_bounded_and_nearly_linear_when_quiet() -> void:
	assert_almost_eq(RadioVoiceFx.soft_clip(0.05), 0.05, 0.002)
	for value: float in [-10.0, -3.0, -1.0, 1.0, 3.0, 10.0]:
		assert_lte(absf(RadioVoiceFx.soft_clip(value)), 1.0)


func test_a_shout_over_the_radio_does_not_clip() -> void:
	var fx: RadioVoiceFx = RadioVoiceFx.new(42)
	var out: PackedVector2Array = PackedVector2Array()
	for _packet: int in 10:
		out = fx.process(_sine(1.4, 480))
	var peak: float = 0.0
	for frame: Vector2 in out:
		peak = maxf(peak, absf(frame.x))
	assert_lt(peak, 0.75, "the gain brought the shout down")
	assert_lt(fx.gain, 1.0)


func _radio_chain(voice: PackedVector2Array, distance: float, memory: PackedFloat32Array, rng: RandomNumberGenerator) -> PackedVector2Array:
	# What WalkieHub.deliver_voice does before WalkieUnit.play_voice.
	return WalkieNet.with_static(WalkieNet.band_limit(voice, memory), WalkieNet.static_amount(distance), rng)


func test_a_quiet_talker_is_brought_up_and_pauses_hold_the_gain() -> void:
	var fx: RadioVoiceFx = RadioVoiceFx.new(7)
	var memory: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	for _packet: int in 10:
		fx.process(_radio_chain(_sine(0.0, 480), 0.0, memory, rng))
	for _packet: int in 40:
		fx.process(_radio_chain(_sine(0.05, 480), 0.0, memory, rng))
	assert_gt(fx.gain, 1.5, "a quiet talker is raised")
	var held: float = fx.gain
	var pause: PackedVector2Array = PackedVector2Array()
	for _packet: int in 100:
		pause = fx.process(_radio_chain(_sine(0.0, 480), 0.0, memory, rng))
	assert_almost_eq(fx.gain, held, 0.0001, "the static between words does not pump the gain")
	assert_eq(pause.size(), 480)
	assert_gt(RadioVoiceFx.rms_of(pause), 0.003, "an open channel still hisses (WalkieNet's static)")


func test_the_gain_glides_across_a_packet() -> void:
	var fx: RadioVoiceFx = RadioVoiceFx.new(9)
	fx.gain = RadioVoiceFx.MAX_GAIN
	fx.noise_floor = 0.001
	var out: PackedVector2Array = fx.process(_sine(0.5, 480))
	var first: float = 0.0
	var last: float = 0.0
	for index: int in 60:
		first = maxf(first, absf(out[index].x))
		last = maxf(last, absf(out[out.size() - 1 - index].x))
	assert_gt(first, last, "the level falls through the packet instead of stepping at its edge")


func test_goal_gain_is_limited() -> void:
	assert_eq(RadioVoiceFx.goal_gain(0.0), RadioVoiceFx.MAX_GAIN)
	assert_eq(RadioVoiceFx.goal_gain(10.0), RadioVoiceFx.MIN_GAIN)


# ---------------------------------------------------------------- buses

func test_the_bus_layout_exists_with_its_effects() -> void:
	AudioMix.ensure_buses()
	for bus_name: StringName in AudioMix.LAYOUT:
		var index: int = AudioServer.get_bus_index(bus_name)
		assert_gte(index, 0, "bus %s" % bus_name)
		assert_eq(AudioServer.get_bus_send(index), AudioMix.LAYOUT[bus_name], "%s sends on" % bus_name)
	assert_true(_has_effect(AudioMix.MASTER, "AudioEffectHardLimiter"))
	assert_true(_has_effect(AudioMix.VOICE, "AudioEffectCompressor"))
	assert_true(_has_effect(AudioMix.VOICE, "AudioEffectHardLimiter"))
	for effect: String in ["AudioEffectHighPassFilter", "AudioEffectLowPassFilter", "AudioEffectDistortion", "AudioEffectCompressor"]:
		assert_true(_has_effect(AudioMix.RADIO, effect), "radio %s" % effect)


func test_ensuring_the_buses_twice_adds_nothing() -> void:
	AudioMix.ensure_buses()
	var counts: Array[int] = []
	for bus: int in AudioServer.bus_count:
		counts.append(AudioServer.get_bus_effect_count(bus))
	var bus_count: int = AudioServer.bus_count
	AudioMix.ensure_buses()
	assert_eq(AudioServer.bus_count, bus_count)
	for bus: int in AudioServer.bus_count:
		assert_eq(AudioServer.get_bus_effect_count(bus), counts[bus], AudioServer.get_bus_name(bus))


func test_the_ambience_slider_reaches_its_bus_and_music_sits_under_effects() -> void:
	var before: float = Settings.volume_ambience
	Settings.volume_ambience = 0.5
	Settings.apply()
	var index: int = AudioServer.get_bus_index(Settings.BUS_AMBIENCE)
	assert_almost_eq(AudioServer.get_bus_volume_db(index), AudioMix.BASE_DB[AudioMix.AMBIENCE] + linear_to_db(0.5), 0.01)
	Settings.volume_ambience = 0.0
	Settings.apply()
	assert_true(AudioServer.is_bus_mute(index))
	Settings.volume_ambience = before
	Settings.apply()
	assert_lt(AudioMix.volume_db_for(AudioMix.MUSIC, 1.0), AudioMix.volume_db_for(AudioMix.SFX, 1.0))


func test_the_ambience_bed_plays_on_the_ambience_bus() -> void:
	var music: MusicDirector = add_child_autofree(MusicDirector.new())
	var on_bus: Dictionary[StringName, int] = {}
	for child: Node in music.get_children():
		var bus: StringName = (child as AudioStreamPlayer).bus
		on_bus[bus] = (on_bus[bus] if on_bus.has(bus) else 0) + 1
	assert_eq(on_bus.get(Settings.BUS_AMBIENCE), 1, "the hall bed")
	assert_eq(on_bus.get(Settings.BUS_MUSIC), MusicDirector.PIECES.size() + 1, "the pieces and the hunt")
	assert_false(on_bus.has(Settings.BUS_SFX), "nothing of the score on the effects bus")


func _has_effect(bus_name: StringName, effect_class: String) -> bool:
	var index: int = AudioServer.get_bus_index(bus_name)
	for slot: int in AudioServer.get_bus_effect_count(index):
		if AudioServer.get_bus_effect(index, slot).get_class() == effect_class:
			return true
	return false


# ---------------------------------------------------------------- cow

func test_every_cow_sound_exists_is_mono_and_loads() -> void:
	for path: String in CowSfx.all_paths():
		var heard: AudioStreamWAV = load(path) as AudioStreamWAV
		assert_not_null(heard, path)
		if heard != null:
			assert_false(heard.stereo, path)
	assert_eq((load(CowSfx.CHASE_LOOP) as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)


func test_cow_one_shots_play_in_the_world_without_repeating() -> void:
	# What an earlier test left in the air counts against the limit of sounds at once.
	for ringing: Node in get_tree().get_nodes_in_group(CowSfx.GROUP):
		ringing.free()
	var last: String = ""
	for _call: int in 6:
		var speaker: AudioStreamPlayer3D = CowSfx.play_roar(Vector3(1.0, 2.0, 3.0))
		assert_not_null(speaker)
		assert_true(speaker.is_in_group(CowSfx.GROUP))
		assert_eq(speaker.bus, Settings.BUS_SFX)
		assert_almost_eq(speaker.global_position, Vector3(1.0, 2.0, 3.0), Vector3.ONE * 0.001)
		assert_ne(speaker.stream.resource_path, last)
		last = speaker.stream.resource_path
		speaker.queue_free()
	for call: Callable in [CowSfx.play_idle, CowSfx.play_alert, CowSfx.play_transform, CowSfx.play_kill_hit]:
		var made: AudioStreamPlayer3D = call.call(Vector3.ZERO) as AudioStreamPlayer3D
		assert_not_null(made)
		made.queue_free()


func test_the_chase_loop_follows_its_node_once_and_fades_away() -> void:
	var cow: Node3D = autofree(Node3D.new())
	add_child(cow)
	var loop: AudioStreamPlayer3D = CowSfx.play_chase_loop(cow)
	assert_not_null(loop)
	assert_eq(loop.get_parent(), cow)
	assert_eq(CowSfx.play_chase_loop(cow), loop, "a second call keeps the same loop")
	CowSfx.stop_chase_loop(cow)
	assert_true(loop.has_meta(&"stopping"))
	var again: AudioStreamPlayer3D = CowSfx.play_chase_loop(cow)
	assert_ne(again, loop, "a new chase while the old one fades starts a fresh loop")
	CowSfx.stop_chase_loop(cow)
	await wait_seconds(CowSfx.CHASE_FADE_OUT + 0.3)
	assert_null(cow.get_node_or_null(CowSfx.LOOP_NAME), "faded out and freed")
	assert_eq(cow.get_child_count(), 0, "every old loop was freed too")
	CowSfx.stop_chase_loop(cow)
	CowSfx.stop_chase_loop(null)
	assert_null(CowSfx.play_chase_loop(null))
