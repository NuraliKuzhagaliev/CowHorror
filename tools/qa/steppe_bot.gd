extends RefCounted
## What the QA bot does on the steppe road (chapter 1 after the time skip, map set v15; not shipped). `Scenarios` hands
## over its own scenarios of this level: the way from the first light of the ride to the corn of the farm, alone or in
## two copies, the parts of it from a jump, and places to look at.

const LEVEL: int = 13
## The way on from the bikes: the road, the turn, down to the corn; then along the track of the field (`along_the_field`).
const TO_THE_TURN: Array[Vector3] = [Vector3(200.0, 7.0, -3.6), Vector3(226.0, 7.0, -4.2), Vector3(250.0, 7.0, -4.9), Vector3(274.0, 6.9, -4.8), Vector3(291.0, 6.8, -3.6)]
const DOWN_TO_THE_CORN: Array[String] = ["path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04"]
const DOWN_TO_THE_TREE: Array[String] = ["marker_slide_down_04", "marker_slide_bottom_04", "marker_friend_path_03"]
## Seconds between two pictures of a long part.
const EVERY: float = 8.0
## Where `the_recording` begins: so far before the thorns (metres).
const LAST_METRES: float = 75.0

var bot: Node
var scenarios: RefCounted


func jump() -> SteppeStory:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_go_to_level", LEVEL)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	return bot.story() as SteppeStory


func marks(names: Array) -> Array:
	return names.map(func(name_: String) -> Vector3: return bot.marker(name_))


## The track of the field from this metre on, to the end of it on either map.
func along_the_field(from: float) -> Array:
	var ride: FieldRide = bot.level().get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide
	return range(ceili(from), ceili(ride.route.length()), 8).map(func(metre: int) -> Vector3: return ride.route.at(Vector2(metre, 0.0)))


## Once a second: where she is in the field, and what she is about.
func watch_the_field() -> Timer:
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var ride: FieldRide = bot.level().get_node_or_null(NodePath(FieldRide.NODE_NAME)) as FieldRide if bot.level() != null else null
		if ride == null or bot.player() == null:
			return
		var me: Vector2 = ride.route.project(bot.player().global_position)
		var she: Vector2 = ride.route.project(ride.cow.global_position)
		if ride.cow.visible and ride.cow.leg_length > 0.0 and absf(she.x - me.x) < 25.0:
			bot.shot("field")
		if not ride.is_on:
			# The second copy knows only what it is shown.
			bot.log_("FIELD seen: %.0f m; she %s %.0f ahead, %.0f beside, legs %.1f" % [me.x, ride.cow.visible, she.x - me.x, she.y, ride.cow.leg_length])
			return
		bot.log_("FIELD %.0f m, %.1f beside, %.1f m/s; she %.0f ahead, %.0f beside, %s %.1f s, closeness %.2f" % [me.x, me.y, bot.player().vehicle.speed if bot.player().vehicle != null else 0.0, she.x - me.x, she.y,
			FieldHunt.Act.keys()[ride.hunt.act], ride.hunt.clock, ride.hunt.closeness]))
	bot.add_child(timer)
	return timer


## His way along the road, `side` metres to the right of it.
func road(s: SteppeStory, side: float = 0.0) -> Array:
	return s.road_way().slice(1).map(func(at: Vector3) -> Vector3: return at + Vector3(0.0, 0.0, side))


func _phase_is(s: SteppeStory, phase: SteppeStory.Phase, seconds: float) -> bool:
	return await bot.wait_for(func() -> bool: return is_instance_valid(s) and s.phase >= phase, seconds, SteppeStory.Phase.find_key(phase))


# ---- alone, from the ride to the farm -----------------------------------------------------------------------

## `until` ends it early: ride, tape, reveal.
func whole() -> void:
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	var s: SteppeStory = bot.story() as SteppeStory
	await ride(s)
	if bot.until == "ride":
		await bot.wait(1.0)
		return
	await repair(s)
	await scream(s)
	await take_camera(s)
	await tape(s)
	if bot.until == "tape":
		return
	await back_to_the_bikes(s)
	if bot.until == "reveal":
		return
	await chase(s)


func ride(s: SteppeStory) -> void:
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	await bot.wait(1.0)
	bot.log_("seated: %s" % [bot.player().vehicle != null])
	bot.shot("start")
	scenarios._shots_while(s, SteppeStory.Phase.RIDE, EVERY * 1.5, "ride")
	_measure_his_height(s)
	_watch_the_swarm(s)
	_kill_the_light(s)
	await bot.go(road(s), 3.0, false, func() -> bool: return s.events.state > RoadEvents.State.WAITING, 40.0)
	await bot.wait_for(func() -> bool: return not is_instance_valid(s) or s.events.state >= RoadEvents.State.GOING_OUT, 60.0, "lights on again")
	await bot.go(road(s).filter(func(at: Vector3) -> bool: return at.x > bot.player().global_position.x + 3.0), 3.0, false,
		func() -> bool: return s.phase > SteppeStory.Phase.RIDE, 20.0)
	await _phase_is(s, SteppeStory.Phase.STOP, 60.0)
	bot.log_("fog %.2f, sees %.0f m, bike flat: %s" % [s.fog.level, RoadFog.sight_at(s.fog.level), s.thorns.bikes_here().map(func(b: Vehicle) -> bool: return b.tyres.is_flat())])
	bot.shot("stopped")


## An evening that began by the river goes on from the locusts to the end of his tape.
func on_to_the_tape(s: SteppeStory) -> void:
	_kill_the_light(s)
	await bot.go(road(s).filter(func(at: Vector3) -> bool: return at.x > bot.player().global_position.x + 3.0), 3.0, false,
		func() -> bool: return s.events.state > RoadEvents.State.WAITING, 60.0)
	await bot.wait_for(func() -> bool: return not is_instance_valid(s) or s.events.state >= RoadEvents.State.GOING_OUT, 60.0, "lights on again")
	await bot.go(road(s).filter(func(at: Vector3) -> bool: return at.x > bot.player().global_position.x + 3.0), 3.0, false,
		func() -> bool: return s.phase > SteppeStory.Phase.RIDE, 40.0)
	await _phase_is(s, SteppeStory.Phase.STOP, 60.0)
	await repair(s)
	await scream(s)
	await take_camera(s)
	await tape(s)


## Pictures of the swarm at the fence, close together: it holds them there for some seconds.
func _watch_the_swarm(s: SteppeStory) -> void:
	await bot.wait_for(func() -> bool: return is_instance_valid(s) and bot.player().global_position.x > -175.0, 90.0, "the swarm")
	while is_instance_valid(s) and bot.player().global_position.x < -120.0:
		bot.shot("swarm")
		await bot.wait(1.2)


## At the bus stop: the lamp of the bike goes out when he asks for it, and on again when he shouts.
func _kill_the_light(s: SteppeStory) -> void:
	await bot.wait_for(func() -> bool: return is_instance_valid(s) and s.events.state >= RoadEvents.State.ASKED, 180.0, "the bus stop")
	bot.shot("bus_stop_asked")
	await bot.wait(4.0)
	await bot.tap(&"headlights")
	bot.log_("DARK lamp lit %s, state %s" % [bot.player().vehicle.lamp.is_lit, RoadEvents.State.keys()[s.events.state]])
	var dead: int = 0
	while is_instance_valid(s) and s.events.state <= RoadEvents.State.DARK:
		await bot.wait(0.2)
		if s.lamps.out.size() > dead:
			dead = s.lamps.out.size()
			bot.log_("DARK %.1f: %d lamps dead, hush %.1f, sees %.0f m" % [s.events.clock, dead, s.events.hush, RoadFog.sight_at(s.fog.level * (1.0 - s.fog.cleared))])
	bot.shot("bus_stop_after")
	await bot.tap(&"headlights")
	while is_instance_valid(s) and s.phase == SteppeStory.Phase.RIDE:
		await bot.wait(0.2)
		if s.lamps.out.size() > dead:
			dead = s.lamps.out.size()
			var last: float = s.lamps.posts[s.lamps.out.keys()[-1]].global_position.x
			bot.log_("DARK the lamp at %.0f, %.0f m from me" % [last, last - bot.player().global_position.x])


## How far his wheels are from the ground on the whole ride.
func _measure_his_height(s: SteppeStory) -> void:
	var worst: float = 0.0
	var samples: int = 0
	while is_instance_valid(s) and s.phase == SteppeStory.Phase.RIDE:
		await bot.wait(0.25)
		if not is_instance_valid(s) or s.loss == null:
			break
		var at: Vector3 = s.friend.global_position
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 8.0, 1)
		var hit: Dictionary = s.friend.get_world_3d().direct_space_state.intersect_ray(query)
		# Not the ground: himself, a player or a bike beside him.
		while not hit.is_empty() and not hit["collider"] is StaticBody3D or hit.get("collider") is AnimatableBody3D:
			query.exclude = query.exclude + [hit["rid"]]
			hit = s.friend.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			bot.log_("HEIGHT no ground under him at %s" % at)
			continue
		var off: float = absf(at.y - (hit["position"] as Vector3).y)
		if off > 0.1:
			bot.log_("HEIGHT %.3f m at %s over %s" % [off, at.snapped(Vector3.ONE * 0.1), (hit["collider"] as Node).get_path()])
		worst = maxf(worst, off)
		samples += 1
	bot.log_("HEIGHT Arman at most %.3f m off the ground in %d samples" % [worst, samples])


## He leaves at once; the tyres are mended as quickly as one can, and he is behind the tree before that.
func repair(s: SteppeStory) -> void:
	var stopped: int = Time.get_ticks_msec()
	_watch_him(s, stopped)
	_wave_at_him(s)
	if bot.until == "watch":
		for index: int in 10:
			bot.look_at_point(s.friend.global_position + Vector3.UP)
			bot.shot("he_leaves_%d" % index)
			await bot.wait(1.0)
	await _phase_is(s, SteppeStory.Phase.REPAIR, 30.0)
	await bot.wait(0.4)
	if not s.thorns.spare.dormant:
		await _fetch(s.thorns.spare)
	bot.log_("tape in the team: %s" % ThornStop.has_tape(Graybox.players(bot.get_tree())))
	for bike: Vehicle in s.thorns.bikes_here():
		await _mend(bike)
	bot.log_("STOP mended %.1f s after the stop" % ((Time.get_ticks_msec() - stopped) / 1000.0))
	await _phase_is(s, SteppeStory.Phase.MENDED, 30.0)
	bot.log_("tape after the repair: %s" % ThornStop.has_tape(Graybox.players(bot.get_tree())))


## He turns round at the edge of the fog: a hand for his last shot.
func _wave_at_him(s: SteppeStory) -> void:
	await bot.wait_for(func() -> bool: return is_instance_valid(s) and s.goodbye.step >= ArmanGoodbye.Step.FILMS, 60.0, "the last shot")
	await bot.wait(0.8)
	bot.log_("WAVE %s, he is %.0f m off" % [bot.player().signals.wave(), s.friend.global_position.distance_to(bot.player().global_position)])
	await bot.wait(5.0)
	bot.log_("WAVE seen from %s, frames %s, heard %s" % [s.goodbye.waved, s.footage.counts(), s.narrator.heard.slice(-3)])


## When he gets behind the trunk, and pictures of him walking off as the player sees it.
func _watch_him(s: SteppeStory, stopped: int) -> void:
	for index: int in 40:
		await bot.wait(0.5)
		if not is_instance_valid(s) or float(s.get(&"_behind_for")) >= 0.0:
			break
		if index % 2 == 0:
			bot.log_("STOP he is %.1f m from my eyes, fog %.2f sees %.0f m" % [
				s.friend.global_position.distance_to(bot.player().global_position), s.fog.cleared, RoadFog.sight_at(s.fog.level * (1.0 - s.fog.cleared))])
	bot.log_("STOP he is behind the tree %.1f s after the stop" % ((Time.get_ticks_msec() - stopped) / 1000.0))


func _fetch(item: WorldItem) -> void:
	await bot.go([item.global_position], 1.0)
	for attempt: int in 6:
		bot.look_at_point(item.global_position)
		await bot.wait(0.3)
		if attempt == 0:
			bot.shot("spare_tape")
		await bot.tap(&"interact")
		await bot.wait(0.4)
		if item.state == WorldItem.State.HELD:
			return
		await bot.go([item.global_position], 0.7, false, Callable(), 1.0)
	bot.log_("COULD NOT TAKE THE TAPE, prompt %s" % bot._prompt())


## Six seconds on the knees with the button held: the tape, then the pump.
func _mend(bike: Vehicle) -> void:
	if not bike.tyres.is_flat():
		return
	var beside: Vector3 = bike.global_position + bike.global_basis.x * 1.3
	await bot.go([beside], 0.6, false, Callable(), 4.0)
	var began: int = Time.get_ticks_msec()
	for attempt: int in 4:
		bot.look_at_point(bike.tyres.global_position + Vector3.DOWN * 0.15)
		await bot.wait(0.3)
		bot.key(&"interact", true)
		await bot.wait(1.2)
		bot.shot("mending_tape")
		await bot.wait_for(func() -> bool: return bike.tyres.state != BikeTyres.State.FLAT, 4.0, "the tape, prompt %s" % bot._prompt())
		await bot.wait(1.0)
		bot.shot("mending_pump")
		await bot.wait_for(func() -> bool: return not bike.tyres.is_flat(), 4.0, "the pump, prompt %s" % bot._prompt())
		bot.key(&"interact", false)
		await bot.wait(0.3)
		if not bike.tyres.is_flat():
			break
	bot.look_at_point(bike.global_position + Vector3.UP * 0.4)
	await bot.wait(0.3)
	bot.shot("mended")
	bot.log_("%s: %s after %.1f s" % [bike.name, BikeTyres.State.find_key(bike.tyres.state), (Time.get_ticks_msec() - began) / 1000.0])


## Round the bike to a place from which its tyre can be worked at; the bike lies at any angle and the other one may be in the way.
func _kneel_by(bike: Vehicle, side: float) -> bool:
	for place: Vector3 in [Vector3(1.3 * side, 0.0, 0.0), Vector3(1.1 * side, 0.0, 0.7), Vector3(1.1 * side, 0.0, -0.7), Vector3(0.0, 0.0, 1.7), Vector3(0.0, 0.0, -1.7)]:
		await bot.go([bike.global_transform * place], 0.5, false, Callable(), 3.0)
		for height: float in [-0.15, 0.1, 0.35]:
			bot.look_at_point(bike.tyres.global_position + Vector3.UP * height)
			await bot.wait(0.25)
			if bot._prompt() == BikeTyres.PROMPTS[BikeTyres.State.FLAT] or bot._prompt() == BikeTyres.PROMPTS[BikeTyres.State.TAPED]:
				return true
	return false


## Two at the same tyre: the host begins a second later than the guest; how long it takes from then is in the log.
func _mend_by_two(s: SteppeStory, is_host: bool) -> void:
	for bike: Vehicle in s.thorns.bikes_here():
		if not bike.tyres.is_flat():
			continue
		var there: bool = await _kneel_by(bike, 1.0 if is_host else -1.0)
		bot.log_("TWO at %s: a place %s, prompt %s, at %s" % [bike.name, there, bot._prompt(), bot._where()])
		# Both look at the same clock: the work begins together at the next full ten seconds.
		await bot.wait(10.0 - fmod(Time.get_unix_time_from_system(), 10.0))
		var began: int = Time.get_ticks_msec()
		bot.key(&"interact", true)
		await bot.wait(1.0)
		bot.shot("mending_by_two")
		await bot.wait_for(func() -> bool: return not bike.tyres.is_flat(), 12.0, "the tyre by two, prompt %s" % bot._prompt())
		bot.key(&"interact", false)
		bot.log_("TWO %s is %s after %.1f s (alone %.1f)" % [bike.name, BikeTyres.State.find_key(bike.tyres.state), (Time.get_ticks_msec() - began) / 1000.0, BikeTyres.SECONDS])
		await bot.wait(1.0)


## The scream out of the fog, and the way down to the tree.
func scream(s: SteppeStory) -> void:
	bot.look_at_point(s.friend.global_position + Vector3.UP)
	await bot.wait(0.3)
	bot.shot("fog_before_the_scream")
	await _phase_is(s, SteppeStory.Phase.SCREAM, 40.0)
	bot.shot("scream")
	await _phase_is(s, SteppeStory.Phase.SEARCH, 30.0)
	await scenarios.light_up()
	await bot.wait(SteppeStory.FOG_OPENS)
	bot.look_at_point(SteppeStory.TRUNK + Vector3.UP * 2.0)
	await bot.wait(0.3)
	bot.shot("the_tree_from_the_bikes")
	await bot.go(marks(DOWN_TO_THE_TREE) + [s.loss.beside(1.2, -0.6)], 1.0, true)
	for view: Array in [["remains", s.loss.beside(0.2, 0.8)], ["camera", s.loss.camera_rest().origin], ["cloth", s.loss.beside(TreeLoss.CLOTH_ASIDE, TreeLoss.CLOTH_ON)]]:
		bot.look_at_point(view[1] as Vector3)
		await bot.wait(0.5)
		bot.shot("tree_" + (view[0] as String))
	bot.log_("heard: %s" % [s.narrator.heard.slice(-5)])
	# A lamp of the bot's own: what lies there is hard to see in the dark.
	var lamp: OmniLight3D = OmniLight3D.new()
	bot.level().add_child(lamp)
	lamp.global_position = s.loss.camera_rest().origin + Vector3.UP * 1.6
	lamp.omni_range = 5.0
	bot.look_at_point(s.loss.camera_rest().origin)
	await bot.wait(0.5)
	bot.shot("tree_lit")
	bot.look_at_point(s.bush.global_position + Vector3.UP * 0.8)
	await bot.wait(0.4)
	bot.shot("bushes")
	lamp.queue_free()


func take_camera(s: SteppeStory) -> bool:
	var at: Vector3 = s.clues.camera_at
	await bot.go([at], 1.3)
	for attempt: int in 10:
		bot.look_at_point(at)
		await bot.frames_(6)
		if bot._prompt() == RoadClues.PROMPT:
			bot.shot("camera_prompt")
			await bot.tap(&"interact")
			await bot.wait(0.3)
			if s.phase != SteppeStory.Phase.SEARCH:
				await bot.wait(0.6)
				bot.shot("camera_lifted")
				return true
		await bot.go([at], 1.2 - attempt * 0.1, false, Callable(), 1.0)
	bot.log_("CAMERA NOT TAKEN: at %s camera %s prompt %s phase %d" % [bot._where(), at, bot._prompt(), s.phase])
	bot.shot("no_camera")
	return false


## Whoever has the camera opens his last recording, the first file of the first folder; the others come up and look.
func gather_round(s: SteppeStory) -> void:
	for attempt: int in 40:
		if s.phase != SteppeStory.Phase.GATHER:
			return
		var circle: TapeCircle = s.circle
		if circle.holds(bot.player()):
			if circle.browser != null and circle.browser.by_itself != CameraBrowser.ByItself.NO:
				bot.log_("CIRCLE by itself: %s at %s" % [CameraBrowser.ByItself.find_key(circle.browser.by_itself), circle.browser.current().id if circle.browser.current() != null else &""])
				bot.shot("by_itself_%s" % str(CameraBrowser.ByItself.find_key(circle.browser.by_itself)).to_lower())
				if circle.browser.by_itself == CameraBrowser.ByItself.SHOWS_THE_LIGHTS:
					await bot.wait(0.8)
					continue
			if circle.is_complete():
				bot.shot("circle_complete")
				await bot.tap(&"interact")
		elif circle.is_on() and not circle.has_in(bot.player().get_multiplayer_authority()):
			var carrier: Player = circle._player(circle.holder)
			await bot.go([carrier.global_position], 1.3, false, Callable(), 2.0)
			bot.look_at_point(carrier.global_position + Vector3.UP * TapeCircle.ZONE_AT)
			await bot.wait(0.2)
			if bot._prompt() == TapeCircle.PROMPT:
				await bot.tap(&"interact")
		await bot.wait(0.8)
	bot.log_("CIRCLE holder %d, %d of %d" % [s.circle.holder, s.circle.here, s.circle.needed])


func tape(s: SteppeStory) -> void:
	await gather_round(s)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.TAPE, 30.0, "TAPE (they have gathered)")
	scenarios._save_footage(s)
	for index: int in 20:
		if s.phase != SteppeStory.Phase.TAPE:
			break
		bot.shot("tape_%02d" % index)
		await bot.wait(1.7)
	await _phase_is(s, SteppeStory.Phase.PHONE, 60.0)
	bot.shot("fear")
	await bot.wait_for(func() -> bool: return s.talk.is_over(), 30.0, "somebody thinks of the phones")
	if bot.player().pocket_light.is_reading:
		await bot.tap_key(scenarios._key_of(&"phone"))
	await bot.wait(0.5)
	bot.shot("phone_hint")
	await bot.tap_key(scenarios._key_of(&"phone"))
	await bot.wait(0.6)
	bot.shot("no_signal")
	await _phase_is(s, SteppeStory.Phase.AFTER, 60.0)
	bot.log_("the camcorder is an item: %s; on the reel: %s" % [not s.clues.item.dormant, ArmanReel.count(ArmanReel.BEHIND_THE_TREE)])
	await _fetch(s.clues.item)
	bot.shot("camcorder_in_hand")
	await look_at_the_files()


## One click of the left mouse button.
func _use() -> void:
	for down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		Input.parse_input_event(click)
		await bot.frames_(4)


## The camcorder in the hands with a recording on it, and its files.
func files() -> void:
	var s: SteppeStory = await jump()
	await _at_the_bikes(s)
	bot.teleport(bot.marker("marker_tree_evidence") + Vector3(-1.0, 0.5, -2.0))
	s.set_state({"phase": int(SteppeStory.Phase.AFTER)})
	await bot.wait(0.5)
	var frames: Array = []
	for index: int in 20:
		var image: Image = bot.get_viewport().get_texture().get_image()
		image.resize(160, 120)
		frames.append(image.save_png_to_buffer())
		bot.player().turn_view(0.06, 0.0)
		await bot.frames_(2)
	ArmanReel.keep(ArmanReel.BEHIND_THE_TREE, frames)
	await _fetch(s.clues.item)
	await bot.wait(0.5)
	bot.shot("files_hint")
	s.set_physics_process(false)
	await look_at_the_files()


## The files on the camcorder: the list, his last recording, a photo, a damaged file, the last row.
func look_at_the_files() -> void:
	bot.player().inventory.ask_take_out((bot.story() as SteppeStory).clues.item)
	await bot.wait(1.6)
	bot.log_("in the hands: %s" % [bot.player().inventory.held_item() != null])
	bot.shot("camcorder_in_hand")
	await _use()
	await bot.wait(0.6)
	bot.shot("files_folders")
	await _use()
	await bot.wait(0.6)
	bot.shot("files_list")
	await _use()
	await bot.wait(6.0)
	bot.shot("files_video")
	for index: int in 8:
		await bot.tap(&"move_right")
		await bot.wait(0.15)
	await bot.wait(0.4)
	bot.shot("files_photo")
	await _use()
	for index: int in 9:
		await bot.tap(&"move_back")
		await bot.wait(0.15)
	bot.shot("files_list_end")
	await _use()
	await bot.wait(0.4)
	bot.shot("files_damaged")
	await _use()
	await bot.wait(0.2)
	await bot.tap_key(KEY_ESCAPE)
	bot.log_("after the files: locked %s" % bot.player().input_locked)
	if bot.until == "tape":
		await _through_the_lens()
	# The camera away, the flashlight out: nobody walks in the pitch dark.
	bot.player().inventory.ask_put_away()
	await bot.wait(0.4)
	var light: Flashlight = bot.player().get_node(^"%Flashlight") as Flashlight
	if not light.is_on:
		await bot.tap(&"flashlight")


func back_to_the_bikes(s: SteppeStory) -> void:
	await bot.wait(3.0)
	await bot.go(marks(["marker_friend_path_03", "marker_slide_bottom_04", "marker_climb_up_04", "marker_slide_down_04", "marker_group_wait"]),
		1.5, true, func() -> bool: return s.phase >= SteppeStory.Phase.REVEAL)
	await _phase_is(s, SteppeStory.Phase.REVEAL, 70.0)
	for index: int in 15:
		await bot.wait(0.6)
		bot.shot("reveal_%.1f" % s.reveal.clock)
		bot.log_("reveal %.1f: legs %.1f, cleared %.2f, tentacles %s, %.0f m away" % [s.reveal.clock, s.cow.leg_length, s.fog.cleared,
			s.cow.is_in_tentacle_form(), s.cow.global_position.distance_to(bot.player().global_position)])
	await _phase_is(s, SteppeStory.Phase.WALK, 10.0)


## Onto a bike and away. `until=stop`: stands still on the road (she should get him); `until=film`: a camera sees both,
## `until=bump`: a second lost at the turn.
func chase(s: SteppeStory) -> void:
	await bot.mount()
	var film: Camera3D = scenarios._film_camera(s) if bot.until == "film" else null
	await bot.wait_for(func() -> bool: return s.chase.is_on(), 20.0, "the chase")
	var timer: Timer = Timer.new()
	timer.wait_time = 0.33 if bot.until == "bump" else 1.0
	timer.timeout.connect(_report_chase.bind(s))
	bot.add_child(timer)
	timer.start()
	var over: Callable = func() -> bool: return not is_instance_valid(s) or bool(s.get(&"_restarting")) or s.phase == SteppeStory.Phase.DONE
	await bot.go([TO_THE_TURN[0]], 3.0, false, over, 15.0)
	if bot.until == "stop":
		bot.release_all()
		await bot.wait_for(over, 10.0, "caught")
		bot.shot("caught")
		await bot.wait_for(func() -> bool: return not bool(s.get(&"_restarting")), 30.0, "back on the feet")
		await bot.wait(1.5)
		bot.look_at_point(bot.marker("marker_cow_lock_look"))
		await bot.wait(0.4)
		bot.shot("retry")
		bot.log_("retry at %s, cow %s visible %s legs %.1f, chase %s" % [bot._where(), s.cow.global_position.snapped(Vector3.ONE), s.cow.visible, s.cow.leg_length, SteppeChase.Phase.keys()[s.chase.phase]])
		await bot.mount()
	scenarios._shots_while(s, s.phase, 0.7, "chase")
	await bot.go(TO_THE_TURN, 3.0, false, over, 15.0)
	bot.shot("turn")
	if bot.until == "bump":
		# Rides into something at the turn: stands for a moment, then on as fast as it goes.
		bot.release_all()
		bot.player().vehicle.speed = 0.0
		await bot.wait(1.0)
	await bot.go(marks(DOWN_TO_THE_CORN), 2.5, false, over, 15.0)
	timer.queue_free()
	if film != null:
		film.queue_free()
	if is_instance_valid(s):
		bot.log_("CHASE END: caught=%s phase %s lamps %d of %d thrown %d dead %d shied %d, me %s" % [s.get(&"_restarting"),
			SteppeStory.Phase.find_key(s.phase), s.chase.lamps_burst, s.chase.lamp_count(), s.scatter.thrown, s.scatter.dead.size(), s.scatter.shied, bot._where()])
	await through_the_field()


func _report_chase(s: SteppeStory) -> void:
	if not is_instance_valid(s) or bot.player() == null:
		return
	var me: Vector3 = bot.player().global_position
	bot.log_("chase %s: me %s at %.1f m/s, cow %.1f m away at %.1f m/s, lamps %d, thrown %d dead %d, legs %.1f, cleared %.2f" % [
		SteppeChase.Phase.keys()[s.chase.phase], me.snapped(Vector3.ONE * 0.1), s.chase.speed_of(bot.player()),
		s.cow.global_position.distance_to(me) if s.cow.visible else -1.0, s.cow.last_speed, s.chase.lamps_burst,
		s.scatter.thrown, s.scatter.dead.size(), s.cow.leg_length, s.fog.cleared])
	var against: Array[String] = []
	for index: int in s.cow.get_slide_collision_count():
		var hit: KinematicCollision3D = s.cow.get_slide_collision(index)
		if hit.get_normal().y < 0.7 and hit.get_collider() != null:
			against.append("%s/%s" % [(hit.get_collider() as Node).get_parent().name, (hit.get_collider() as Node).name])
	if not against.is_empty():
		bot.log_("she runs against %s at %s" % [against, s.cow.global_position.snapped(Vector3.ONE * 0.1)])


# ---- parts of it, from a jump -------------------------------------------------------------------------------

## The chase alone. `until=stop`, `until=film` as above.
func chase_only() -> void:
	var s: SteppeStory = await jump()
	await _at_the_bikes(s)
	s.loss.skip_to_end()
	s.friend.visible = false
	s.enter_walk_for_test()
	await chase(s)


## From the stop on: he leaves, the repair, the scream, the way to the tree, the camera. `until=lost`: after him first,
## `until=watch`: looks after him first; `until=tape`: his recording as well.
func from_the_stop() -> void:
	var s: SteppeStory = await jump()
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	await bot.wait(0.5)
	s.fog.level = 1.0
	s.friend.halt()
	var ride: Vehicle = bot.player().vehicle
	ride.rotation.y = -PI / 2.0
	ride.return_to(bot.marker("marker_bikes_parked") + Vector3(-1.5, 0.4, 1.0))
	ride.seat(bot.player())
	s.friend.place(bot.marker("marker_bikes_parked"), -PI / 2.0)
	s.player_stops_for_test()
	# Off the bike at once, as somebody in a hurry.
	ride.release_rider(1)
	if bot.until == "lost":
		await _after_him(s)
	await repair(s)
	await scream(s)
	await take_camera(s)
	if bot.until == "tape":
		await tape(s)


## His last recording and everything else on his camera, quickly: the last metres of the ride with him, the wave, the repair, the
## scream, and the tape they watch (`until=tape`: no files after it; `until=four`: three more heroes stand about).
func the_recording() -> void:
	var s: SteppeStory = await jump()
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	await bot.wait(2.0)
	# From here on the bot says where everybody is.
	Arrivals.current.forget()
	s.swarm.skip()
	s.events.skip(true)
	s.fog.level = 1.0
	var way: PackedVector3Array = s.ground_route(s.road_way())
	var at: float = PathWalker.length(way) - LAST_METRES
	s.friend.start(way, 0.0)
	s.friend.distance = at
	# He looks for the ground near where he was last.
	s.friend.position = PathWalker.point_at(way, at)
	var ride: Vehicle = bot.player().vehicle
	ride.rotation.y = -PI / 2.0
	ride.return_to(PathWalker.point_at(way, at - 6.0) + Vector3.UP * 0.3)
	ride.seat(bot.player())
	await bot.go(road(s).filter(func(point: Vector3) -> bool: return point.x > bot.player().global_position.x + 3.0), 3.0, false,
		func() -> bool: return s.phase > SteppeStory.Phase.RIDE, 20.0)
	await _phase_is(s, SteppeStory.Phase.STOP, 60.0)
	# A hand for his last shot first, his face to him; then to work.
	if bot.until != "busy":
		while s.goodbye.step < ArmanGoodbye.Step.FILMS and s.phase <= SteppeStory.Phase.REPAIR:
			bot.look_at_point(s.friend.global_position + Vector3.UP)
			await bot.wait(0.1)
		for tick: int in 40:
			bot.look_at_point(s.friend.global_position + Vector3.UP * 1.4)
			if tick == 8:
				bot.player().signals.wave()
			await bot.wait(0.1)
	var others: Array[Player] = []
	if bot.until == "four":
		others = _three_more()
	await repair(s)
	await _phase_is(s, SteppeStory.Phase.SEARCH, 60.0)
	for other: Player in others:
		other.queue_free()
	await scream(s)
	await take_camera(s)
	await tape(s)


## Himself behind the camera: a friend before the lens at night, without NightShot and with it.
func _through_the_lens() -> void:
	var me: Player = bot.player()
	var friend: Player = _three_more()[0]
	for other: Node in friend.get_parent().get_children():
		if other.name.to_int() > 2:
			other.queue_free()
	friend.global_position = me.global_position + Vector3(0.0, 0.1, 3.2)
	friend.rotation.y = 0.0
	# Out of the folders first.
	await bot.tap_key(KEY_ESCAPE)
	await bot.wait(0.6)
	me.camera_strap.raise()
	for night: bool in [false, true]:
		if night:
			TapeLog.current.ask_night()
		bot.look_at_point(friend.global_position + Vector3.UP * 1.2)
		await bot.wait(2.0)
		bot.log_("LENS raised %s, night %.1f" % [me.camera_strap.is_raised, me.camera_strap.night_amount()])
		bot.shot("lens_night" if night else "lens_dark")
	me.camera_strap.lower()
	await bot.wait(0.6)
	friend.queue_free()


## Three bodies of other heroes by the bikes: their owners would sit at other machines.
func _three_more() -> Array[Player]:
	var made: Array[Player] = []
	for index: int in 3:
		var other: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		other.name = str(index + 2)
		other.character = index + 1
		bot.main.get_node(^"Screen/SubViewport/Players").add_child(other)
		other.global_position = bot.marker("marker_bikes_parked") + Vector3(-1.6 + index * 1.7, 0.1, 1.4)
		other.rotation.y = PI + 0.4 * (index - 1)
		made.append(other)
	return made


## Straight after him: the fog leads back to the bikes.
func _after_him(s: SteppeStory) -> void:
	await _phase_is(s, SteppeStory.Phase.REPAIR, 20.0)
	for index: int in 3:
		var from: Vector3 = bot.player().global_position
		var far: float = 0.0
		var clock: float = 0.0
		var last: Vector3 = from
		while clock < 12.0:
			bot.look_at_point(SteppeStory.TRUNK + Vector3.UP)
			bot.key(&"move_forward", true)
			await bot.wait(0.1)
			clock += 0.1
			var at: Vector3 = bot.player().global_position
			if at.distance_to(last) > 4.0:
				break
			far = maxf(far, at.distance_to(from))
			last = at
		bot.release_all()
		bot.shot("lost_black_%d" % index)
		await bot.wait(1.2)
		bot.shot("lost_back_%d" % index)
		bot.log_("LOST walked %.1f m after him in %.1f s, out at %s, heard %s" % [far, clock, bot._where(), s.narrator.heard.slice(-3)])


## The chase with somebody slower than a bike can go: when does she have him?
func chase_pace() -> void:
	var s: SteppeStory = await jump()
	await _at_the_bikes(s)
	s.loss.skip_to_end()
	s.friend.visible = false
	s.enter_walk_for_test()
	await bot.mount()
	var ride: Vehicle = bot.player().vehicle
	if bot.until.is_valid_int():
		ride.max_speed *= bot.until.to_int() / 100.0
	await bot.wait_for(func() -> bool: return s.chase.is_on(), 20.0, "the chase")
	var began: int = Time.get_ticks_msec()
	s.chase.caught.connect(func(_who: Player) -> void: bot.log_("PACE %s: caught after %.1f s at %s" % [bot.until, (Time.get_ticks_msec() - began) / 1000.0, bot._where()]))
	var timer: Timer = Timer.new()
	timer.timeout.connect(_report_chase.bind(s))
	bot.add_child(timer)
	timer.start()
	scenarios._shots_while(s, s.phase, 1.0, "pace")
	var over: Callable = func() -> bool: return not is_instance_valid(s) or bool(s.get(&"_restarting")) or s.phase == SteppeStory.Phase.DONE
	await bot.go([TO_THE_TURN[0]], 3.0, false, over, 15.0)
	if bot.until == "foot":
		ride.dismount_to_walk(1)
		await bot.go(TO_THE_TURN, 2.0, true, over, 30.0)
	elif bot.until == "stop":
		bot.release_all()
		await bot.wait_for(over, 15.0, "caught")
	else:
		await bot.go(TO_THE_TURN + marks(DOWN_TO_THE_CORN) + along_the_field(4.0), 2.5, false, over, 15.0)
	timer.queue_free()
	bot.log_("PACE %s: over after %.1f s, caught %s" % [bot.until, (Time.get_ticks_msec() - began) / 1000.0, is_instance_valid(s) and bool(s.get(&"_restarting"))])


## Every picture that is drawn round the change of level, the last ones before it and the first ones after it, and where the
## camera was: a single wrong frame shows here.
func film_the_cut() -> void:
	const BEFORE: int = 4
	const AFTER: int = 14
	var kept: Array[Image] = []
	var notes: PackedStringArray = []
	var after: int = 0
	while after < AFTER:
		await RenderingServer.frame_post_draw
		var camera: Camera3D = bot.player().get_viewport().get_camera_3d() if bot.player() != null else null
		if bot.story() is FarmsteadStory:
			after += 1
		kept.append(bot.get_viewport().get_texture().get_image())
		notes.append("%d %s: camera %s, me %s" % [Engine.get_frames_drawn(), "farm" if after > 0 else "steppe", camera.get_camera_transform().origin if camera != null else Vector3.INF, bot._where()])
		if after == 0 and kept.size() > BEFORE:
			kept.pop_front()
			notes.remove_at(0)
	for index: int in kept.size():
		kept[index].save_jpg("%s/film_%02d.jpg" % [bot.out, index], 0.9)
		bot.log_("FILM %02d %s" % [index, notes[index]])


## The end of the corn and the way onto the farm, W held all the time: the speed and the frames after the cut.
## `until=stop`: gets off the pedals in the farm's half of the field.
func farm_cut() -> void:
	var s: SteppeStory = await jump()
	# Arrivals still looks whether we are at the start.
	await bot.wait(4.0)
	await _at_the_bikes(s)
	s.phase = SteppeStory.Phase.FIELD
	s.fog.hand_over(1.0)
	ChapterDirector.current.expect_next_level(1)
	var from: Vector3 = bot.marker("path_field_guide_12")
	var to: Vector3 = bot.marker("path_field_guide_13")
	var bike: Vehicle = s.thorns.bikes()[0]
	bike.tyres.set_to(BikeTyres.State.MENDED)
	bike.rotation.y = PathWalker.yaw_of(to - from)
	bike.return_to(from + Vector3.UP * 0.4)
	await bot.wait(0.3)
	bot.teleport(from + Vector3.UP * 0.4)
	await bot.wait(0.3)
	bot.log_("the bike is at %s, %s, I at %s" % [bike.global_position, bike.driver(), bot._where()])
	bike.seat(bot.player())
	await bot.wait(0.2)
	var field: Timer = watch_the_field()
	film_the_cut()
	await bot.go(along_the_field(150.0), 2.5, false, func() -> bool: return not bot.story() is SteppeStory, 15.0)
	if bot.until == "stop":
		await _stand_in_the_field()
	else:
		await watch_the_cut()
	await to_the_fence()
	field.queue_free()


## Stands on the farm's half of the field until she has the rider, and says how it goes on from there.
func _stand_in_the_field() -> void:
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 30.0, "the farm level")
	bot.release_all()
	await bot.wait_for(func() -> bool: return bot.player() != null and bot.player().is_dead, 40.0, "she has me")
	bot.shot("taken")
	bot.log_("TAKEN at %s" % bot._where())
	await bot.wait_for(func() -> bool: return bot.player() != null and not bot.player().is_dead, 40.0, "back on the feet")
	await bot.wait(2.0)
	var hunters: FarmHunters = bot.level().get(&"hunters") as FarmHunters
	bot.log_("AGAIN at %s, she %s at %s, legs %.1f, phase %s" % [bot._where(), hunters.cow.visible, hunters.cow.global_position, hunters.cow.leg_length, (bot.story() as FarmsteadStory).phase])
	bot.shot("again")
	await bot.mount()


## On along the track into the fence of the farm at full speed: the riders fall, get up and one of them speaks.
func to_the_fence() -> void:
	var level: Node3D = bot.story().get_parent() as Node3D
	var ride: FieldRide = level.get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide
	var way: Array = along_the_field(ride.route.project(bot.player().global_position).x + 6.0)
	way.append(level.get(&"gap_point") as Vector3)
	var fell: Array[bool] = [false]
	(level.find_child("GapWalkBikes", true, false) as WalkBikeZone).thrown_off.connect(func(_who: Player) -> void: fell[0] = true)
	await bot.go(way, 2.0, false, func() -> bool: return fell[0] or bot.player() == null or bot.player().vehicle == null or bot.player().is_dead, 40.0)
	bot.log_("FENCE fell=%s at %s, vehicle %s" % [fell[0], bot._where(), bot.player().vehicle])
	for index: int in 8:
		bot.shot("fence_%d" % index)
		await bot.wait(0.5)
	if bot.player() == null:
		return
	bot.log_("FENCE up=%s heard %s" % [bot.player().down_left <= 0.0, (bot.story() as FarmsteadStory).narrator.heard.slice(-3)])


## W held: every frame until eight seconds after the picture is back.
func watch_the_cut() -> void:
	var cut: SeamlessCut = bot.main.get(&"_cut") as SeamlessCut
	var last: int = Time.get_ticks_usec()
	var began: int = last
	var opened: int = 0
	var longest: float = 0.0
	var covered: float = 0.0
	var next: float = 0.0
	var line: PackedStringArray = []
	while opened == 0 or last - opened < 8000000:
		await bot.get_tree().process_frame
		bot.key(&"move_forward", true)
		var now: int = Time.get_ticks_usec()
		var ms: float = (now - last) / 1000.0
		last = now
		var on_farm: bool = bot.story() is FarmsteadStory
		if opened == 0:
			covered = maxf(covered, ms)
			if on_farm and not cut.is_covering:
				opened = now
				bot.log_("CUT the picture comes back %.2f s after the last mark, longest frame before %.0f ms" % [(now - began) / 1000000.0, covered])
		else:
			longest = maxf(longest, ms)
			if (now - opened) / 1000000.0 >= next and bot.player() != null:
				var ride: Vehicle = bot.player().vehicle
				line.append("%.2f:%.1f(z%.0f)" % [next, ride.speed if ride != null else bot.player().velocity.length(), bot.player().global_position.z])
				next += 0.5
				bot.shot("cut_%.1f" % next)
				last = Time.get_ticks_usec()
		if now - began > 60000000:
			bot.log_("CUT never came")
			break
	bot.release_all()
	bot.log_("CUT longest frame after the picture is back %.0f ms; speed: %s" % [longest, ", ".join(line)])


## Off the bike and at the parking place, the friend standing there, the story as after the ride.
func _at_the_bikes(s: SteppeStory) -> void:
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	await bot.wait(0.5)
	s.friend.halt()
	s.friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), bot.marker("marker_bikes_parked")))
	if bot.player().vehicle != null:
		bot.player().vehicle.release_rider(1)
	s._park_the_bikes()
	await bot.wait(0.4)
	bot.teleport(bot.marker("marker_group_wait") + Vector3.UP * 0.4)
	s.fog.level = 1.0
	await bot.wait(0.4)


## From the end of the tape on: the steps in the field, the bikes, she grows, the chase.
func after_the_tape() -> void:
	var s: SteppeStory = await jump()
	# Arrivals puts everybody back at the beginning of the level for some seconds.
	await bot.wait(8.0)
	await _at_the_bikes(s)
	bot.teleport(bot.marker("marker_tree_evidence") + Vector3(-1.0, 0.5, -2.0))
	s.set_state({"phase": int(SteppeStory.Phase.AFTER)})
	if bot.until in ["phone", "phone_on"]:
		await _with_the_phone(s)
		if bot.until == "phone":
			return
	else:
		await back_to_the_bikes(s)
	if bot.until != "reveal":
		await chase(s)


## Back to the bikes with the phone out, as the game asks for it at the tree: when she comes it goes away by itself, and
## can be taken out again afterwards.
func _with_the_phone(s: SteppeStory) -> void:
	await bot.wait(2.0)
	await bot.tap_key(scenarios._key_of(&"phone"))
	await bot.wait(0.8)
	var light: PocketLight = bot.player().pocket_light
	bot.log_("PHONE out: kind %s, reading %s, clock %.1f" % [light.kind, light.is_reading, PhoneMemory.time_now()])
	bot.shot("phone_out")
	var last_seen: Array[int] = [0]
	await bot.go(marks(["marker_friend_path_03", "marker_slide_bottom_04", "marker_climb_up_04", "marker_slide_down_04", "marker_group_wait"]),
		1.5, false, func() -> bool:
			if s.phase < SteppeStory.Phase.REVEAL:
				last_seen[0] = light.kind
			return s.phase >= SteppeStory.Phase.REVEAL)
	scenarios._check("the phone was out until she came", last_seen[0] == PocketLight.Kind.PHONE, "kind %s" % last_seen[0])
	await _phase_is(s, SteppeStory.Phase.REVEAL, 90.0)
	await bot.wait(0.8)
	scenarios._check("the phone is away", light.kind == PocketLight.Kind.NONE, "kind %s, reading %s" % [light.kind, light.is_reading])
	for index: int in 12:
		bot.shot("phone_reveal")
		await bot.wait(0.8)
	await _phase_is(s, SteppeStory.Phase.WALK, 20.0)
	bot.log_("PHONE afterwards: kind %s, feet locked %s, input locked %s" % [light.kind, bot.player().feet_locked, bot.player().input_locked])


## Does not stop with the friend: rides on past him, to the herd, before anything has happened.
func ride_past() -> void:
	var s: SteppeStory = await jump()
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	await bot.go(road(s).slice(0, -1) + TO_THE_TURN, 3.0, false, Callable(), 20.0)
	bot.log_("rode ahead to %s: phase %s, friend %s" % [bot._where(), SteppeStory.Phase.find_key(s.phase), s.friend.global_position])
	for index: int in 3:
		await bot.wait(8.0)
		bot.log_("waiting: phase %s, friend %s moving=%s heard=%s" % [SteppeStory.Phase.find_key(s.phase), s.friend.global_position.snapped(Vector3.ONE), s.friend.is_moving, s.narrator.heard])


## Pictures of the places from a player's eyes, nothing going on. `until=clear`: without the fog.
func places() -> void:
	var s: SteppeStory = await jump()
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	s.set_physics_process(false)
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.3)
	if bot.until == "clear":
		s.fog.cleared = 1.0
	await bot.tap(&"flashlight")
	for view: Array in [
			["start", "spawn_loc03", Vector3.ZERO, "path_road_01"], ["road3", "path_road_03", Vector3.ZERO, "path_road_04"],
			["road6", "path_road_06", Vector3.ZERO, "path_road_07"], ["road9", "path_road_09", Vector3.ZERO, "path_road_10"],
			["thorns", "trigger_thorns", Vector3(-9.0, 0.0, 0.0), "marker_thorns_stop"], ["bikes", "marker_group_wait", Vector3(-6.0, 0.0, 0.0), "marker_bikes_parked"],
			["tree", "marker_slide_bottom_04", Vector3.ZERO, "marker_arman_film"], ["back", "marker_group_wait", Vector3.ZERO, "marker_cow_stage4"], ["herd", "trigger_turn_right_field", Vector3.ZERO, "marker_cow_herd_behind"],
			["corn", "trigger_field_enter", Vector3.ZERO, "path_field_guide_02"], ["farm", "path_field_guide_05", Vector3.ZERO, "marker_field_to_farm"]]:
		bot.teleport(bot.marker(view[1] as String) + (view[2] as Vector3) + Vector3.UP * 0.4)
		await bot.wait(1.0)
		bot.look_at_point(bot.marker(view[3] as String) + Vector3.UP * 1.4)
		await bot.wait(0.3)
		bot.shot("place_" + (view[0] as String))


## From where can the camera behind the tree be picked up?
func camera_angles() -> void:
	var s: SteppeStory = await jump()
	await _at_the_bikes(s)
	s.set_physics_process(false)
	s.clues.show_clues()
	var at: Vector3 = s.clues.camera_at
	var taken: int = 0
	for index: int in 8:
		bot.teleport(at + Vector3(sin(TAU * index / 8.0), 0.0, cos(TAU * index / 8.0)) * 1.2 + Vector3.UP * 0.8)
		await bot.wait(0.8)
		bot.look_at_point(at)
		await bot.wait(0.3)
		taken += 1 if bot._prompt() == RoadClues.PROMPT else 0
		bot.log_("ANGLE %d: player %s prompt %s" % [index * 45, bot._where(), bot._prompt()])
	scenarios._check("the camera can be taken from most sides", taken >= 5, "%d of 8" % taken)


# ---- two copies -----------------------------------------------------------------------------------------------

func _net_steppe() -> SteppeStory:
	await scenarios._lobby()
	await bot.wait_for(func() -> bool: return bot.player() != null and bot.level() != null, 60.0, "in the game")
	await bot.wait(2.0)
	if bot.role == "host":
		bot.main.call(&"_go_to_level", LEVEL)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe on both")
	return bot.story() as SteppeStory


## Both ride out of the corn into the farm, W held all the time: who sits on what is written down ten times a second.
func net_farm_cut() -> void:
	var s: SteppeStory = await _net_steppe()
	var is_host: bool = bot.role == "host"
	await scenarios._until("S:RIDE", 30.0)
	await bot.wait(4.0)
	var from: Vector3 = bot.marker("path_field_guide_12")
	var to: Vector3 = bot.marker("path_field_guide_13")
	if is_host:
		ChapterDirector.current.expect_next_level(1)
		s.friend.halt()
		var index: int = 0
		for player: Player in Graybox.players(bot.get_tree()):
			var bike: Vehicle = s.thorns.bikes()[index]
			var at: Vector3 = from + (from - to).normalized() * 5.0 * index + Vector3.UP * 0.4
			bike.release_rider(player.get_multiplayer_authority())
			bike.tyres.set_to(BikeTyres.State.MENDED)
			bike.rotation.y = PathWalker.yaw_of(to - from)
			bike.return_to(at)
			Arrivals.send(player, at)
			index += 1
		await bot.wait(1.0)
		index = 0
		for player: Player in Graybox.players(bot.get_tree()):
			s.thorns.bikes()[index].seat(player)
			index += 1
		s.phase = SteppeStory.Phase.FIELD
		s.fog.hand_over(1.0)
	else:
		await bot.wait(1.0)
	await bot.wait(1.0)
	var field: Timer = watch_the_field()
	await bot.go(along_the_field(150.0), 2.5, false, func() -> bool: return not bot.story() is SteppeStory, 15.0)
	var line: PackedStringArray = []
	for index: int in 70:
		bot.key(&"move_forward", true)
		await bot.wait(0.1)
		var me: Player = bot.player()
		if me != null:
			line.append("%s%.0f/%.1f" % ["" if me.vehicle != null else "OFF ", me.global_position.z, me.vehicle.speed if me.vehicle != null else 0.0])
	bot.release_all()
	bot.log_("TOGETHER %s" % ", ".join(line))
	await to_the_fence()
	field.queue_free()


## Straight into the steppe, both copies, to the farm.
func net_only() -> void:
	await net(await _net_steppe())


## The chase of two: the client takes Arman's camera, stops on the road and dies; the host rides on to the farm alone, and the
## dead one gets up there.
func net_death() -> void:
	var s: SteppeStory = await _net_steppe()
	var is_host: bool = bot.role == "host"
	await scenarios._until("S:RIDE", 30.0)
	# Arrivals looks for 3.5 seconds whether everybody is at the start, and would fetch them back.
	await bot.wait(5.0)
	if is_host:
		s.friend.halt()
		for player: Player in Graybox.players(bot.get_tree()):
			var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), bot.get_tree())
			if ride != null:
				ride.dismount_to_walk(player.get_multiplayer_authority())
		s._park_the_bikes()
		await bot.wait(0.5)
	bot.teleport(bot.marker("marker_group_wait") + Vector3(0.0 if is_host else -1.5, 0.4, 0.0))
	if is_host:
		s.clues.show_clues()
		s.clues.free_camera()
		await bot.wait(1.0)
		for player: Player in Graybox.players(bot.get_tree()):
			if player.get_multiplayer_authority() != 1:
				s.clues.item.take(player)
		s.loss.skip_to_end()
		for bike: Vehicle in s.thorns.bikes():
			(bike.get_node(^"Tyres") as BikeTyres).set_to(BikeTyres.State.MENDED)
		s.enter_walk_for_test()
	await scenarios._until("S:WALK", 15.0)
	await bot.mount()
	await bot.go([TO_THE_TURN[0]] if is_host else [bot.marker("marker_bikes_parked") + Vector3(14.0, 0.0, 0.0)], 3.0, false, Callable(), 12.0)
	if is_host:
		# He waits ahead of the friend: she takes the nearest one, and then has one rider left to run after.
		bot.release_all()
		await bot.wait_for(func() -> bool: return Graybox.players(bot.get_tree()).size() < 2, 60.0, "the friend is dead")
		bot.log_("CHASE after the death: %s" % SteppeChase.Phase.find_key(s.chase.phase))
		await bot.go(TO_THE_TURN.slice(1) + marks(DOWN_TO_THE_CORN) + along_the_field(4.0), 3.0, false, func() -> bool: return bot.story() != s, 15.0)
		bot.log_("CHASE at the end: %s, lamps %d" % [SteppeChase.Phase.find_key(s.chase.phase) if is_instance_valid(s) else "-", s.chase.lamps_burst if is_instance_valid(s) else -1])
	else:
		bot.release_all()
		await bot.wait_for(func() -> bool: return bot.player().is_dead, 40.0, "she has me")
		bot.log_("DEAD: camera with %d" % s.clues.item.holder_id)
		await bot.wait(3.0)
		bot.shot("watching")
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory, 180.0, "farm on both")
	# The rider goes on to the fence; the dead one gets up at the first checkpoint, behind her, and she must leave them alone.
	for index: int in 12:
		bot.key(&"move_forward", is_host)
		await bot.wait(2.0)
		var cow: N1Zorka = (bot.level().get(&"hunters") as FarmHunters).cow
		bot.log_("ARRIVAL dead %s at %s, cow %s %s, hunts %s" % [bot.player().is_dead, bot._where(), cow.visible, cow.global_position, (bot.level().get(&"hunters") as FarmHunters).is_hunting()])
	bot.release_all()
	bot.shot("farm")
	bot.log_("AT THE FARM: dead %s at %s" % [bot.player().is_dead, bot._where()])


## The whole stretch together: the host mends, the client takes the camera, both ride from her.
func net(s: SteppeStory) -> void:
	var is_host: bool = bot.role == "host"
	await scenarios._until("S:RIDE", 30.0)
	await bot.wait(1.5)
	bot.log_("seated=%s" % (bot.player().vehicle != null))
	# At the bus stop he asks for the dark: the lamp out, and on again when he rides.
	_watch_the_swarm(s)
	var side: float = -1.2 if is_host else 1.2
	await bot.go(road(s, side), 3.0, false, func() -> bool: return scenarios._dark_now() > RoadEvents.State.WAITING, 40.0)
	await bot.wait(4.0)
	await bot.tap(&"headlights")
	bot.log_("DARK my lamp lit %s, state %s" % [bot.player().vehicle.lamp.is_lit, RoadEvents.State.keys()[scenarios._dark_now()]])
	await bot.wait_for(func() -> bool: return scenarios._dark_now() >= RoadEvents.State.GOING_OUT, 60.0, "lights on again")
	bot.shot("bus_stop_after")
	bot.log_("the road goes on: %d lamps dead, hush %.1f" % [s.lamps.out.size(), s.events.hush])
	await bot.tap(&"headlights")
	# (Empty: the board of the host was read while it was being written.)
	await bot.go(road(s, side).filter(func(at: Vector3) -> bool: return at.x > bot.player().global_position.x + 3.0), 3.0, false,
		func() -> bool: return not scenarios._phase_now() in ["S:RIDE", "S:SEAT", ""], 20.0)
	await scenarios._until("S:REPAIR", 60.0)
	await bot.wait(1.0)
	bot.log_("FLAT %s, friend %s, spare lies there %s" % [_tyres(s), s.friend.tyres, not s.thorns.spare.dormant])
	bot.shot("flat")
	if is_host:
		await _fetch(s.thorns.spare)
	await _mend_by_two(s, is_host)
	await scenarios._until("S:MENDED", 90.0)
	bot.log_("MENDED %s, spare gone %s, friend at %s" % [_tyres(s), not is_instance_valid(s.thorns.spare) or s.thorns.spare.state == WorldItem.State.CONSUMED, s.friend.global_position])
	if scenarios.stops_mended:
		await bot.wait(2.0)
		return
	await scenarios._until("S:SCREAM", 40.0)
	bot.shot("scream")
	await scenarios._until("S:SEARCH", 30.0)
	bot.log_("SCREAM over %s, friend seen %s, fog %.2f" % [s.loss.is_over, s.friend.visible, s.fog.cleared])
	await bot.go(marks(DOWN_TO_THE_TREE) + [s.loss.beside(1.2, -0.6 if is_host else 0.2)], 1.2, true)
	bot.look_at_point(s.loss.beside(0.2, 0.8))
	await bot.wait(1.0)
	bot.shot("remains")
	bot.log_("HEARD %s" % [s.narrator.heard.slice(-6)])
	if not is_host:
		var at: Vector3 = s.clues.camera_at
		await bot.go([at], 1.2)
		for attempt: int in 8:
			bot.look_at_point(at)
			await bot.wait(0.2)
			if bot._prompt() == RoadClues.PROMPT:
				await bot.tap(&"interact")
				await bot.wait(1.0)
				if (s.clues.get(&"_camera") as StaticBody3D).collision_layer == 0:
					break
				# On a loaded machine a press can come and go between two frames: a player presses again.
				bot.log_("CAMERA pressed %d times, not taken yet" % (attempt + 1))
				continue
			await bot.go([at], 0.9, false, Callable(), 1.0)
	await bot.wait_for(func() -> bool: return s.phase in [SteppeStory.Phase.GATHER, SteppeStory.Phase.TAPE, SteppeStory.Phase.PHONE], 40.0, "GATHER")
	await gather_round(s)
	await scenarios._until("S:TAPE", 40.0)
	await bot.wait(8.0)
	bot.shot("tape")
	# The same numbers in both logs: both have the same frames.
	var seen: Array = []
	for part: int in ArmanFootage.Part.size():
		for index: int in s.footage.counts()[part]:
			seen.append(s.footage.image(part, index).get_data().size() + hash(s.footage.image(part, index).get_data()))
	bot.log_("FRAMES %s, of the chase %d, all together %d" % [s.footage.counts(), ArmanReel.count(ArmanReel.CHASING_THE_MUG), hash(seen)])
	if not is_host:
		scenarios._save_footage(s)
	await scenarios._until("S:PHONE", 90.0)
	if not is_host:
		await bot.wait(9.0)
		await bot.tap_key(scenarios._key_of(&"phone"))
		await bot.wait(0.6)
		bot.shot("no_signal")
	await scenarios._until("S:AFTER", 60.0)
	bot.log_("REEL %d frames" % ArmanReel.count(ArmanReel.BEHIND_THE_TREE))
	await bot.wait(2.0)
	if bot.until == "tape":
		return
	await bot.go(marks(["marker_friend_path_03", "marker_slide_bottom_04", "marker_climb_up_04", "marker_slide_down_04", "marker_group_wait"]), 1.8, true,
		func() -> bool: return scenarios._phase_now() == "S:REVEAL")
	await scenarios._until("S:REVEAL", 70.0)
	for index: int in 5:
		await bot.wait(0.9)
		bot.shot("reveal")
		bot.log_("REVEAL legs %.1f cleared %.2f tentacles %s visible %s" % [s.cow.leg_length, s.fog.cleared, s.cow.is_in_tentacle_form(), s.cow.visible])
	await scenarios._until("S:WALK", 15.0)
	await bot.mount()
	scenarios._shots_while(s, s.phase, 2.0, "chase")
	await bot.go(TO_THE_TURN.map(func(at: Vector3) -> Vector3: return at + Vector3(0.0, 0.0, -0.8 if is_host else 1.0)) + marks(DOWN_TO_THE_CORN), 3.0, false,
		func() -> bool: return bot.story() != s, 15.0)
	await through_the_field()


func _tyres(s: SteppeStory) -> Array:
	return s.thorns.bikes_here().map(func(bike: Vehicle) -> String: return BikeTyres.State.find_key(bike.tyres.state))


# ---- the hunt in the field --------------------------------------------------------------------------------------------------

## From the checkpoint at the first of the corn to the fence, with real keys in the real game. `until=wise`: obeys the ear.
## `until=loud`: full speed all the way. `until=lamp`: keeps the lamp on under her. `until=stands`: stops in the last run.
func field() -> void:
	var s: SteppeStory = await jump()
	await bot.wait(3.0)
	s.set_state({"phase": int(SteppeStory.Phase.FIELD)})
	await bot.wait_for(func() -> bool: return s.field.is_on, 20.0, "the hunt")
	bot.log_("IN THE SADDLE %s at %s, lamp %s" % [bot.player().vehicle != null, bot._where(), bot.player().vehicle.lamp.is_lit if bot.player().vehicle != null else "-"])
	bot.shot("saddle")
	await through_the_field()


## The hunt and the last run, until the bike is thrown down at the fence, or the second death.
func through_the_field() -> void:
	var watch: Timer = watch_the_field()
	var fell: Array[bool] = [false]
	var deaths: int = 0
	var began: int = Time.get_ticks_msec()
	var act: int = -1
	var longest: float = 0.0
	while Time.get_ticks_msec() - began < 240000:
		await bot.get_tree().physics_frame
		longest = maxf(longest, Performance.get_monitor(Performance.TIME_PROCESS))
		var me: Player = bot.player()
		var ride: FieldRide = bot.level().get_node_or_null(NodePath(FieldRide.NODE_NAME)) as FieldRide if bot.level() != null else null
		if me == null or ride == null:
			continue
		if int(ride.act) != act:
			act = int(ride.act)
			bot.log_("ACT %s at %.0f m, she %s, worst process %.1f ms" % [FieldHunt.Act.keys()[act], ride.route.project(me.global_position).x, ride.cow.visible, longest * 1000.0])
			longest = 0.0
			bot.shot("act_%s" % str(FieldHunt.Act.keys()[act]).to_lower())
		if me.is_dead:
			deaths += 1
			bot.release_all()
			bot.log_("DEAD at %s" % bot._where())
			bot.shot("dead")
			await bot.wait_for(func() -> bool: return bot.player() != null and not bot.player().is_dead, 40.0, "up again")
			await bot.wait(2.0)
			bot.log_("AGAIN at %s, in the saddle %s, story %s, rides %s" % [bot._where(), bot.player().vehicle != null, bot.story().get_script().get_global_name(),
				(bot.level().get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide).is_on])
			bot.shot("again")
			if deaths >= 2:
				break
			continue
		if me.vehicle == null:
			if bot.story() is FarmsteadStory and not ride.is_on:
				fell[0] = true
				break
			continue
		_ride_the_field(ride, me)
	bot.release_all()
	bot.log_("FIELD END: at the fence %s, deaths %d, %.0f s, heard %s" % [fell[0], deaths, (Time.get_ticks_msec() - began) / 1000.0,
		(bot.story().get(&"narrator") as StoryNarrator).heard])
	for index: int in 14:
		var cow: N1Zorka = (bot.level().get(&"hunters") as FarmHunters).cow if bot.story() is FarmsteadStory else null
		if cow != null and bot.player() != null:
			bot.log_("FENCE she %s, %.1f m off, legs %.1f" % [cow.visible, cow.global_position.distance_to(bot.player().global_position), cow.leg_length])
			bot.look_at_point(cow.global_position + Vector3.UP * 4.0)
		bot.shot("fence_%02d" % index)
		await bot.wait(0.7)
	watch.queue_free()


func _ride_the_field(ride: FieldRide, me: Player) -> void:
	var bike: Vehicle = me.vehicle
	var place: Vector2 = ride.route.project(bike.global_position)
	var act: FieldHunt.Act = ride.act
	var must_stand: bool = act in [FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE] or bot.until == "stands" and act == FieldHunt.Act.CHASE
	if bot.until == "loud" and not act in [FieldHunt.Act.CHASE]:
		must_stand = false
	if must_stand:
		bot.key(&"move_forward", false)
		bot.key(&"move_left", false)
		bot.key(&"move_right", false)
		bot.key(&"jump", bike.speed > 0.1)
		if bike.lamp.is_lit and bot.until != "lamp" and Engine.get_physics_frames() % 30 == 0:
			bot.tap(&"flashlight")
		return
	bot.key(&"jump", false)
	var aside: float = 0.0
	if act == FieldHunt.Act.CHASE and ride.presence._crack_age >= 0.35:
		var mark: Vector2 = ride.route.project(ride.presence._crack.global_position)
		aside = place.y - signf(mark.y - place.y) * 2.0
	var goal: Vector3 = ride.route.at(Vector2(place.x + 6.0, aside))
	bot._steer(me, (goal - bike.global_position) * Vector3(1.0, 0.0, 1.0), false, 0.0)
	# `until=coast`: lets go of the pedals until the bike is slow enough by itself; else W stays down with the crouch key, as the hint says.
	if bot.until == "coast" and bike.speed > Vehicle.SOFT_PEDALS and act in [FieldHunt.Act.LISTEN, FieldHunt.Act.HUSH]:
		bot.key(&"move_forward", false)
	bot.key(&"crouch", bot.until != "loud" and act in [FieldHunt.Act.LISTEN, FieldHunt.Act.HUSH, FieldHunt.Act.GOES, FieldHunt.Act.GATE])
