extends RefCounted
## What the QA bot does on the steppe road (chapter 1 after the time skip, map set v15; not shipped). `Scenarios` hands
## over its own scenarios of this level: the way from the first light of the ride to the corn of the farm, alone or in
## two copies, the parts of it from a jump, and places to look at.

const LEVEL: int = 13
## The way on from the bikes: the road, the turn, the corn.
const TO_THE_TURN: Array[Vector3] = [Vector3(200.0, 7.0, -3.6), Vector3(226.0, 7.0, -4.2), Vector3(250.0, 7.0, -4.9), Vector3(274.0, 6.9, -4.8), Vector3(291.0, 6.8, -3.6)]
const THROUGH_THE_CORN: Array[String] = [
	"path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04", "path_field_guide_01", "path_field_guide_02",
	"path_field_guide_03", "path_field_guide_04", "path_field_guide_05", "path_field_guide_06", "trigger_load_farm"]
const DOWN_TO_THE_TREE: Array[String] = ["marker_slide_down_04", "marker_slide_bottom_04", "marker_friend_path_03"]
## Seconds between two pictures of a long part.
const EVERY: float = 8.0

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


## His way along the road, `side` metres to the right of it.
func road(s: SteppeStory, side: float = 0.0) -> Array:
	return s.road_way().slice(1).map(func(at: Vector3) -> Vector3: return at + Vector3(0.0, 0.0, side))


func _phase_is(s: SteppeStory, phase: SteppeStory.Phase, seconds: float) -> bool:
	return await bot.wait_for(func() -> bool: return is_instance_valid(s) and s.phase >= phase, seconds, SteppeStory.Phase.keys()[phase])


# ---- alone, from the ride to the farm -----------------------------------------------------------------------

## `until` ends it early: tape, reveal.
func whole() -> void:
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	var s: SteppeStory = bot.story() as SteppeStory
	await ride(s)
	await repair(s)
	await taking(s)
	await shout(s)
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
	await bot.go(road(s), 3.0, false, func() -> bool: return s.phase > SteppeStory.Phase.RIDE, 20.0)
	await _phase_is(s, SteppeStory.Phase.STOP, 60.0)
	bot.log_("fog %.2f, sees %.0f m, bike flat: %s" % [s.fog.level, RoadFog.sight_at(s.fog.level), s.thorns.bikes_here().map(func(b: Vehicle) -> bool: return b.tyres.is_flat())])
	bot.shot("stopped")


func repair(s: SteppeStory) -> void:
	await _phase_is(s, SteppeStory.Phase.REPAIR, 30.0)
	await bot.wait(1.0)
	bot.look_at_point(s.friend.global_position + Vector3.UP * 0.8)
	await bot.wait(0.4)
	bot.shot("friend_mends")
	if not s.thorns.spare.dormant:
		await _fetch(s.thorns.spare)
	bot.log_("tape in the team: %s" % ThornStop.has_tape(Graybox.players(bot.get_tree())))
	for bike: Vehicle in s.thorns.bikes_here():
		await _mend(bike)
	await _phase_is(s, SteppeStory.Phase.LEAVES, 30.0)
	bot.log_("tape after the repair: %s" % ThornStop.has_tape(Graybox.players(bot.get_tree())))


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


## Holds E at the bike until it rides: the tape, the lighter, the pump.
func _mend(bike: Vehicle) -> void:
	if not bike.tyres.is_flat():
		return
	var beside: Vector3 = bike.global_position + bike.global_basis.x * 1.3
	await bot.go([beside], 0.6, false, Callable(), 4.0)
	for step: int in 8:
		if not bike.tyres.is_flat():
			break
		bot.look_at_point(bike.tyres.global_position + Vector3.DOWN * 0.15)
		await bot.wait(0.3)
		var before: BikeTyres.State = bike.tyres.state
		bot.key(&"interact", true)
		await bot.wait(1.2)
		bot.shot("mending_%s" % BikeTyres.State.keys()[before])
		await bot.wait_for(func() -> bool: return bike.tyres.state != before, 6.0, "tyre step %s, prompt %s" % [before, bot._prompt()])
		bot.key(&"interact", false)
		await bot.wait(0.3)
	bot.look_at_point(bike.global_position + Vector3.UP * 0.4)
	await bot.wait(0.3)
	bot.shot("mended")
	bot.log_("%s: %s" % [bike.name, BikeTyres.State.keys()[bike.tyres.state]])


func taking(s: SteppeStory) -> void:
	bot.look_at_point(s.friend.global_position + Vector3.UP)
	await bot.wait(0.5)
	bot.shot("he_leaves")
	await _phase_is(s, SteppeStory.Phase.WAIT, 60.0)
	await bot.wait_for(func() -> bool: return s.narrator.heard.has("FR_TAKE_CALL") or s.phase > SteppeStory.Phase.WAIT, 40.0, "his call")
	bot.look_at_point(s.friend.global_position + Vector3.UP)
	bot.shot("he_calls")
	await bot.go(marks(DOWN_TO_THE_TREE), 1.5, true, func() -> bool: return s.phase >= SteppeStory.Phase.SCREAM)
	await _phase_is(s, SteppeStory.Phase.SCREAM, 60.0)
	while s.taking.is_running:
		bot.look_at_point(s.friend.global_position + Vector3.UP * 0.6)
		bot.shot("taking_%04.1f" % s.taking.clock)
		await bot.wait(0.6)
	await _phase_is(s, SteppeStory.Phase.SEARCH, 30.0)
	await scenarios.light_up()


func shout(s: SteppeStory) -> void:
	var edge: Vector3 = bot.marker("marker_field_edge_shout")
	await bot.go([edge], 1.5, true)
	bot.look_at_point(bot.marker("path_arman_drag_04") + Vector3.UP * 3.0)
	await bot.wait(0.5)
	bot.shot("wall_of_thorns")
	# As a player would: straight after him, into the thorns.
	await bot.go([bot.marker("path_arman_drag_04")], 1.0, true, Callable(), 2.0)
	bot.log_("walked at the thorns and got to %s" % bot._where())
	await bot.wait(9.0)
	bot.log_("heard: %s" % [s.narrator.heard.slice(-5)])
	bot.look_at_point(bot.marker("marker_tree_evidence"))
	await bot.wait(0.3)
	bot.shot("what_is_left")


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
				return true
		await bot.go([at], 1.2 - attempt * 0.1, false, Callable(), 1.0)
	bot.log_("CAMERA NOT TAKEN: at %s camera %s prompt %s phase %d" % [bot._where(), at, bot._prompt(), s.phase])
	bot.shot("no_camera")
	return false


func tape(s: SteppeStory) -> void:
	scenarios._save_footage(s)
	for index: int in 20:
		if s.phase != SteppeStory.Phase.TAPE:
			break
		bot.shot("tape_%02d" % index)
		await bot.wait(1.7)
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
	await bot.wait(0.6)
	bot.log_("in the hands: %s" % [bot.player().inventory.held_item() != null])
	bot.shot("camcorder_in_hand")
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
	for index: int in 8:
		await bot.wait(0.6)
		bot.shot("reveal_%.1f" % s.reveal.clock)
		bot.log_("reveal %.1f: legs %.1f, cleared %.2f, tentacles %s, %.0f m away" % [s.reveal.clock, s.cow.leg_length, s.fog.cleared,
			s.cow.is_in_tentacle_form(), s.cow.global_position.distance_to(bot.player().global_position)])
	await _phase_is(s, SteppeStory.Phase.WALK, 10.0)


## Onto a bike and away. `until=stop`: stands still on the road (she should get him); `until=film`: a camera sees both.
func chase(s: SteppeStory) -> void:
	await bot.mount()
	var film: Camera3D = scenarios._film_camera(s) if bot.until == "film" else null
	await bot.wait_for(func() -> bool: return s.chase.is_on(), 20.0, "the chase")
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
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
	await bot.go(marks(THROUGH_THE_CORN.slice(0, 5)), 2.5, false, over, 15.0)
	if is_instance_valid(s):
		scenarios._shots_while(s, s.phase, 4.0, "corn")
	await bot.go(marks(THROUGH_THE_CORN.slice(5)), 2.5, false, over, 15.0)
	timer.queue_free()
	if film != null:
		film.queue_free()
	if is_instance_valid(s):
		bot.log_("CHASE END: caught=%s phase %s lamps %d of %d thrown %d dead %d shied %d, me %s" % [s.get(&"_restarting"),
			SteppeStory.Phase.keys()[s.phase], s.chase.lamps_burst, s.chase.lamp_count(), s.scatter.thrown, s.scatter.dead.size(), s.scatter.shied, bot._where()])
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory, 40.0, "the farm level")
	bot.shot("farm_at_once")
	await bot.wait(4.0)
	bot.shot("farm")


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
	s.taking.skip_to_end()
	s.friend.visible = false
	s.enter_walk_for_test()
	await chase(s)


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
	await _at_the_bikes(s)
	bot.teleport(bot.marker("marker_tree_evidence") + Vector3(-1.0, 0.5, -2.0))
	s.set_state({"phase": int(SteppeStory.Phase.AFTER)})
	await back_to_the_bikes(s)
	if bot.until != "reveal":
		await chase(s)


## Does not stop with the friend: rides on past him, to the herd, before anything has happened.
func ride_past() -> void:
	var s: SteppeStory = await jump()
	await _phase_is(s, SteppeStory.Phase.RIDE, 20.0)
	await bot.go(road(s).slice(0, -1) + TO_THE_TURN, 3.0, false, Callable(), 20.0)
	bot.log_("rode ahead to %s: phase %s, friend %s" % [bot._where(), SteppeStory.Phase.keys()[s.phase], s.friend.global_position])
	for index: int in 3:
		await bot.wait(8.0)
		bot.log_("waiting: phase %s, friend %s moving=%s heard=%s" % [SteppeStory.Phase.keys()[s.phase], s.friend.global_position.snapped(Vector3.ONE), s.friend.is_moving, s.narrator.heard])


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
			["tree", "marker_slide_bottom_04", Vector3.ZERO, "marker_arman_film"], ["wall", "marker_field_edge_shout", Vector3(0.0, 0.0, -2.0), "path_arman_drag_04"],
			["back", "marker_group_wait", Vector3.ZERO, "marker_cow_stage4"], ["herd", "trigger_turn_right_field", Vector3.ZERO, "marker_cow_herd_behind"],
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


## Straight into the steppe, both copies, to the farm.
func net_only() -> void:
	await net(await _net_steppe())


## The chase of two: the client takes Arman's camera, stops on the road and dies; the host rides on to the farm alone, and the
## dead one gets up there.
func net_death() -> void:
	var s: SteppeStory = await _net_steppe()
	var is_host: bool = bot.role == "host"
	await scenarios._until("S:RIDE", 30.0)
	await bot.wait(1.0)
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
		s.taking.skip_to_end()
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
		await bot.go(TO_THE_TURN.slice(1) + marks(THROUGH_THE_CORN), 3.0, false, func() -> bool: return bot.story() != s, 15.0)
		bot.log_("CHASE at the end: %s, lamps %d" % [SteppeChase.Phase.find_key(s.chase.phase) if is_instance_valid(s) else "-", s.chase.lamps_burst if is_instance_valid(s) else -1])
	else:
		bot.release_all()
		await bot.wait_for(func() -> bool: return bot.player().is_dead, 40.0, "she has me")
		bot.log_("DEAD: camera with %d" % s.clues.item.holder_id)
		await bot.wait(3.0)
		bot.shot("watching")
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory, 180.0, "farm on both")
	await bot.wait(7.0)
	bot.shot("farm")
	bot.log_("AT THE FARM: dead %s at %s" % [bot.player().is_dead, bot._where()])


## The whole stretch together: the host mends, the client takes the camera, both ride from her.
func net(s: SteppeStory) -> void:
	var is_host: bool = bot.role == "host"
	await scenarios._until("S:RIDE", 30.0)
	await bot.wait(1.5)
	bot.log_("seated=%s" % (bot.player().vehicle != null))
	await bot.go(road(s, -1.2 if is_host else 1.2), 3.0, false, func() -> bool: return scenarios._phase_now() != "S:RIDE", 20.0)
	await scenarios._until("S:REPAIR", 60.0)
	await bot.wait(1.0)
	bot.log_("FLAT %s, friend %s, spare lies there %s" % [_tyres(s), s.friend.tyres, not s.thorns.spare.dormant])
	bot.shot("flat")
	if is_host:
		await _fetch(s.thorns.spare)
		for bike: Vehicle in s.thorns.bikes_here():
			await _mend(bike)
	await scenarios._until("S:LEAVES", 90.0)
	await bot.wait(1.0)
	bot.log_("MENDED %s, spare gone %s" % [_tyres(s), not is_instance_valid(s.thorns.spare) or s.thorns.spare.state == WorldItem.State.CONSUMED])
	await scenarios._until("S:WAIT", 60.0)
	await bot.wait(9.0)
	await bot.go(marks(DOWN_TO_THE_TREE), 2.0, true, func() -> bool: return scenarios._phase_now() == "S:SCREAM")
	await scenarios._until("S:SCREAM", 60.0)
	while s.taking.is_running:
		bot.look_at_point(s.friend.global_position + Vector3.UP * 0.6)
		bot.shot("take_%04.1f" % s.taking.clock)
		await bot.wait(1.2)
	await scenarios._until("S:SEARCH", 30.0)
	await bot.go([bot.marker("marker_field_edge_shout")], 2.5, true)
	await bot.wait(12.0)
	bot.log_("HEARD %s" % [s.narrator.heard.slice(-6)])
	if not is_host:
		var at: Vector3 = s.clues.camera_at
		await bot.go([at], 1.2)
		for attempt: int in 8:
			bot.look_at_point(at)
			await bot.wait(0.2)
			if bot._prompt() == RoadClues.PROMPT:
				await bot.tap(&"interact")
				break
			await bot.go([at], 0.9, false, Callable(), 1.0)
	await scenarios._until("S:TAPE", 40.0)
	await bot.wait(8.0)
	bot.shot("tape")
	await scenarios._until("S:AFTER", 90.0)
	bot.log_("REEL %d frames" % ArmanReel.count(ArmanReel.BEHIND_THE_TREE))
	await bot.wait(2.0)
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
	await bot.go(TO_THE_TURN.map(func(at: Vector3) -> Vector3: return at + Vector3(0.0, 0.0, -0.8 if is_host else 1.0)) + marks(THROUGH_THE_CORN), 3.0, false,
		func() -> bool: return bot.story() != s, 15.0)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory, 60.0, "farm on both")
	await bot.wait(4.0)
	bot.shot("farm")


func _tyres(s: SteppeStory) -> Array:
	return s.thorns.bikes_here().map(func(bike: Vehicle) -> String: return BikeTyres.State.keys()[bike.tyres.state])
