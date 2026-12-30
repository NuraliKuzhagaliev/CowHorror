extends GutTest
## The ride through the field in the real levels (`FieldRide`, `FieldClaws`, `FieldPresence`, `FieldRoute`): the same track on
## both maps, she stands over whoever keeps still and takes whoever does not, her claws and her head are where the scene
## wants them, nothing of her is heard by accident, the bike is led back, and the hunt goes over the cut.

const STEP: float = 0.05
const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"
const FARM: String = "res://levels/farmstead/farmstead.tscn"

var _metres: Array[float] = []


func _level(path: String) -> Node3D:
	var level: Node3D = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	(level.get(&"story") as Node).set_physics_process(false)
	await wait_physics_frames(4)
	return level


func _ride_of(level: Node3D) -> FieldRide:
	return level.get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide


func _player(number: int = 1) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = str(number)
	add_child_autofree(player)
	player.set_physics_process(false)
	return player


## Quiet before the last act, still under her, all they can when she comes.
static func _wise(ride: FieldRide, _index: int) -> float:
	match ride.hunt.act:
		FieldHunt.Act.CHASE, FieldHunt.Act.SILENCE:
			return FieldHunt.FULL
		FieldHunt.Act.HUSH, FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE:
			return 0.0
	return 2.8


## Moves everybody along the track as `pace` says, the host's tick, her body and her claws in step with it, until `until`.
func _go(ride: FieldRide, team: Array[Player], pace: Callable, until: Callable, limit: float = 90.0) -> float:
	ride.cow.set_physics_process(false)
	var time: float = 0.0
	while time < limit and not until.call():
		time += STEP
		for index: int in team.size():
			if team[index].is_dead:
				continue
			_metres[index] += float(pace.call(ride, index)) * STEP
			team[index].global_position = ride.ground(Vector2(_metres[index], 0.0)) + Vector3.UP * 0.1
			team[index]._update_head()
		ride.tick(STEP, team)
		ride.cow.advance(STEP)
		if ride.cow.visible:
			ride.cow.global_position.y = ride.ground(ride.route.project(ride.cow.global_position)).y
		if ride.claws != null:
			ride.claws._process(STEP)
		ride.presence._process(STEP)
	return time


func _put(ride: FieldRide, team: Array[Player], first: float, apart: float = 1.8) -> void:
	_metres.clear()
	for index: int in team.size():
		_metres.append(first - apart * index)
		team[index].global_position = ride.ground(Vector2(_metres[index], 0.0)) + Vector3.UP * 0.1


func test_both_levels_have_the_same_track() -> void:
	var steppe: Node3D = await _level(STEPPE)
	var farm: Node3D = await _level(FARM)
	var here: FieldRoute = _ride_of(steppe).route
	var there: FieldRoute = _ride_of(farm).route
	assert_between(here.length(), 480.0, 600.0)
	assert_almost_eq(there.length(), here.length(), 0.5)
	for metre: float in [0.0, 120.0, 245.0, 380.0, 500.0]:
		var moved: Vector3 = FieldJoin.TO_FARM * here.at(Vector2(metre, 5.0))
		var other: Vector3 = there.at(Vector2(metre, 5.0))
		assert_lt(Vector2(moved.x - other.x, moved.z - other.z).length(), 0.5, "at %.0f m" % metre)
		assert_almost_eq(here.project(here.at(Vector2(metre, 5.0))), Vector2(metre, 5.0), Vector2.ONE * 0.6)


## The whole steppe side: folded in the corn while she listens, four claws round them, her head at the face, and gone.
func test_two_who_obey_ride_through_the_steppes_side() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var team: Array[Player] = [_player(1), _player(2)]
	watch_signals(ride)
	_put(ride, team, 6.0)
	ride.side_of_ride = 1.0
	ride.begin(team)
	assert_true(ride.is_on_the_way())
	assert_true(ride.cow.is_hushed, "no bell and no hooves of her own")
	assert_eq(ride.cow.collision_layer, 0, "nobody bumps into her between her legs")
	_go(ride, team, _wise, func() -> bool: return ride.hunt.act == FieldHunt.Act.LISTEN and ride.hunt.clock > 6.0)
	assert_lt(ride.claws._lift, 0.4, "folded into the corn")
	assert_true(ride.presence.is_in_group(MusicDirector.SILENCE))
	assert_does_not_have(ride.cow.voice.said, &"cow_bell")
	_go(ride, team, _wise, func() -> bool: return ride.hunt.act == FieldHunt.Act.OVER and ride.hunt.clock > 0.6)
	assert_eq(ride.act, FieldHunt.Act.OVER)
	# Round them: two behind the last, two before the first, on either side of the track.
	var tips: Array[Vector2] = []
	for index: int in 4:
		tips.append(ride.route.project(ride.claws.tip(index)))
	assert_lt(tips[FieldClaws.REAR_LEFT].x, _metres[1])
	assert_lt(tips[FieldClaws.REAR_RIGHT].x, _metres[1])
	assert_gt(tips[FieldClaws.FRONT_LEFT].x, _metres[0] + 2.0)
	assert_gt(tips[FieldClaws.FRONT_RIGHT].x, _metres[0] + 2.0)
	assert_lt(tips[FieldClaws.FRONT_LEFT].y, 0.0)
	assert_gt(tips[FieldClaws.FRONT_RIGHT].y, 0.0)
	_go(ride, team, _wise, func() -> bool: return ride.hunt.clock > 7.5)
	assert_gt(ride.claws.look, 0.95, "the head is down")
	assert_almost_eq(ride.claws._lift, FieldClaws.STOOPS, 0.3)
	assert_almost_eq(ride.hush_now(), 1.0, 0.01, "nothing is left of the night")
	_go(ride, team, _wise, func() -> bool: return ride.hunt.is_quiet())
	assert_true(ride.hunt.is_quiet())
	assert_false(ride.cow.visible, "she has gone after the whistle")
	assert_signal_not_emitted(ride, "caught")
	assert_has(ride.presence.heard, "whistle")
	assert_has(ride.presence.heard, "claw_far")
	assert_has(ride.presence.heard, "claw_near")
	assert_gt(ride.presence.heard.count("heart"), 5)
	assert_false(SteppeStory.is_time_for_the_farm(Vector2(330.0, 170.0), false), "never while she has two of them under her")
	assert_true(SteppeStory.is_time_for_the_farm(Vector2(225.0, 215.0), true))


## Her steps are heard only where she may be heard: none in the first silence, none in the last two seconds before the ring.
func test_the_silences_are_silent() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var team: Array[Player] = [_player()]
	_put(ride, team, 6.0)
	ride.begin(team)
	_go(ride, team, _wise, func() -> bool: return ride.hunt.act != FieldHunt.Act.SILENCE)
	for sound: String in ["claw_near", "stalks", "joint", "breath_in", "whistle"]:
		assert_eq(ride.presence.heard.count(sound), 1 if sound == "stalks" else 0, sound)
	_go(ride, team, _wise, func() -> bool: return ride.hunt.act == FieldHunt.Act.HUSH)
	var before: int = ride.presence.heard.size()
	_go(ride, team, _wise, func() -> bool: return ride.hunt.act != FieldHunt.Act.HUSH)
	# The claw that was in the air comes down; its leg may creak with it.
	var steps: Array[String] = ride.presence.heard.slice(before).filter(func(sound: String) -> bool: return sound != "joint")
	assert_lte(steps.size(), 1, "%s" % [steps])


## Who has a light on under her is hers; with a friend left she goes on after it.
func test_a_burning_lamp_gives_one_away() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var team: Array[Player] = [_player(1), _player(2)]
	var bike: Vehicle = level.get_node("Bike0") as Vehicle
	bike.set_physics_process(false)
	bike.seat(team[0])
	assert_true(ride.is_lit(team[0]), "the lamp of the bike")
	assert_false(ride.is_lit(team[1]))
	var taken: Array[Player] = []
	ride.caught.connect(func(who: Player) -> void: taken.append(who))
	_put(ride, team, 160.0)
	ride.begin(team, true)
	_go(ride, team, _wise, func() -> bool: return not taken.is_empty() or ride.hunt.act == FieldHunt.Act.WHISTLE)
	assert_eq(taken, [team[0]] as Array[Player])
	assert_true(ride.is_held)
	team[0].set_dead(true)
	ride.resume()
	assert_false(ride.is_held)
	_go(ride, team, _wise, func() -> bool: return ride.hunt.is_quiet())
	assert_eq(taken.size(), 1, "the other one kept still")


func test_the_light_key_puts_every_light_out_at_once() -> void:
	var level: Node3D = await _level(STEPPE)
	var player: Player = _player()
	var bike: Vehicle = level.get_node("Bike0") as Vehicle
	bike.seat(player)
	assert_true(bike.lamp.is_lit)
	assert_true(bike.press_light_key(player))
	assert_false(bike.lamp.is_lit)
	assert_false(_ride_of(level).is_lit(player))
	assert_true(bike.press_light_key(player))
	assert_true(bike.lamp.is_lit, "in the dark it comes on again")


## The rule comes with the key that obeys it, before anybody has been punished, and once more after the warning.
func test_the_whisper_brings_the_key_of_the_quiet_way() -> void:
	var level: Node3D = await _level(STEPPE)
	var story: SteppeStory = level.get(&"story") as SteppeStory
	var player: Player = _player()
	var told: Array[String] = []
	player.message_requested.connect(func(words: String) -> void: told.append(words))
	var hint: String = tr("FIELD_SOFT") % ControlBindings.label_of(&"crouch")
	for line: FieldHunt.Line in [FieldHunt.Line.SLOW, FieldHunt.Line.LIGHTS, FieldHunt.Line.HEARD]:
		story._on_field_line(line, 1)
	assert_eq(told, [hint, hint] as Array[String])


## The card says what gave them away; the first death is not "again".
func test_the_card_says_why() -> void:
	var level: Node3D = await _level(STEPPE)
	var story: SteppeStory = level.get(&"story") as SteppeStory
	story._kills = 1
	assert_eq(story._card_of_the_death(), "FIELD_DIED_CHASED", "on the road, the first time")
	story._kills = 2
	assert_eq(story._card_of_the_death(), "MSG_CAUGHT")
	story.field.begin([_player()] as Array[Player])
	var before: String = TranslationServer.get_locale()
	for cause: FieldHunt.Cause in FieldRide.CARDS:
		story.field.hunt.cause = cause
		assert_eq(story._card_of_the_death(), FieldRide.CARDS[cause])
		for code: String in ["en", "ru"]:
			TranslationServer.set_locale(code)
			assert_ne(tr(FieldRide.CARDS[cause]), FieldRide.CARDS[cause], code)
	TranslationServer.set_locale(before)


func test_what_is_loud() -> void:
	assert_eq(FieldRide.loudness_of(NoiseSystem.Kind.VOICE, 2.0), 0.0, "talking is not shouting")
	assert_gt(FieldRide.loudness_of(NoiseSystem.Kind.VOICE, 6.0), 0.0)
	assert_gt(FieldRide.loudness_of(NoiseSystem.Kind.ENGINE, BikeBell.NOISE[BikeBell.Voice.CALM]), 0.2, "the bell")
	assert_eq(FieldRide.loudness_of(NoiseSystem.Kind.FOOTSTEP, 12.0), 0.0)


## A torch in the hand finds her where it points; the hunt is told.
func test_a_beam_finds_her() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var player: Player = _player()
	var team: Array[Player] = [player]
	_put(ride, team, 90.0)
	ride.begin(team)
	ride.cow.global_position = ride.ground(Vector2(90.0, 9.0))
	var to: Vector3 = ride.cow.global_position - player.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	await wait_process_frames(2)
	assert_false(ride.finds_her(player), "without a light")
	player.flashlight.is_on = true
	assert_true(ride.finds_her(player))
	player.rotation.y += 1.0
	await wait_process_frames(2)
	assert_false(ride.finds_her(player), "past her")


## A claw stands across the track: the own wheel stops before it, and is free again when it is gone.
func test_the_bar_stops_the_wheel() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "TestBike"
	level.add_child(bike)
	bike.set_physics_process(false)
	var way: Vector3 = ride.route.way_at(160.0)
	bike.rotation.y = atan2(-way.x, -way.z)
	bike.global_position = ride.ground(Vector2(160.0, 0.0))
	ride._apply_event(FieldHunt.Kind.BAR, ride.ground(Vector2(161.7, 0.0)), 0, 0)
	bike.speed = 6.0
	ride._mind_the_bar(bike)
	assert_lt(bike.speed, 0.5)
	bike.rotation.y += PI
	bike.speed = 3.0
	ride._mind_the_bar(bike)
	assert_eq(bike.speed, 3.0, "back is free")
	ride._apply_event(FieldHunt.Kind.UNBAR, Vector3.ZERO, 0, 0)
	bike.rotation.y -= PI
	bike.speed = 6.0
	ride._mind_the_bar(bike)
	assert_eq(bike.speed, 6.0)
	bike.queue_free()


func test_the_handlebar_pulls_from_twelve_metres_and_firmly_from_twenty() -> void:
	assert_eq(FieldRide.pull_at(Vector2(100.0, 11.9), 100.0), 0.0)
	assert_between(FieldRide.pull_at(Vector2(100.0, -15.0), 100.0), 0.1, 0.6)
	assert_eq(FieldRide.pull_at(Vector2(100.0, 20.0), 100.0), 1.0)
	assert_eq(FieldRide.pull_at(Vector2(100.0, 0.0), 109.0), 0.0, "a little way back is no matter")
	assert_eq(FieldRide.pull_at(Vector2(100.0, 0.0), 120.0), 1.0, "riding back")


## Whatever the rider does with the handlebar, the bike comes round to the track.
func test_the_bike_is_led_back_to_the_track() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "TestBike"
	level.add_child(bike)
	bike.set_physics_process(false)
	for side: float in [-1.0, 1.0]:
		var place: Vector2 = Vector2(120.0, side * 8.0)
		var away: Vector3 = ride.route.way_at(120.0).rotated(Vector3.UP, -side * PI / 2.0)
		bike.rotation.y = atan2(-away.x, -away.z)
		var farthest: float = 0.0
		ride.set(&"_farthest", 0.0)
		for step: int in 400:
			bike.global_position = ride.ground(place)
			ride._lead_home(bike)
			bike.speed = 4.0
			# Steers away from the track all the time.
			var off: float = angle_difference(bike.rotation.y, atan2(-away.x, -away.z))
			bike.rotation.y += bike._turn_step(-clampf(off * 4.0, -1.0, 1.0), STEP)
			var moved: Vector3 = bike.global_position - bike.global_basis.z * bike.speed * STEP
			place = ride.route.project(moved)
			farthest = maxf(farthest, absf(place.y))
		assert_between(farthest, FieldRide.PULLS_FROM, 26.0, "side %.0f" % side)
	bike.queue_free()


# ---- the cut and the farm's side ------------------------------------------------------------------------------------------

func test_the_hunt_goes_over_the_cut_and_ends_at_the_fence() -> void:
	var hunt: FieldHunt = FieldHunt.new(1.0)
	hunt._enter(FieldHunt.Act.LULL)
	hunt.is_away = true
	FieldRide._on_the_way = hunt
	SeamlessCut.is_crossing = true
	var farm: Node3D = await _level(FARM)
	SeamlessCut.is_crossing = false
	var ride: FieldRide = _ride_of(farm)
	assert_true(ride.is_on)
	assert_eq(ride.hunt, hunt, "the same ride goes on")
	assert_false(ride.cow.visible, "they think that she is gone")
	assert_false((farm.get_node(^"Checkpoint0") as GatedCheckpoint).armed, "nobody is saved while she runs them")
	var team: Array[Player] = [_player()]
	_put(ride, team, 222.0)
	var end: FieldEnd = (farm.get(&"story") as FarmsteadStory)._field
	var taken: Array[Player] = []
	ride.caught.connect(func(who: Player) -> void: taken.append(who))
	_go(ride, team, _wise, func() -> bool: return ride.hunt.act == FieldHunt.Act.CHASE)
	assert_true(ride.cow.visible, "out of the corn behind them")
	assert_false(ride.cow.is_hushed, "she is heard now")
	assert_false(ride.presence.is_in_group(MusicDirector.SILENCE))
	assert_has(ride.presence.heard, "beep")
	assert_has(ride.presence.heard, "burst")
	assert_between(_metres[0], FieldHunt.CORN_ENDS, FieldHunt.CORN_ENDS + 25.0)
	var nearest: Array[float] = [INF]
	var how: Callable = func(on: FieldRide, index: int) -> float:
		nearest[0] = minf(nearest[0], _metres[0] - on.route.project(on.cow.global_position).x)
		return _wise(on, index)
	_go(ride, team, how, func() -> bool: return _metres[0] > FieldHunt.CORN_ENDS + 40.0)
	assert_between(nearest[0], 9.0, 21.0, "close behind")
	assert_eq(taken.size(), 0)
	# To the fence: the arrival takes her over.
	_metres[0] = ride.route.length() - 44.0
	team[0].global_position = ride.ground(Vector2(_metres[0], 0.0))
	end.tick(STEP, team)
	assert_false(end.is_on)
	assert_eq((farm.get(&"story") as FarmsteadStory)._chase.state, ArrivalChase.State.CHASE)
	assert_not_null(ride.claws, "on the same legs")
	assert_eq(ride.act, FieldHunt.Act.DONE)


## Whoever fell under her rides again from the checkpoint in the lull, in a saddle behind the last of the others.
func test_the_dead_ride_again_from_the_end_of_the_corn() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new()) as DeathDirector
	var service: CheckpointService = add_child_autofree(CheckpointService.new()) as CheckpointService
	service.reached.connect(func(_id: String) -> void: deaths.on_checkpoint(CheckpointService.spawn_of(service.last)))
	var hunt: FieldHunt = FieldHunt.new(1.0)
	hunt._enter(FieldHunt.Act.LULL)
	hunt.is_away = true
	FieldRide._on_the_way = hunt
	SeamlessCut.is_crossing = true
	var farm: Node3D = await _level(FARM)
	SeamlessCut.is_crossing = false
	var ride: FieldRide = _ride_of(farm)
	var riding: Array[Player] = [_player()]
	var fallen: Player = _player(2)
	deaths.kill(2)
	assert_true(fallen.is_dead)
	_put(ride, riding, FieldEnd.CHECKPOINT_FROM + 4.0)
	(farm.get(&"story") as FarmsteadStory)._field._mind_the_checkpoint(ride.spread(riding))
	assert_eq(service.last.get("checkpoint_id"), FieldEnd.CHECKPOINT)
	await wait_physics_frames(4)
	assert_false(fallen.is_dead)
	var saddle: Vehicle = Vehicle.of_peer(2, get_tree())
	assert_not_null(saddle, "not on foot in the corn")
	if saddle != null:
		assert_between(ride.route.project(saddle.global_position).x, FieldEnd.CHECKPOINT_FROM - 10.0, FieldEnd.CHECKPOINT_FROM + 4.0)


## Just after the cut the host may still see another player where they were in the steppe, which is deep in the corn on the
## farm's map: she must not come for them there and leave the ride.
func test_the_guard_of_the_farm_leaves_the_ride_alone() -> void:
	var player: Player = _player()
	FieldRide._on_the_way = FieldHunt.new()
	SeamlessCut.is_crossing = true
	var farm: Node3D = await _level(FARM)
	SeamlessCut.is_crossing = false
	var story: FarmsteadStory = farm.get(&"story") as FarmsteadStory
	player.global_position = Vector3(308.0, 1.6, 253.0)
	story.tick(STEP)
	assert_false((farm.get(&"hunters") as FarmHunters).is_hunting())
	assert_true(_ride_of(farm).is_on)
	# Without the ride she would.
	story._field.stop()
	var hunters: FarmHunters = farm.get(&"hunters") as FarmHunters
	hunters.stage.cut_to(_ride_of(farm).ground(Vector2(220.0, 17.0)), player.global_position)
	story.tick(STEP)
	assert_true((farm.get(&"hunters") as FarmHunters).is_hunting())


## Without a ride from the steppe (Continue, a retry on the farm) the field's part does not start.
func test_the_farm_alone_has_no_hunt() -> void:
	var farm: Node3D = await _level(FARM)
	assert_false(_ride_of(farm).is_on)
	assert_true((farm.get_node(^"Checkpoint0") as GatedCheckpoint).armed)


## Her steps in the chase, a dozen sounds a second, never cut off the corn bursting, the stab or the earth.
func test_her_steps_do_not_cut_off_the_big_sounds() -> void:
	var level: Node3D = await _level(STEPPE)
	var presence: FieldPresence = _ride_of(level).presence
	var said: Array[String] = ["burst", "stab", "earth"]
	for sound: String in said:
		presence._play(sound, Vector3.UP)
	var before: Array[AudioStream] = []
	for speaker: AudioStreamPlayer3D in presence._big_voices:
		before.append(speaker.stream)
	for step: int in 40:
		presence._play("claw_near", Vector3.UP)
		presence._play("stalks", Vector3.UP)
	for index: int in FieldPresence.BIG_VOICES:
		assert_eq(presence._big_voices[index].stream, before[index])
		assert_string_contains(before[index].resource_path, said[index])
		assert_true(presence._big_voices[index].playing, said[index])


func test_every_sound_has_its_file_and_its_level() -> void:
	for path: String in FieldSfx.all_paths():
		assert_true(ResourceLoader.exists(path), path)
	for sound: String in FieldSfx.SETS:
		if sound != "heart":
			assert_true(FieldSfx.SPECS.has(sound), sound)


## Loudest 400 ms of the files (LUFS, tools/audio_measure.py): a step beside them, one far behind them, the first crack, the
## chain of a quiet ride (VehicleRideSound), the night. The ear has to tell near from far, and all of it from the chain.
func test_the_ear_can_tell_near_from_far() -> void:
	var slow: float = FieldPresence.step_level(0.45)
	var beside: float = -13.0 + FieldSfx.gain_at("claw_near", 6.0, slow)
	var behind: float = -19.0 + FieldSfx.gain_at("claw_far", 24.5, slow)
	var chain: float = -18.4 + lerpf(VehicleRideSound.CHAIN_DB.x, VehicleRideSound.CHAIN_DB.y, 2.8 / 6.5)
	var crack: float = -19.0 + FieldSfx.gain_at("claw_far", 17.5, 10.0)
	gut.p("beside %.1f, behind %.1f, crack %.1f, chain %.1f" % [beside, behind, crack, chain])
	assert_gt(beside, behind + 10.0)
	assert_gt(behind, chain + 6.0)
	assert_gt(crack, chain + 10.0)
	assert_between(-20.0 + FieldSfx.gain_at("whistle_far", FieldPresence.WHISTLE_FROM), -26.0, -22.0, "from the farm, not from beside them")
	# The night goes, layer by layer.
	assert_almost_eq(RiversideAmbience.hushed(0.0, 0.0, RiversideAmbience.HUSH_NIGHT), 0.0, 0.01)
	assert_between(RiversideAmbience.hushed(0.0, 0.4, RiversideAmbience.HUSH_NIGHT), -18.0, -10.0)
	assert_eq(RiversideAmbience.hushed(0.0, 0.4, RiversideAmbience.HUSH_WIND), 0.0, "the bed of the night first")
	assert_eq(RiversideAmbience.hushed(0.0, 1.0, RiversideAmbience.HUSH_WIND), RiversideAmbience.SILENT_DB)


func test_every_line_is_there_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	for line: FieldHunt.Line in ChapterOneTalks.FIELD:
		for beat: Array in ChapterOneTalks.FIELD[line]:
			for code: String in ["en", "ru"]:
				TranslationServer.set_locale(code)
				var key: String = str(beat[1])
				var is_there: bool = [key, key + "_S", key + "_G"].any(func(one: String) -> bool: return tr(one) != one)
				assert_true(is_there, "%s in %s" % [key, code])
	TranslationServer.set_locale(before)
