extends RefCounted
## What the QA bot does (not shipped): every public function is a scenario for `run=<name>`.

const R: Dictionary = {}
## Read at the start: read in the middle of a run it stood still for a tenth of a second, and that was taken for a fault of the game.
const STEPPE_BOT: GDScript = preload("res://tools/qa/steppe_bot.gd")
var bot: Node


# ---- whole chapter --------------------------------------------------------------------------------------

## Headless there is no menu: the chapter starts the way the menu starts it.
func menu_solo() -> void:
	if DisplayServer.get_name() == "headless":
		bot.main.call(&"_start_chapter", 1)
		return
	bot.shot("main_menu")
	await bot.click("MENU_SOLO")


## The chapter from the menu to the farm the way a normal player does it.
func story() -> void:
	await menu_solo()
	await riverside()
	await steppe()


## Chapter 1 to the steppe: the ride, the station with the cashier, the broken bridge.
func station() -> void:
	await menu_solo()
	await riverside()


## Chapter 1 from the black screen to the end of the locusts the way somebody plays it who wants to get on: nothing is waited for
## that a player would not wait for. What it was made of is in the lines "STORY ... spent" of the log (PhaseMeter).
func pace() -> void:
	await _pace(false)


## The same evening of somebody who plays with Arman's mug: chases him, flees from him, creeps up to him at night.
func mug_play() -> void:
	await _pace(true)


## The ride by the river and the night road, riding into Arman again and again with the real keys: the first fall of the evening, and
## then, the count put on to eight, the ninth, the tenth and the one after it.
func ram_arman() -> void:
	await menu_solo()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	var ride: RiversideStory = bot.story() as RiversideStory
	await bot.wait_for(func() -> bool: return ride.intro.step != BridgeIntro.Step.DARK and not bot.player().feet_locked, 60.0, "feet free")
	await bot.mount()
	_watch_the_falls(ride)
	await _ram(ride, PackedVector3Array(RiversideKit.ROUTE), func() -> bool: return ride.phase >= RiversideStory.Phase.FAR_RIDE)
	await bot.wait_for(func() -> bool: return ride.phase >= RiversideStory.Phase.FAR_RIDE, 60.0, "FAR_RIDE (time skip)")
	await _ram(ride, PackedVector3Array(_world(RiversideStory.ROUTE_FAR)), func() -> bool: return ride.phase >= RiversideStory.Phase.SHOPPING)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.SHOPPING, 40.0, "SHOPPING")
	bot.log_("RAM falls %d, heard %s" % [ArmanKnock.falls, ride.narrator.heard])


## Two of them: the guest rides into him by the river, and at night, the host's count put on to nine, for the tenth time. The host
## stops behind and watches.
func net_ram() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	var ride: RiversideStory = bot.story() as RiversideStory
	await _first_scene()
	await bot.mount()
	await _until("R:RIDE", 30.0)
	_watch_the_falls(ride, false)
	var is_night: Callable = func() -> bool: return bool(bot.level().get(&"is_night"))
	await _ram_or_watch(ride, PackedVector3Array(RiversideKit.ROUTE), is_night)
	await bot.wait_for(is_night, 60.0, "night")
	await bot.wait(4.0)
	if bot.role == "host":
		ArmanKnock.falls = 9
	await _ram_or_watch(ride, PackedVector3Array(_world(RiversideStory.ROUTE_FAR)), func() -> bool: return _phase_now() == "R:SHOPPING")
	bot.log_("RAM falls %d, heard %s" % [ArmanKnock.falls, ride.narrator.heard])


func _ram_or_watch(ride: RiversideStory, way: PackedVector3Array, stop: Callable) -> void:
	if bot.role != "host":
		await _ram(ride, way, stop)
		return
	while not stop.call() and bot.player() != null:
		await bot.get_tree().physics_frame
		var me: Player = bot.player()
		if me == null or me.vehicle == null:
			continue
		var along: float = PathWalker.project(way, me.global_position)
		if not ride.rammed.is_on():
			bot._steer(me, (PathWalker.point_at(way, along + 4.5) - me.global_position) * Vector3(1.0, 0.0, 1.0), false, 0.0)
		else:
			bot.release_all()
			bot.key(&"move_back", absf(me.vehicle.speed) > 0.5)
			bot.look_at_point(ride.friend.global_position + Vector3.UP * 1.3)
			if ride.rammed.step == ArmanKnock.Step.HOLDS and Engine.get_physics_frames() % 20 == 0:
				bot.shot("the_host_sees")
	bot.release_all()


func _watch_the_falls(ride: RiversideStory, is_hurried: bool = true) -> void:
	var step: int = 0
	while is_instance_valid(ride) and ride.is_inside_tree():
		await bot.get_tree().physics_frame
		if is_instance_valid(ride) and int(ride.rammed.step) != step:
			step = int(ride.rammed.step)
			bot.log_("FALL %d %s at %.0f m" % [ArmanKnock.falls, ArmanKnock.Step.find_key(step), ride.friend.distance])
			if step == ArmanKnock.Step.RIDES and ArmanKnock.falls == 1 and is_hurried:
				ArmanKnock.falls = 8
			bot.shot("fall_%d_%s" % [ArmanKnock.falls, ArmanKnock.Step.find_key(step)])


func _ram(ride: RiversideStory, way: PackedVector3Array, stop: Callable) -> void:
	var still: float = 0.0
	while not stop.call() and bot.player() != null:
		await bot.get_tree().physics_frame
		var me: Player = bot.player()
		if me == null or me.vehicle == null:
			continue
		var him: Vector3 = ride.friend.global_position
		var along: float = PathWalker.project(way, me.global_position)
		var is_ahead: bool = PathWalker.project(way, him) > along + 0.5
		var goal: Vector3 = him if is_ahead else PathWalker.point_at(way, along + 4.5)
		bot._steer(me, (goal - me.global_position) * Vector3(1.0, 0.0, 1.0), false, 0.0)
		bot.key(&"sprint", is_ahead)
		still = still + 1.0 / 60.0 if absf(me.vehicle.speed) < 0.5 and not ride.rammed.is_on() else 0.0
		if still >= 3.0:
			still = -10.0
			bot.shot("stands")
			bot.log_("RAM stands: he is %.1f m off at %.0f m, rides %s at %.1f, line %d, talk over %s" % [
				him.distance_to(me.global_position), ride.friend.distance, ride.friend.is_riding, ride.friend.speed, ride._line, ride.talk.is_over()])
	bot.release_all()


## How far the door of the toilet stands from its frame in each step of what happens behind it, as somebody outside sees it.
func _watch_the_toilet_door(ride: RiversideStory) -> void:
	var door: Door = bot.level().get_node(RiversideStory.DOOR_PATH) as Door
	var shut: float = door.rotation.y
	var most: float = 0.0
	var state: int = -1
	while is_instance_valid(ride) and ride.phase < RiversideStory.Phase.CHECK:
		# From the moment that there is something in there with him, until he throws it open.
		if ride.claws.state == ToiletScare.State.AWAY:
			shut = door.rotation.y
		elif not door.is_open:
			most = maxf(most, absf(angle_difference(shut, door.rotation.y)))
		if int(ride.claws.state) != state:
			state = int(ride.claws.state)
			bot.log_("DOOR claws %s, the shut door has moved %.3f at the most, open %s, ajar %s" % [ToiletScare.State.find_key(state), most, door.is_open, door.is_ajar])
			bot.look_at_point(door.global_position + Vector3.UP * 1.2)
			await bot.wait(0.5)
			bot.shot("door_%s" % ToiletScare.State.find_key(state))
		await bot.get_tree().physics_frame
	bot.log_("DOOR he is out, shut it had moved %.3f" % most)


func _count_the_bikes(where: String) -> void:
	var bikes: Array[Node] = bot.get_tree().get_nodes_in_group(&"vehicles")
	bot.log_("BIKES %s: %d for %d players" % [where, bikes.size(), Graybox.players(bot.get_tree()).size()])


## Each card about the mug, as it is read.
func _shoot_the_cards() -> void:
	Notebook.current.hint_given.connect(func(key: String, _codes: Dictionary) -> void:
		bot.log_("CARD %s" % key)
		await bot.wait(1.0)
		bot.shot("card_%s" % key))


func _pace(plays: bool) -> void:
	await menu_solo()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	var ride: RiversideStory = bot.story() as RiversideStory
	await bot.wait_for(func() -> bool: return ride.intro.step != BridgeIntro.Step.DARK and not bot.player().feet_locked, 60.0, "feet free")
	await bot.mount()
	if plays:
		_shoot_the_cards()
		await _tag(ride, PackedVector3Array(RiversideKit.ROUTE), func() -> bool: return ride.phase >= RiversideStory.Phase.FAR_RIDE)
	else:
		await bot.go(Array(RiversideKit.ROUTE), 2.5, false, func() -> bool: return ride.phase >= RiversideStory.Phase.FAR_RIDE, 60.0)
	await bot.wait_for(func() -> bool: return ride.phase >= RiversideStory.Phase.FAR_RIDE, 60.0, "FAR_RIDE (time skip)")
	await bot.wait(1.7)
	if bot.until == "river":
		ride.footage.end_clip()
		_save_reels()
		return
	if plays:
		await _tag(ride, PackedVector3Array(_world(RiversideStory.ROUTE_FAR)), func() -> bool: return ride.phase >= RiversideStory.Phase.SHOPPING)
	else:
		await bot.go(_world(RiversideStory.ROUTE_FAR), 2.5, false, func() -> bool: return ride.phase >= RiversideStory.Phase.SHOPPING, 40.0)
		bot.log_("PACE at the parking after %.1f s, he is %.1f m from it" % [ride.phase_time, PathWalker.length(ride._route) - ride.friend.distance])
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.SHOPPING, 40.0, "SHOPPING")
	await bot.tap(&"interact")
	await bot.go(_world(RiversideStory.WAY_IN.slice(0, 1)) + [ride.notes.notice.global_position + ride.notes.notice.global_basis.z * 1.3], 0.5, false, Callable(), 4.0)
	bot.look_at_point(ride.notes.notice.global_position)
	await bot.wait(2.0)
	await bot.go(_world(RiversideStory.WAY_IN.slice(0, 3)), 0.9)
	await _shop_and_pay(ride)
	await bot.go(_world([Vector3(1579.9, 9.2, -103.2), Vector3(1576.8, 9.2, -103.3), Vector3(1573.3, 9.2, -102.7)]), 0.4, false, Callable(), 6.0)
	_watch_the_toilet_door(ride)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CHECK, 60.0, "CHECK (he ran out)")
	await bot.go(_world(RiversideStory.WAY_IN.slice(2)), 0.8, false, func() -> bool: return ride.phase >= RiversideStory.Phase.LEAVE, 6.0)
	bot.look_at_point(RiversideKit.to_world(Vector3(1571.2, 11.0, -107.4)))
	await bot.wait_for(func() -> bool: return ride.phase >= RiversideStory.Phase.LEAVE, 45.0, "LEAVE")
	await _back_out()
	await bot.mount()
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TO_BRIDGE, 50.0, "TO_BRIDGE")
	await _pace_over_the_bridge(ride)
	await bot.go(_world(RiversideStory.ROUTE_ROAD), 2.5, false, func() -> bool: return ride.phase == RiversideStory.Phase.SKIP, 40.0)
	bot.log_("PACE by the river heard %s" % [ride.narrator.heard])
	if not await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level"):
		return
	bot.release_all()
	_save_reels()
	if bot.until == "reels":
		return
	var s: SteppeStory = bot.story() as SteppeStory
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE in the steppe")
	await bot.go(_steppe().road(s), 3.0, false, func() -> bool: return s.swarm.is_over(), 40.0)
	await bot.wait_for(func() -> bool: return s.swarm.is_over(), 60.0, "the locusts are gone")
	PhaseLog.note("steppe", "AFTER_THE_LOCUSTS", bot.get_tree())
	bot.log_("PACE heard %s" % [s.narrator.heard])
	if bot.until == "tree":
		await _steppe().on_to_the_tape(s)


## Along the way with the mug, until `stop`: whoever has it goes after Arman and hangs it on him a quarter of a second after they
## could; whoever has not flees from him when he is near. Where he listens they pedal softly.
func _tag(ride: RiversideStory, way: PackedVector3Array, stop: Callable) -> void:
	var could: float = 0.0
	var still: float = 0.0
	var stood: int = 0
	var rings_in: float = 2.0
	var had_for: float = 0.0
	while not stop.call() and bot.player() != null:
		await bot.get_tree().physics_frame
		var me: Player = bot.player()
		var bike: Vehicle = me.vehicle if me != null else null
		if bike == null or ride.mug == null:
			continue
		var along: float = PathWalker.project(way, me.global_position)
		var right: Vector3 = PathWalker.heading_at(way, along).cross(Vector3.UP)
		var his: Vector3 = ride.friend.global_position
		var his_along: float = PathWalker.project(way, his)
		var his_side: float = (his - PathWalker.point_at(way, his_along)).dot(right)
		var has_it: bool = ride.mug.holder == bot.multiplayer.get_unique_id()
		var gap: float = his_along - along
		had_for = had_for + 1.0 / 60.0 if has_it else 0.0
		if had_for >= 0.1 and had_for < 0.1 + 1.0 / 60.0 or had_for >= 1.5 and had_for < 1.5 + 1.0 / 60.0:
			bot.shot("mug_is_mine")
			var badge: MugBadge = ride.mug.badge
			bot.log_("BADGE %s in tree %s, %s, view %s, drawn at %s" % [badge.visible, badge.is_inside_tree(), badge.get_viewport().get_path(), badge.get_viewport().get_visible_rect(), badge.get_child(0).get_global_transform_with_canvas()])
		var side: float = 0.0
		if has_it and absf(gap) < 12.0:
			side = clampf(his_side + (-1.1 if his_side > 0.0 else 1.1), -1.4, 1.4)
		elif not has_it and gap < 0.0 and gap > -5.0:
			side = -1.2 if his_side > 0.0 else 1.2
		var quiet: bool = ride.mug.stage == MugGame.Stage.LISTENING
		var goal: Vector3 = PathWalker.point_at(way, along + 4.5) + right * side
		bot._steer(me, (goal - me.global_position) * Vector3(1.0, 0.0, 1.0), false, 0.0)
		bot.key(&"sprint", not quiet and ride.mug.stage == MugGame.Stage.TAG and (has_it and gap > 0.5 or not has_it and gap < 0.0 and gap > -8.0))
		bot.key(&"crouch", quiet)
		rings_in -= 1.0 / 60.0
		if quiet and not has_it and rings_in <= 0.0:
			rings_in = 3.0
			bot.tap(&"bike_bell")
		still = still + 1.0 / 60.0 if bike.speed < 0.8 else 0.0
		if still > 1.0:
			stood += 1
			still = 0.0
		could = could + 1.0 / 60.0 if has_it and ride.mug.in_reach(me) != MugGame.NOBODY else 0.0
		if could >= 0.25:
			could = -0.5
			bot.shot("mug_key")
			await _click()
	bot.log_("TAG stood still for %d s" % stood)
	bot.release_all()


## Every change of hands as this copy sees it, and how far from the holder's bike the mug is then drawn: both logs must agree.
func _watch_the_mug(ride: RiversideStory) -> void:
	ride.mug.hung.connect(func(from: int, to: int) -> void:
		await bot.wait(0.3)
		var bike: Node3D = ride.mug.look.anchor
		bot.log_("SEEN %d -> %d, stage %d, drawn on %s at %.2f m" % [
			from, to, ride.mug.stage, bike.get_path() if bike != null else ^"nothing",
			ride.mug.look.global_position.distance_to(bike.global_position) if bike != null else -1.0]))


func _click() -> void:
	for down: bool in [true, false]:
		var press: InputEventMouseButton = InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = Vector2(200.0, 200.0)
		Input.parse_input_event(press)
		for i: int in 3:
			await bot.get_tree().physics_frame


## As `_over_the_bridge`, without the pictures: over it, a look at the fall, and down to where one may ride again.
func _pace_over_the_bridge(ride: RiversideStory, from: int = 1) -> void:
	var bike: Vehicle = bot.player().vehicle
	if bike != null:
		var way: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_BACK[from]) - bike.global_position
		bike.rotation.y = atan2(-way.x, -way.z)
	await bot.go(_world(RiversideStory.ROUTE_BACK.slice(from)), 2.5, false, func() -> bool: return bot.player().vehicle == null)
	await bot.go(_world(RiversideStory.ROUTE_BACK.slice(4)), 2.0)
	await _move_the_fence(ride)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CROSSING, 60.0, "CROSSING")
	if bot.until == "bridge":
		bot.log_("PACE up to the bridge heard %s" % [ride.narrator.heard])
		bot.get_tree().quit()
		await bot.wait(60.0)
	bike = bot.player().vehicle
	if bike != null:
		bike.return_to(RiversideKit.to_world(Vector3(1505.4, 9.6, -61.5)) + Vector3.UP * 0.3)
		bike.rotation.y = PathWalker.yaw_of(Vector3.RIGHT)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(0, 1)), 0.3)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(1, 2)), 0.6)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, 10)), 1.2)
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	await bot.wait_for(func() -> bool: return ride.collapse.is_way_back_gone(), 40.0, "the way back falls")
	await _give_him_a_hand(ride)
	await bot.wait_for(func() -> bool: return ride.hand.step == BridgeHand.Step.AFTER, 20.0, "he is out")
	await bot.wait_for(func() -> bool: return not bot.player().feet_locked, 20.0, "feet free after the fall")
	await _blink_at_the_light(ride.light_talk)
	bot.log_("PACE the fall is over, feet free")
	await _down_the_hill()


## Arman hangs over the edge: E, as the prompt says, until he is out.
func _give_him_a_hand(ride: RiversideStory) -> void:
	var interactor: Interactor = bot.player().get_node(^"%Interactor") as Interactor
	if not await bot.wait_for(func() -> bool: return interactor.called_to != null, 6.0, "he needs a hand"):
		return
	await bot.wait(0.2)
	bot.log_("PACE prompt '%s' at %.2f s" % [bot._prompt(), ride.hand.seconds()])
	bot.shot("he_asks")
	bot.key(&"interact", true)
	for index: int in 5:
		await bot.wait(0.7)
		bot.shot("held_%d" % index)
		bot.log_("PACE at %.2f s: held by %d and %d" % [ride.hand.seconds(), ride.hand.main, ride.hand.second])
	await bot.wait(BridgeHand.climbs_at() - ride.hand.seconds() + 0.6)
	bot.key(&"interact", false)
	bot.log_("PACE held him: by %d and %d, helped %s" % [ride.hand.main, ride.hand.second, ride.hand.was_helped])


## Towards the far light, and the flashlight on and off.
func _blink_at_the_light(answers: LightTalk) -> void:
	var way: Vector3 = answers.light.way_from(bot.player().global_position)
	bot.look_at_point(bot.player().global_position + Vector3.UP * 1.6 + way * 50.0)
	await bot.wait(1.5)
	for time: int in 2:
		await bot.tap(&"flashlight")
		await bot.wait(0.7)
	bot.log_("PACE blinked; the light blinks back: %s" % await bot.wait_for(func() -> bool: return answers.light.is_blinking(), 4.0, "it answers"))
	_watch_the_light()


## Through both levels: when the far light blinks from here on, and how often.
func _watch_the_light() -> void:
	var was: int = 0
	var ride: RiversideStory = bot.story() as RiversideStory
	if ride != null:
		ride.talk.said.connect(func(line: String) -> void: bot.log_("PACE says %s" % line))
	for tick: int in 9000:
		await bot.get_tree().physics_frame
		var light: FarLight = bot.level().get(&"far_light") as FarLight if is_instance_valid(bot.level()) else null
		var now: int = light._blinks if light != null else 0
		if now > 0 and was == 0:
			bot.log_("PACE the light blinks %d times, covered %.2f, phase %s" % [now, light.covered, _phase_now()])
		was = now


## Into the saddle where the feet are free again, and down past the sign (the host alone knows where one may ride: a guest just
## tries).
func _down_the_hill() -> void:
	var may_ride: Callable = func() -> bool: return bot.role == "join" or not WalkBikeZone.covers(bot.get_tree(), bot.player().global_position)
	await bot.wait_for(may_ride, 90.0, "one may ride again")
	await bot.wait(0.5)
	bot.log_("PACE over with the bike in hand: %s" % bot.player().is_pushing())
	if bot.player().is_pushing():
		await bot.tap_key(_key_of(&"push_bike"))
	await bot.mount()
	# Only what lies below: a bike left on the other side waits at the foot of the hill.
	var way: Array = _world(RiversideStory.ROUTE_OVER.slice(9))
	var here: float = PathWalker.project(PackedVector3Array(way), bot.player().global_position)
	way = way.filter(func(at: Vector3) -> bool: return PathWalker.project(PackedVector3Array(way), at) > here + 1.0)
	await bot.go(way, 2.5, false, func() -> bool: return bot.story() is SteppeStory, 20.0)


## Off the bike, up to the fence and E held until it stands aside, as a player does who reads the hint.
func _move_the_fence(ride: RiversideStory) -> void:
	if not await bot.wait_for(func() -> bool: return ride.gate.may_be_moved() or ride.gate.is_open, 30.0, "the fence may be moved"):
		return
	if bot.player().vehicle != null:
		await bot.tap(&"interact")
	var at: Vector3 = ride.gate.point.global_position
	await bot.go([at], 1.6, false, func() -> bool: return ride.gate.is_open, 6.0)
	bot.look_at_point(at)
	await bot.wait(0.2)
	bot.log_("PACE at the fence, prompt '%s'" % bot._prompt())
	bot.key(&"interact", true)
	await bot.wait_for(func() -> bool: return ride.gate.is_open, 10.0, "the fence is moved")
	bot.key(&"interact", false)
	# Back to the bike, round the end of the panel that was moved: it goes over the bridge with them.
	await bot.wait(0.3)
	var opening: Vector3 = _world([RiversideStory.ROUTE_OVER[0]])[0]
	var bike: Vehicle = bot.nearest_bike()
	if bike != null:
		var road_side: Vector3 = Vector3(bike.global_position.x - 1.2, opening.y, opening.z)
		await bot.go([opening, road_side, Vector3(road_side.x, opening.y, bike.global_position.z)], 0.8, false, Callable(), 5.0)
	await bot.mount()


func riverside() -> void:
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory, 60.0, "riverside level")
	await bot.wait(2.0)
	bot.shot("chapter_card")
	var ride: RiversideStory = bot.story() as RiversideStory
	for index: int in 8:
		bot.shot("intro_%d" % index)
		await bot.wait(5.0)
		if ride.intro.step == BridgeIntro.Step.OVER:
			break
	await bot.wait_for(func() -> bool: return ride.intro.step == BridgeIntro.Step.OVER, 60.0, "the first scene")
	bot.log_("feet free: %s, heard %s" % [not bot.player().feet_locked, ride.narrator.heard])
	await bot.wait(1.0)
	bot.shot("start")
	await bot.mount()
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.RIDE, 20.0, "RIDE")
	_shots_while(ride, RiversideStory.Phase.RIDE, 12.0, "ride")
	await bot.go(Array(RiversideKit.ROUTE), 2.5, false, func() -> bool: return ride.phase != RiversideStory.Phase.RIDE)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.FAR_RIDE, 20.0, "FAR_RIDE (time skip)")
	await bot.wait(3.5)
	bot.shot("far_start")
	_shots_while(ride, RiversideStory.Phase.FAR_RIDE, 8.0, "far_ride")
	await bot.go(_world(RiversideStory.ROUTE_FAR), 2.5)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.SHOPPING, 40.0, "SHOPPING")
	await bot.wait(0.5)
	await bot.tap(&"interact")
	await bot.wait(0.5)
	bot.log_("dismounted: %s at %s" % [bot.player().vehicle == null, bot._where()])
	await _read_the_notice(ride)
	var inside: Array = _world(RiversideStory.WAY_IN.slice(0, 3))
	await bot.go(inside, 0.9)
	bot.look_at_point(RiversideKit.to_world(RiversideStory.CASHIER_AT) + Vector3.UP * 1.5)
	await bot.wait(0.5)
	bot.shot("counter_empty")
	await _shop_and_pay(ride)
	# Where one sees past the door he leaves ajar.
	await bot.go(_world([Vector3(1579.9, 9.2, -103.2), Vector3(1576.8, 9.2, -103.3), Vector3(1573.3, 9.2, -102.7)]), 0.4, false, Callable(), 6.0)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.INSIDE, 60.0, "INSIDE (he is in the toilet)")
	for index: int in 4:
		bot.look_at_point(ride.claws.window())
		await bot.wait(1.0)
		bot.shot("hall_wait")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CHECK, 60.0, "CHECK (he ran out)")
	await bot.go(_world(RiversideStory.WAY_IN.slice(2, 4)), 0.9)
	bot.look_at_point(ride.friend.global_position + Vector3.UP * 1.4)
	await bot.wait(1.0)
	bot.shot("he_tells")
	await bot.go(_world(RiversideStory.WAY_IN.slice(4)), 0.8, false, func() -> bool: return ride.phase >= RiversideStory.Phase.LEAVE, 6.0)
	bot.look_at_point(RiversideKit.to_world(Vector3(1571.2, 11.0, -107.4)))
	await bot.wait(0.6)
	bot.shot("toilet")
	await bot.wait_for(func() -> bool: return ride.phase >= RiversideStory.Phase.LEAVE, 45.0, "LEAVE")
	await _back_out()
	await bot.mount()
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TO_BRIDGE, 50.0, "TO_BRIDGE")
	await _over_the_bridge(ride)
	bot.log_("heard %s" % [ride.narrator.heard])
	_shots_while(ride, RiversideStory.Phase.TO_SKIP, 8.0, "to_skip")
	await bot.go(_world(RiversideStory.ROUTE_ROAD.slice(1)), 2.5, false, func() -> bool: return ride.phase == RiversideStory.Phase.SKIP)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 30.0, "steppe level")


## The glass door of the shop with the notice on it, straight from the menu: how long is it shut before somebody who just
## walks in with W down (`until=walk`; `until=quiet`: and nobody is talking), who stands and reads (`until=read`), or who reaches for its handle (`until=hand`)?
func shop_door() -> void:
	await menu_solo()
	await bot.wait(5.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	ride.intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait(8.0)
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		(node as Vehicle).release_rider(1)
	ride.friend.dismount(Transform3D(Basis(Vector3.UP, ride.friend.rotation.y), ride.on_ground([RiversideStory.PARKING])[0]))
	ride._shop_step = 0
	ride._go(RiversideStory.WAY_IN.slice(0, RiversideStory.AT_DOOR_INDEX + 1), RiversideStory.IN_SPEED, RiversideStory.Phase.SHOPPING)
	# The longest talk of the way here, still being said when one stands at the door.
	ride.talk.play(ChapterOneTalks.MONEY + ChapterOneTalks.DOG + ChapterOneTalks.MONEY, ride.friend.global_position)
	var door: Door = bot.level().find_children("ShopDoor", "ShopDoor", true, false)[0].get(&"door") as Door
	var notice: Node3D = ride.notes.notice
	var out: Vector3 = notice.global_basis.z.normalized()
	var hangs: Vector3 = notice.global_position
	bot.teleport(Vector3(hangs.x, bot.player().global_position.y + 0.1, hangs.z) + out * 5.0)
	await bot.wait(0.5)
	bot.log_("SHOP he is %s, door open %s, my floor %.1f" % [RiversideKit.to_model(ride.friend.global_position), door.is_open, bot.player().global_position.y])
	await bot.wait_for(func() -> bool: return door.is_open, 40.0, "he goes in")
	await bot.wait_for(func() -> bool: return not door.is_open, 20.0, "it falls shut behind him")
	if bot.until == "quiet":
		await bot.wait_for(ride.talk.is_over, 30.0, "nobody talks")
	else:
		ride.talk.play(ChapterOneTalks.MONEY + ChapterOneTalks.DOG + ChapterOneTalks.MONEY, ride.friend.global_position)
	bot.look_at_point(hangs)
	bot.shot("before")
	bot.key(&"move_forward", true)
	var near_at: int = -1
	var opened_at: int = -1
	var from: int = Time.get_ticks_msec()
	var pressed: bool = false
	while Time.get_ticks_msec() - from < 15000 and opened_at < 0:
		await bot.get_tree().physics_frame
		var gap: float = ((bot.player().global_position - hangs) * Vector3(1.0, 0.0, 1.0)).length()
		if near_at < 0 and gap < 1.5:
			near_at = Time.get_ticks_msec()
			bot.shot("near")
			if not bot.until in ["walk", "quiet"]:
				bot.key(&"move_forward", false)
		if near_at > 0 and bot.until == "hand" and not pressed and Time.get_ticks_msec() - near_at > 700:
			pressed = true
			for height: float in [0.0, 0.1, -0.1, 0.2, -0.3]:
				bot.look_at_point(door.to_global(Vector3(0.8, 1.05 + height, 0.0)))
				await bot.wait(0.1)
				if bot._prompt() == "PROMPT_OPEN":
					break
			bot.log_("SHOP the hand at the door: prompt %s, open %s" % [bot._prompt(), door.is_open])
			bot.shot("hand")
			near_at = Time.get_ticks_msec()
			bot.tap(&"interact")
		if near_at > 0 and door.is_open:
			opened_at = Time.get_ticks_msec()
	bot.log_("SHOP %s: open %.2f s after %s, waits left %.1f, notice said %s" % [bot.until, (opened_at - near_at) / 1000.0, "E" if pressed else "coming near", float(ride.get(&"_door_waits")), ride.narrator.heard.has("S3_FLYER")])
	_check("it opens", opened_at > 0)
	bot.shot("open")
	bot.key(&"move_forward", true)
	await bot.wait(2.5)
	bot.release_all()
	bot.log_("SHOP inside: %s, heard %s" % [ride.shop.is_inside(bot.player().global_position), ride.narrator.heard])
	_check("gets in", ride.shop.is_inside(bot.player().global_position), "%s" % RiversideKit.to_model(bot.player().global_position))


## The notice on the shop's door, cattle tag 0417: whoever stands before it reads it out.
func _read_the_notice(ride: RiversideStory) -> void:
	var notice: Node3D = ride.notes.notice
	# It hangs on the leaf of the door, and the door opens by itself for whoever comes near: what is seen of it from where?
	var door: Door = bot.level().find_children("ShopDoor", "ShopDoor", true, false)[0].get(&"door") as Door
	var out: Vector3 = notice.global_basis.z.normalized() * (-1.0 if ride.notes.notice.global_basis.z.dot(bot.player().global_position - notice.global_position) < 0.0 else 1.0)
	var hangs: Vector3 = notice.global_position
	for far: float in [2.6, 2.1, 1.8, 1.5, 1.2]:
		bot.teleport(Vector3(hangs.x, bot.player().global_position.y + 0.1, hangs.z) + out * far)
		await bot.wait(0.4)
		bot.look_at_point(notice.global_position)
		await bot.wait(0.8)
		var to_me: Vector3 = (bot.player().global_position - notice.global_position) * Vector3(1.0, 0.0, 1.0)
		bot.log_("NOTICE from %.1f m: door open %s, prompt %s, the sheet is turned %.0f deg from me, said %s" % [
			far, door.is_open, bot._prompt(), rad_to_deg(notice.global_basis.z.angle_to(to_me)), ride.narrator.heard.has("S3_FLYER")])
		bot.shot("notice_%d_cm" % roundi(far * 100.0))
	await bot.go(_world(RiversideStory.WAY_IN.slice(0, 1)) + [notice.global_position + notice.global_basis.z * 1.3], 0.5, false, Callable(), 4.0)
	bot.look_at_point(notice.global_position)
	await bot.wait(0.5)
	bot.shot("notice")
	var is_said: bool = await bot.wait_for(func() -> bool: return ride.narrator.heard.has("S3_FLYER"), 12.0, "the notice is read out")
	_check("notice_read", is_said, "prompt %s at %s" % [bot._prompt(), bot._where()])
	await bot.tap(&"interact")
	await bot.wait(0.5)
	bot.shot("notice_near")
	await bot.tap(&"interact")
	await bot.wait(0.3)
	if bot.until == "notice":
		bot.get_tree().quit()
		await bot.wait(60.0)


## The tape off its shelf, to the door with it, the cashier's scene, and the bill paid at the till.
func _shop_and_pay(ride: RiversideStory) -> void:
	var shop: AzsShop = ride.shop
	# The tape is on the side of the counter, the dog food in the aisle behind it.
	var ways: Dictionary[int, Array] = {
		ShopGoods.Good.TAPE: [Vector3(1576.9, 9.2, -101.0)],
		ShopGoods.Good.DOG_FOOD: [Vector3(1576.8, 9.2, -103.3), Vector3(1574.4, 9.2, -103.7), Vector3(1574.4, 9.2, -101.0)],
	}
	for good: int in ways:
		await bot.go(_world(ways[good]), 0.4)
		# Standing still first: a step more after the look and the shelf is no longer in front.
		await bot.wait(0.5)
		bot.look_at_point(shop.shelves[good].global_position)
		await bot.wait(0.4)
		var ray: Interactor = bot.player().get_node(^"%Interactor") as Interactor
		bot.log_("shelf prompt: %s at %s, looking at %s" % [
			bot._prompt(), RiversideKit.to_model(bot.player().global_position), ray.get_collider()])
		bot.shot("shelf")
		await bot.tap(&"interact")
		await bot.wait(0.5)
	bot.log_("bill %d, tape %s" % [shop.ledger.bill(), ItemCatalog.carried(bot.player(), ItemCatalog.TAPE) != null])
	await bot.go(_world([Vector3(1574.4, 9.2, -103.7), Vector3(1576.8, 9.2, -103.3)]), 0.5)
	await bot.wait_for(func() -> bool: return ride._shop_step >= 3, 30.0, "Arman waits aside")
	await bot.go(_world([Vector3(1576.7, 9.2, -99.6)]), 0.4, false, func() -> bool: return ride.phase != RiversideStory.Phase.SHOPPING)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CAUGHT, 5.0, "CAUGHT")
	for index: int in 5:
		bot.look_at_point(ride.cashier.figure.global_position + Vector3.UP * 1.5)
		await bot.wait(0.25 if index < 2 else 1.1)
		bot.look_at_point(ride.cashier.figure.global_position + Vector3.UP * 1.5)
		await bot.wait(0.05)
		bot.shot("cashier_scare")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TALK, 8.0, "TALK")
	await bot.wait(1.5)
	bot.shot("cashier_talk")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.PAYING, 40.0, "PAYING")
	await bot.go(_world([Vector3(1576.9, 9.2, -103.3), Vector3(1579.9, 9.2, -103.2), AzsShop.COUNTER_SPOT]), 0.6)
	await _lay_down_everything(shop)
	await bot.wait_for(func() -> bool: return is_instance_valid(shop.menu), 5.0, "the till's menu")
	await bot.wait(0.8)
	bot.shot("till_menu")
	if is_instance_valid(shop.menu):
		(shop.menu.find_child("Pay", true, false) as Button).pressed.emit()
	for index: int in 4:
		await bot.wait(0.45)
		bot.shot("rung_up_%d" % index)
	await bot.wait_for(func() -> bool: return ride.phase >= RiversideStory.Phase.PAID, 5.0, "PAID")
	bot.log_("purse %d, menu open %s" % [shop.ledger.purse, is_instance_valid(shop.menu)])


## Each thing with an E of its own, the eyes on the counter; at the pace of somebody who reads the prompt.
func _lay_down_everything(shop: AzsShop) -> void:
	for press: int in 12:
		bot.look_at_point(shop.to_global(CounterShow.FIRST + Vector3.UP * 0.05))
		await bot.wait(0.25)
		if shop.to_lay(bot.player()).is_empty():
			return
		await bot.tap(&"interact")
		await bot.wait(0.1)
		bot.shot("laid_%d" % press)
		await bot.wait(0.2)


## Two copies at the till: each carries two things of their own, the guest first tries what is not theirs to do.
## arg role=host|join.
func net_counter() -> void:
	await _core().counter()


## Alone by the river: the lamps before the first, the quiet pass with a ring, and a fall into the grass; many pictures.
func river_play() -> void:
	await menu_solo()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	var ride: RiversideStory = bot.story() as RiversideStory
	await bot.wait_for(func() -> bool: return ride.intro.step != BridgeIntro.Step.DARK and not bot.player().feet_locked, 60.0, "feet free")
	await bot.mount()
	_film(0.5, "river", func() -> bool: return ride.phase >= RiversideStory.Phase.FAR_RIDE)
	var before: Array = Array(RiversideKit.ROUTE).filter(func(at: Vector3) -> bool: return at.z > ride.couple.global_position.z + 14.0)
	await bot.go(before, 2.5, false)
	bot.log_("RIVER hush %s, lamps %d, heard %s" % [BenchHush.Step.find_key(ride.hush.step), ride.lamps.burning, ride.narrator.heard])
	_look_at_the_bench(ride)
	ride.bell.rung.connect(func(peer: int, _voice: BikeBell.Voice) -> void:
		bot.log_("RIVER ring of %d, %.1f m from them, hush %s" % [peer, bot.player().global_position.distance_to(ride.couple.global_position), BenchHush.Step.find_key(ride.hush.step)]))
	await bot.tap(&"bike_bell")
	var after: Array = Array(RiversideKit.ROUTE).filter(func(at: Vector3) -> bool: return at.z <= ride.couple.global_position.z + 14.0 and at.z > ride.couple.global_position.z - 40.0)
	await bot.go(after, 2.5, false)
	_check("both looked after the bell", ride.hush.rung == 1, "rung %d" % ride.hush.rung)
	await _fall_into_the_grass()
	bot.log_("RIVER heard %s" % [ride.narrator.heard])


## Alone, standing on the pedals all along the river: where are they when the picture goes, and what did they ride towards?
func river_dash() -> void:
	await menu_solo()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	var ride: RiversideStory = bot.story() as RiversideStory
	await bot.wait_for(func() -> bool: return ride.intro.step != BridgeIntro.Step.DARK and not bot.player().feet_locked, 60.0, "feet free")
	await _dash_to_the_night(false)


## Two copies: the host dashes, the guest comes after at a crawl.
func net_dash() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await _first_scene()
	await _dash_to_the_night(bot.role != "host")


## Shift all the way, the bell every now and then; or `slow`, pedalling softly.
func _dash_to_the_night(slow: bool) -> void:
	var level: Node = bot.level()
	await bot.mount()
	var player: Player = bot.player()
	var stamina: Stamina = player.get_node(^"%Stamina") as Stamina
	var is_night: Callable = func() -> bool: return bool(level.get(&"is_night"))
	var told: Dictionary = {"dash": 0.0, "least": INF, "cut": false, "black": false, "said": 0.0}
	var clock: float = Time.get_ticks_msec() * 0.001
	var watch: Callable = func() -> bool:
		if not is_instance_valid(player) or is_night.call():
			return true
		var now: float = Time.get_ticks_msec() * 0.001 - clock
		var z: float = player.global_position.z
		var is_black: bool = (level.get(&"_black") as ColorRect).color.a > 0.9
		if not is_black:
			told["least"] = minf(float(told["least"]), z)
		if now - float(told["said"]) >= 2.0:
			told["said"] = now
			if not slow and int(now) % 6 < 2:
				bot.tap(&"bike_bell")
			var bike: Vehicle = player.vehicle
			bot.log_("DASH %.0f s z %.0f, %.1f m/s, legs %.2f%s, he %.0f" % [
				now, z, bike.speed if bike != null else 0.0, stamina.legs, " spent" if stamina.are_legs_spent else "",
				(bot.story() as RiversideStory).friend.global_position.z])
		if bool(level.get(&"_is_cutting")) and not bool(told["cut"]):
			told["cut"] = true
			bot.log_("DASH last words begin at z %.1f after %.1f s" % [z, now])
		if is_black and not bool(told["black"]):
			told["black"] = true
			bot.log_("DASH black at z %.1f after %.1f s" % [z, now])
		return false
	_film(0.7, "dash", is_night)
	bot.key(&"crouch" if slow else &"sprint", true)
	await bot.go(Array(RiversideKit.ROUTE).slice(0, -1) + [Vector3(-3.3, 0.0, 6.0)], 3.0, false, watch, 90.0)
	while not bool(watch.call()):
		bot.key(&"move_forward", true)
		await bot.wait(0.05)
	bot.release_all()
	bot.log_("DASH over: nearest to the old fence %.1f m; heard %s" % [float(told["least"]) - 1.5, (bot.story() as RiversideStory).narrator.heard])
	await bot.wait(6.0)


## Alone: only the fall, right after the start.
func river_fall() -> void:
	await menu_solo()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	var ride: RiversideStory = bot.story() as RiversideStory
	await bot.wait_for(func() -> bool: return ride.intro.step != BridgeIntro.Step.DARK and not bot.player().feet_locked, 60.0, "feet free")
	await bot.mount()
	await bot.go(Array(RiversideKit.ROUTE).slice(0, 3), 2.5, false, func() -> bool: return bot.player().global_position.z < 380.0)
	await _fall_into_the_grass()


## Off the path, onto the grass towards the road, and the brake with the handlebar over.
func _fall_into_the_grass() -> void:
	var bike: Vehicle = bot.player().vehicle
	var falls: int = bike.spill.falls
	await bot.go([bike.global_position + Vector3(-7.5, 0.0, -9.0), bike.global_position + Vector3(-9.0, 0.0, -18.0)], 2.5)
	bot.key(&"move_forward", true)
	await bot.wait(0.3)
	bot.log_("RIVER on %s at %.1f m/s" % [bike.floor_kind(), bike.speed])
	bot.key(&"move_forward", false)
	bot.key(&"move_back", true)
	bot.key(&"move_left", true)
	for frame: int in 14:
		await bot.wait(0.12)
		bot.log_("RIVER %s %.1f m/s, slip %.2f, easy %s" % [bike.floor_kind(), bike.speed, bike.spill.slip, bike.is_easy()])
		bot.shot("fall")
	bot.release_all()
	_check("a fall into the grass", bike.spill.falls == falls + 1, "falls %d, %s, slip %.2f" % [bike.spill.falls, bike.floor_kind(), bike.spill.slip])
	_check("nothing is broken", not bike.is_wrecked and not bot.player().is_dead)
	await bot.wait(1.5)
	bot.look_at_point(bike.global_position)
	await bot.wait(0.3)
	bot.shot("it_lies")
	_check("back in the saddle", await bot.mount())
	await bot.wait(1.0)
	bot.shot("rides_on")


## A picture every so often until `stop` (not awaited).
func _film(every: float, called: String, stop: Callable) -> void:
	while is_instance_valid(bot) and is_instance_valid(bot.player()) and not bool(stop.call()):
		await bot.wait(every)
		bot.shot(called)


func _back_out() -> void:
	var out: Array = _world(RiversideStory.WAY_IN)
	out.reverse()
	await bot.go(out, 0.8)


func _key_of(action: StringName) -> Key:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			return (event as InputEventKey).physical_keycode
	return KEY_NONE


## From the road by the station over the broken bridge, down to the far bank and onto the bike again.
## `from`: the point of the way back he heads for first.
func _over_the_bridge(ride: RiversideStory, from: int = 1) -> void:
	# A test aid: the bot cannot turn a bike round among the parked ones, a player walks it.
	var bike: Vehicle = bot.player().vehicle
	if bike != null:
		var way: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_BACK[from]) - bike.global_position
		bike.rotation.y = atan2(-way.x, -way.z)
	await bot.go(_world(RiversideStory.ROUTE_BACK.slice(from)), 2.5, false, func() -> bool: return bot.player().vehicle == null)
	bot.log_("at the bridge, pushing: %s" % bot.player().is_pushing())
	await bot.go(_world(RiversideStory.ROUTE_BACK.slice(4)), 2.0)
	bot.look_at_point(RiversideKit.to_world(BridgeGate.LEFT.lerp(BridgeGate.RIGHT, 0.4)) + Vector3.UP)
	await bot.wait(0.3)
	bot.shot("bridge_shut")
	await bot.wait_for(func() -> bool: return ride.gate.is_open, 60.0, "the fence is dragged aside")
	await bot.wait(1.2)
	bot.shot("bridge_opens")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CROSSING, 40.0, "CROSSING")
	# The same test aid: his bike straight before the opening; a few metres on he is put on his feet.
	bike = bot.player().vehicle
	if bike != null:
		bike.return_to(RiversideKit.to_world(Vector3(1505.4, 9.6, -61.5)) + Vector3.UP * 0.3)
		bike.rotation.y = PathWalker.yaw_of(Vector3.RIGHT)
	bot.look_at_point(ride.friend.global_position + Vector3.UP)
	await bot.wait(0.3)
	bot.shot("bridge_start")
	_shots_while(ride, RiversideStory.Phase.CROSSING, 12.0, "bridge")
	# With a bike in hand he has to come at the gap between the blocks straight.
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(0, 1)), 0.3)
	bot.log_("at the gap, pushing: %s" % bot.player().is_pushing())
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(1, 2)), 0.6)
	(bot.level().get(&"collapse") as BridgeCollapse).way_back_gone.connect(func() -> void:
		var me: Vector3 = bot.player().global_position
		bot.log_("BRIDGE goes now: I at %s, in sight %s, he at %s" % [RiversideKit.to_model(me).snapped(Vector3.ONE * 0.1), (bot.level().get(&"collapse") as BridgeCollapse).is_seen_from(me), RiversideKit.to_model(ride.friend.global_position).snapped(Vector3.ONE * 0.1)])
		await bot.wait(1.5)
		bot.shot("goes_now")
		bot.log_("BRIDGE 1.5 s later: feet locked %s, looks to %.0f degrees" % [bot.player().feet_locked, rad_to_deg(bot.player().rotation.y)]))
	# On the far part he turns round for his friend, as people do; `until=ahead` runs on without looking.
	var turns_at: int = RiversideStory.ROUTE_OVER.size() if bot.until == "ahead" else 10
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, turns_at)), 1.2, bot.until == "ahead")
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	var collapse: BridgeCollapse = bot.level().get(&"collapse")
	await bot.wait_for(func() -> bool: return collapse.is_way_back_gone(), 40.0, "the way back falls")
	bot.log_("BRIDGE he is at %s, I at %s" % [RiversideKit.to_model(ride.friend.global_position).snapped(Vector3.ONE * 0.1), RiversideKit.to_model(bot.player().global_position).snapped(Vector3.ONE * 0.1)])
	for i: int in 16:
		await bot.wait(0.5)
		bot.shot("bridge_falls")
	bot.log_("BRIDGE feet locked %s, looks to %.0f degrees" % [bot.player().feet_locked, rad_to_deg(bot.player().rotation.y)])
	# He waits for him where they get on again. Straight towards him is over the parapet and into the river.
	for index: int in 5:
		bot.look_at_point(ride.friend.global_position + Vector3.UP * 1.3)
		await bot.wait(3.0)
		bot.shot("gap_%d" % index)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(mini(turns_at, RiversideStory.ROUTE_OVER.size() - 2))), 1.5)
	bot.look_at_point((bot.level().find_child("sign_directions", true, false) as VisualInstance3D).global_transform * Vector3(1531.4, 3.8, 63.6))
	await bot.wait(0.5)
	bot.shot("sign")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TO_SKIP, 90.0, "TO_SKIP")
	bot.log_("pushing after the bridge: %s" % bot.player().is_pushing())
	if bot.player().is_pushing():
		await bot.tap_key(_key_of(&"push_bike"))
	await bot.mount()


## Only the bridge as somebody plays it who gives Arman a hand and blinks at the light, with pictures of it.
func bridge_hand() -> void:
	await menu_solo()
	await bot.wait(5.0)
	(bot.story() as RiversideStory).intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait(5.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	var start: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_BACK[2]) + Vector3.UP * 0.3
	var bike: Vehicle = bot.level().get_node(^"Bike0") as Vehicle
	bike.release_rider(1)
	bike.return_to(start)
	bike.rotation.y = PI
	bike.seat(bot.player())
	ride.friend.mount()
	ride._go(RiversideStory.ROUTE_BACK.slice(3), RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_BRIDGE)
	await _pace_over_the_bridge(ride, 3)
	bot.log_("PACE heard %s" % [ride.narrator.heard if is_instance_valid(ride) else []])


## Only the bridge: the station is skipped.
func bridge() -> void:
	await menu_solo()
	await bot.wait(5.0)
	(bot.story() as RiversideStory).intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait(5.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	var start: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_BACK[2]) + Vector3.UP * 0.3
	var bike: Vehicle = bot.level().get_node(^"Bike0") as Vehicle
	bike.release_rider(1)
	bike.return_to(start)
	bike.rotation.y = PI
	bike.seat(bot.player())
	ride.friend.mount()
	ride._go(RiversideStory.ROUTE_BACK.slice(3), RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_BRIDGE)
	await _over_the_bridge(ride, 3)
	bot.log_("bike under him: %s, phase %s" % [bot.player().vehicle != null, RiversideStory.Phase.keys()[ride.phase]])


## The gap between the blocks on the bridge from several sides, on foot and with the bike in hand: what stops him?
func gap() -> void:
	await menu_solo()
	await bot.wait(4.0)
	(bot.story() as RiversideStory).intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait(4.0)
	bot.story().set_physics_process(false)
	(bot.story() as RiversideStory).gate.open_at_once()
	var me: Player = bot.player()
	var bike: Vehicle = bot.level().get_node(^"Bike0") as Vehicle
	var push: BikePush = bike.get_node(NodePath(BikePush.NODE_NAME)) as BikePush
	bike.release_rider(1)
	await bot.wait(0.5)
	var through: Vector3 = RiversideKit.to_world(Vector3(1505.6, 9.7, -53.0))
	for with_bike: bool in [false, true]:
		for x: float in [1503.6, 1504.6, 1505.2, 1505.6, 1506.2, 1507.2]:
			push.release()
			bike.return_to(RiversideKit.to_world(Vector3(1509.0, 9.6, -62.0)) + Vector3.UP * 0.3)
			var from: Vector3 = RiversideKit.to_world(Vector3(x, 9.5, -58.5)) + Vector3.UP * 0.3
			bot.teleport(from)
			me.rotation.y = atan2(-(through - from).x, -(through - from).z)
			await bot.wait(0.3)
			if with_bike:
				bike.return_to(from + me.global_basis.x * 0.8)
				await bot.wait(0.2)
				bot.log_("took the bike: %s" % push.take(me))
			var passed: bool = await bot.go([through], 0.6, false, Callable(), 2.5)
			var held_by: Array = []
			for index: int in me.get_slide_collision_count():
				var hit: KinematicCollision3D = me.get_slide_collision(index)
				var body: Node = hit.get_collider() as Node
				held_by.append("%s/%s by %s normal %s" % [body.get_parent().name, body.name, (hit.get_local_shape() as Node).name, hit.get_normal().snapped(Vector3.ONE * 0.1)])
			bot.log_("GAP x %.1f bike %s: %s at %s %s" % [x, with_bike, "through" if passed else "STOPPED", RiversideKit.to_model(me.global_position).snapped(Vector3.ONE * 0.01), [] if passed else held_by])


func _world(points: Variant) -> Array:
	var made: Array = []
	for p: Vector3 in points:
		made.append(RiversideKit.to_world(p))
	return made


func _shots_while(node: Node, phase: int, every: float, name_: String) -> void:
	while is_instance_valid(node) and int(node.get(&"phase")) == phase and node.is_inside_tree():
		await bot.wait(every)
		if is_instance_valid(node) and int(node.get(&"phase")) == phase:
			bot.shot(name_)


# ---- the steppe -----------------------------------------------------------------------------------------

func _m(names: Array) -> Array:
	var made: Array = []
	for n: String in names:
		made.append(bot.marker(n))
	return made


func steppe_only() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_go_to_level", 13)
	await steppe()


## The steppe is its own file (`steppe_bot.gd`).
func _steppe() -> RefCounted:
	var made: RefCounted = STEPPE_BOT.new() as RefCounted
	made.set(&"bot", bot)
	made.set(&"scenarios", self)
	return made


func steppe() -> void:
	await _steppe().whole()


## The chase from the bikes alone. `until=stop` stands still on the road, `until=film` sees both of them.
func bike_chase() -> void:
	await _steppe().chase_only()


## From the end of the tape to the farm (`until=reveal`: until she has grown).
func steppe_after_tape() -> void:
	await _steppe().after_the_tape()


## From the stop at the thorns until Arman's camera is found (`until=lost`: somebody walks off into the fog first,
## `until=watch`: somebody looks after him).
func steppe_stop() -> void:
	await _steppe().from_the_stop()


## What is on Arman's camera: his last recording as they watch it, then the files (`until=tape`, `until=four`).
func tape_scene() -> void:
	await _steppe().the_recording()


## The chase at a part of a bike's full speed: `until=80`, `until=60`, `until=foot`, `until=stop`.
func chase_pace() -> void:
	await _steppe().chase_pace()


## The cut from the corn to the farm: speed and frames.
func farm_cut() -> void:
	await _steppe().farm_cut()


## The hunt in the field, from the corn to the fence: `until=wise`, `loud`, `lamp`, `stands`.
func field() -> void:
	await _steppe().field()


func camera_files() -> void:
	await _steppe().files()


func steppe_places() -> void:
	await _steppe().places()


func ride_past() -> void:
	await _steppe().ride_past()


func camera_angles() -> void:
	await _steppe().camera_angles()


## Two copies ride from the corn to the farm together: does everybody stay in the saddle?
func net_farm_cut() -> void:
	await _steppe().net_farm_cut()


## Two copies, straight into the steppe and to the farm.
func net_steppe() -> void:
	await _steppe().net_only()


## `net_steppe` as far as the mended tyres.
func net_tyre() -> void:
	stops_mended = true
	await _steppe().net_only()


func net_steppe_death() -> void:
	await _steppe().net_death()


## The flashlight on, if the run asks for it (`torch`).
func light_up() -> void:
	var light: Flashlight = bot.player().get_node(^"%Flashlight") as Flashlight
	if bot.torch and not light.is_on:
		await bot.tap(&"flashlight")
	bot.log_("torch on: %s" % light.is_on)


func _jump_to_steppe() -> SteppeStory:
	return await _steppe().jump()


## Every frame of his tape as a PNG in the output folder.
func _save_footage(s: SteppeStory) -> void:
	for part: int in ArmanFootage.Part.size():
		for index: int in s.footage.counts()[part]:
			var picture: Image = s.footage.image(part, index)
			if picture != null:
				picture.save_png("%s/footage_%d_%02d.png" % [bot.out, part, index])
	_save_reels()
	bot.log_("footage counts %s, of the chase %d" % [s.footage.counts(), ArmanReel.count(ArmanReel.CHASING_THE_MUG)])


## The recordings of the day as they are on the camera now.
func _save_reels() -> void:
	for key: StringName in ArmanReel.KEYS:
		if key == ArmanReel.BEHIND_THE_TREE:
			continue
		for index: int in ArmanReel.count(key):
			ArmanReel.texture(key, index).get_image().save_png("%s/reel_%s_%02d.png" % [bot.out, key, index])
		bot.log_("REEL %s %d" % [key, ArmanReel.count(key)])


# ---- geometry checks ---------------------------------------------------------------------------------------

## Is anything solid standing on the ways the friend himself takes (he has no collision while riding)?
func routes() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(3.0)
	var r: RiversideStory = bot.story() as RiversideStory
	_check_way("ROUTE (first ride)", r.on_ground(RiversideKit.ROUTE, false), r.friend)
	for item: Array in [["ROUTE_FAR", RiversideStory.ROUTE_FAR], ["ROUTE_BACK", RiversideStory.ROUTE_BACK], ["ROUTE_OVER", RiversideStory.ROUTE_OVER], ["ROUTE_ROAD", RiversideStory.ROUTE_ROAD], ["WAY_IN", RiversideStory.WAY_IN]]:
		_check_way(item[0], r.on_ground(item[1]), r.friend)


func _check_way(name_: String, way: PackedVector3Array, friend: Node3D) -> void:
	var space: PhysicsDirectSpaceState3D = (bot.level() as Node3D).get_world_3d().direct_space_state
	var body: SphereShape3D = SphereShape3D.new()
	body.radius = 0.22
	var found: Dictionary = {}
	for index: int in way.size() - 1:
		for step: int in 8:
			var at: Vector3 = way[index].lerp(way[index + 1], step / 8.0) + Vector3.UP * 1.0
			var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
			query.shape = body
			query.transform = Transform3D(Basis(), at)
			query.collision_mask = 1
			query.exclude = [(friend.get_node(^"Solid") as CollisionObject3D).get_rid()]
			for hit: Dictionary in space.intersect_shape(query, 4):
				var node: Node = hit["collider"] as Node
				if not node is Vehicle and not found.has(node.name):
					found[node.name] = at.snapped(Vector3.ONE * 0.1)
	bot.log_("%s: %d points, solid things on it: %s" % [name_, way.size(), found])


# ---- menus ------------------------------------------------------------------------------------------------

func _state(what: String) -> void:
	var menus: Array[Node] = bot.main.find_children("*", "MainMenu", true, false)
	var pause: Control = bot.main.get_node(^"UI/PauseMenu") as Control
	bot.log_("STATE %s: level=%s main_menus=%d visible=%d pause_menu=%s mouse=%d input_locked=%s lobby=%s" % [
		what, bot.level().scene_file_path.get_file() if bot.level() != null else "-", menus.size(),
		menus.filter(func(m: Node) -> bool: return (m as Control).is_visible_in_tree()).size(), pause.visible, Input.mouse_mode,
		bot.player().input_locked if bot.player() != null else "-", (bot.main.get_node(^"%Lobby") as Control).visible])


func menus() -> void:
	_state("at start")
	var menu: MainMenu = bot.main.find_children("*", "MainMenu", true, false)[0] as MainMenu
	for s: Dictionary in menu.get_signal_list():
		if String(s["name"]).ends_with("_requested"):
			bot.log_("menu signal %s: %d connection(s)" % [s["name"], menu.get_signal_connection_list(s["name"]).size()])
	await bot.click("MENU_CONTINUE")
	await bot.wait(1.5)
	_state("Continue without a save")
	bot.shot("continue_no_save")


## Whether the pointer is there in the main menu: at the start, and after coming back to it out of a game.
func cursor() -> void:
	await _watch_the_pointer("at start")
	await bot.click("MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "river")
	await bot.wait(3.0)
	_state("in the game")
	(bot.main.get_node(^"%PauseMenu") as PauseMenu).main_menu_requested.emit()
	await _watch_the_pointer("back in the menu")


func _watch_the_pointer(when: String) -> void:
	var without: int = 0
	for frame: int in 360:
		await bot.get_tree().process_frame
		without += int(Input.mouse_mode != Input.MOUSE_MODE_VISIBLE)
	_state(when)
	bot.log_("CHECK pointer %s: gone in %d of 360 frames" % [when, without])


## The game's frame: see tools/qa/core_bot.gd.
func _core() -> RefCounted:
	var core: RefCounted = (load("res://tools/qa/core_bot.gd") as GDScript).new() as RefCounted
	core.set(&"bot", bot)
	core.set(&"scenarios", self)
	return core


## The light of the station as a player sees it: the shop, its back, the till, the forecourt (model coordinates: stand, look at).
func station_light() -> void:
	await menu_solo()
	await bot.wait(4.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	ride.intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait(8.0)
	ride.set_physics_process(false)
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		(node as Vehicle).release_rider(1)
	var far: Node3D = bot.level().get_node(^"RiversideFar") as Node3D
	var views: Dictionary[String, Array] = {
		"door": [Vector3(1576.0, 9.3, -98.6), Vector3(1577.0, 10.3, -106.0)], "till": [Vector3(1578.2, 9.3, -101.6), Vector3(1583.0, 10.4, -100.4)],
		"back": [Vector3(1578.5, 9.3, -105.4), Vector3(1572.5, 10.2, -101.0)], "shelf": [Vector3(1574.6, 9.3, -102.4), Vector3(1572.0, 10.2, -105.5)],
		"yard": [Vector3(1575.5, 9.3, -78.0), Vector3(1576.5, 10.8, -96.0)], "road": [Vector3(1575.5, 9.3, -84.0), Vector3(1560.0, 10.3, -60.0)],
		"smear": [Vector3(1574.6, 9.3, -100.6), Vector3(1572.6, 9.3, -103.3)], "truck": [Vector3(1526.0, 9.3, -81.0), Vector3(1516.0, 9.0, -81.0)],
		"edge": [Vector3(1503.6, 9.5, -5.6), Vector3(1503.4, 9.4, -2.5)],
	}
	for called: String in views:
		bot.teleport(far.to_global(views[called][0]))
		var toward: Vector3 = far.to_global(views[called][1]) - far.to_global(views[called][0])
		bot.player().rotation.y = atan2(-toward.x, -toward.z)
		await bot.wait(1.0)
		bot.look_at_point(far.to_global(views[called][1]))
		await bot.frames_(3)
		bot.shot("light_" + called)


## The dragged blood on the steppe road, from the saddle's height.
func steppe_blood() -> void:
	var ride: SteppeStory = await _jump_to_steppe()
	await bot.wait(4.0)
	ride.set_physics_process(false)
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		(node as Vehicle).release_rider(1)
	var road: PackedVector3Array = SteppeKit.markers(bot.level().get(&"steppe") as Node3D, "path_road_")
	for share: float in [0.16, 0.42, 0.8]:
		var far: float = PathWalker.length(road) * share
		bot.teleport(PathWalker.point_at(road, far - 5.0) + Vector3.UP * 0.5)
		await bot.wait(1.5)
		bot.look_at_point(PathWalker.point_at(road, far + 1.0))
		await bot.frames_(3)
		bot.shot("blood_%d" % roundi(share * 100.0))


## Two copies: the time skip of chapter 1 four times over.
func net_cuts() -> void:
	await _core().cuts()


## Two copies: the cashier behind the guest's back.
func net_cashier() -> void:
	await _core().cashier()


## Two copies: the second one comes into the running game (chapter 1), drops out and comes back.
func net_late() -> void:
	await _core().late(1)


## The same on the farm.
func net_late_farm() -> void:
	await _core().late(2)


## Alone: every jump of the developer panel.
func dev_jumps() -> void:
	await _core().jumps()


## Alone: pictures of the menus with the checkpoints and of the developer panel, in both languages.
func core_pictures() -> void:
	await _core().pictures()


## Which sounds play while the main menu is shown, and where each one belongs.
func menu_sounds() -> void:
	var seen: Dictionary = {}
	for i: int in 40:
		await bot.wait(0.1)
		for node: Node in bot.get_tree().root.find_children("*", "", true, false):
			if (node is AudioStreamPlayer or node is AudioStreamPlayer3D or node is AudioStreamPlayer2D) and bool(node.get(&"playing")):
				var stream: AudioStream = node.get(&"stream") as AudioStream
				seen[str(node.get_path())] = "%s %.1f dB" % [stream.resource_path.get_file() if stream != null else "-", float(node.get(&"volume_db"))]
	for path: String in seen:
		bot.log_("SOUND IN THE MENU %s: %s" % [path, seen[path]])


func join_nobody() -> void:
	(bot.main.find_children("*", "MainMenu", true, false)[0] as MainMenu).join_requested.emit("127.0.0.1")
	(bot.main.find_children("*", "MainMenu", true, false)[0] as MainMenu).dismiss()
	await bot.wait(2.0)
	_state("joining an address where nobody hosts, 2 s")
	bot.shot("join_wait")
	for i: int in 40:
		await bot.wait(1.0)
		if multiplayer_offline():
			bot.log_("gave up after %d s" % (i + 2))
			break
	await bot.wait(0.5)
	_state("after the failed join")
	bot.shot("join_failed")


func multiplayer_offline() -> bool:
	return bot.multiplayer.multiplayer_peer is OfflineMultiplayerPeer


## Esc on foot and Esc in the saddle.
func esc() -> void:
	await menu_solo()
	await bot.wait(6.0)
	await bot.tap(&"pause")
	await bot.wait(0.5)
	_state("Esc on foot")
	bot.shot("esc_on_foot")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await bot.mount()
	await bot.tap(&"pause")
	await bot.wait(0.5)
	_state("Esc on the bike")
	bot.shot("esc_on_bike")


## Alone, the menu open for ten seconds in the middle of the worst (`pause_bot.gd`): until=bridge, corn, farmer.
func pauses() -> void:
	var made: RefCounted = (load("res://tools/qa/pause_bot.gd") as GDScript).new() as RefCounted
	made.set(&"bot", bot)
	made.set(&"scenarios", self)
	await made.call(&"run")


# ---- the careless player ----------------------------------------------------------------------------------

## Continue from a saved checkpoint (save=<file>) and see whether the story goes on from there.
func continue_from() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveData.TEST_PATH.get_base_dir()))
	DirAccess.copy_absolute(bot.save_from, ProjectSettings.globalize_path(SaveData.TEST_PATH))
	await bot.click("MENU_CONTINUE")
	for i: int in 12:
		await bot.wait(1.5 if i < 6 else 5.0)
		var s: SteppeStory = bot.story() as SteppeStory
		var wrecked: int = s._bikes().filter(func(b: Vehicle) -> bool: return b.is_wrecked).size()
		bot.log_("phase %s player %s riding=%s friend %s visible=%s moving=%s wrecked bikes=%d clues=%s" % [
			SteppeStory.Phase.find_key(s.phase), bot._where(), bot.player().vehicle != null, s.friend.global_position.snapped(Vector3.ONE),
			s.friend.visible, s.friend.is_moving, wrecked, s.clues.shown])
		if i in [3, 11]:
			bot.shot("continued")


## The save is cut short, the checkpoint before it (save=<file>, chapter 1) is whole: the menu says so, and they go on from there.
func broken_save() -> void:
	var history: CheckpointHistory = CheckpointHistory.new()
	history.clear(1)
	history.add(JSON.parse_string(FileAccess.get_file_as_string(bot.save_from)) as Dictionary)
	history.write()
	FileAccess.open(SaveData.resolve(SaveData.PATH), FileAccess.WRITE).store_string("{\"save_version\": 2, \"chap")
	for menu: Node in _menus():
		menu.free()
	bot.main.call(&"_build_main_menu")
	await bot.wait(0.6)
	bot.shot("damaged")
	_check("the menu says so", _reads(tr("MSG_SAVE_DAMAGED")))
	_check("nothing to continue", not await bot.click("MENU_CONTINUE"))
	await bot.click("UI_CHECKPOINTS")
	await bot.wait(0.4)
	bot.shot("checkpoints")
	bot.raw_key(KEY_ENTER, true)
	bot.raw_key(KEY_ENTER, false)
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "the river")
	await bot.wait(3.0)
	_check("the evening goes on", (bot.story() as RiversideStory).is_met(), bot._phase_seen)
	bot.shot("goes_on")


# ---- two processes (host and client) ---------------------------------------------------------------------

const BOARD: String = "/../net_board.json"
## The ride of two ends with the mended tyres.
var stops_mended: bool = false


func _post(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(bot.out + BOARD, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()


func _read_board() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(bot.out + BOARD)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	return parsed as Dictionary if parsed is Dictionary else {}


## Every 2 s both sides print what they see, stamped with the wall clock, so the two logs can be compared.
func _report_states() -> void:
	while bot.is_inside_tree():
		var parts: PackedStringArray = []
		var l: Node = bot.level()
		parts.append("level=%s" % (l.scene_file_path.get_file() if l != null else "-"))
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			var p: Player = node as Player
			parts.append("P%d=%s dead=%s ride=%s push=%s" % [p.get_multiplayer_authority(), p.global_position.snapped(Vector3.ONE * 0.1), p.is_dead, Vehicle.of_peer(p.get_multiplayer_authority(), bot.get_tree()) != null, p.is_pushing()])
		var s: Node = bot.story()
		if s != null:
			var f: RoadFriend = s.get(&"friend") as RoadFriend
			if f != null:
				parts.append("friend=%s vis=%s riding=%s clip=%s" % [f.global_position.snapped(Vector3.ONE * 0.1), f.visible, f.is_riding, f.body.current_clip()])
		if s is SteppeStory:
			var st: SteppeStory = s as SteppeStory
			parts.append("cow=%s vis=%s state=%d" % [st.cow.global_position.snapped(Vector3.ONE * 0.1), st.cow.visible, st.cow.state])
			parts.append("clues=%s cut=%s herd_hidden=%d" % [st.clues.shown, CutscenePlayer.is_any_running(), st.herd.filter(func(c: HerdCow) -> bool: return not c.visible).size()])
		for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			var b: Vehicle = node as Vehicle
			parts.append("%s=%s%s%s" % [b.name, b.global_position.snapped(Vector3.ONE * 0.1), " wreck" if b.is_wrecked else "", b.occupants])
		bot.log_("SEE @%d %s" % [int(Time.get_unix_time_from_system()) / 2, " | ".join(parts)])
		if bot.role == "host":
			_post({"phase": bot._phase_seen, "done": false, "dark": _dark_now()})
		await bot.wait(2.0 - fmod(Time.get_unix_time_from_system(), 2.0) + 0.01)


func _phase_now() -> String:
	return str(_read_board().get("phase", "")) if bot.role == "join" else str(bot._phase_seen)


## How far the dark at the bus stop has come (RoadEvents.State): only the host knows, the other copy reads its board.
func _dark_now() -> int:
	if bot.role == "join":
		return int(_read_board().get("dark", 0))
	return (bot.story() as SteppeStory).events.state if bot.story() is SteppeStory else 0


func _until(phase: String, seconds: float) -> bool:
	return await bot.wait_for(func() -> bool: return _phase_now() == phase, seconds, "shared phase " + phase)


## The other copy never came: a run for two says nothing with one, and would only keep the machine busy.
func _alone() -> void:
	bot.log_("ALONE: no second copy, nothing was tested")
	bot.get_tree().quit()
	await bot.wait(60.0)


func _lobby() -> void:
	if bot.role == "host":
		_write_pack_board({})
		# The second copy may have to queue for its turn to start (tools gate): minutes, on a busy machine.
		if not await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2 and Net.registry.can_start(), 500.0, "client ready"):
			await _alone()
		bot.shot("lobby")
		bot.log_("start: %s" % Net.start_game())
	else:
		if not await bot.wait_for(func() -> bool: return Net.registry.entries.has(bot.multiplayer.get_unique_id()), 40.0, "listed"):
			await _alone()
		bot.shot("lobby")
		Net.set_ready(true)
	for menu: Node in bot.main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	_report_states()


## Two players: the start, the cut to the night when both are over the line, then the steppe to the farm. arg role=host|join.
func net() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _first_scene()
	bot.shot("start")
	await bot.mount()
	await _until("R:RIDE", 60.0)
	var aside: Vector3 = Vector3(0.9 if bot.role == "join" else -0.6, 0.0, 0.0)
	var way: Array = Array(RiversideKit.ROUTE).map(func(p: Vector3) -> Vector3: return p + aside)
	var l: Node = bot.level()
	await bot.go(way, 3.0, false, func() -> bool: return bool(l.get(&"is_night")))
	await bot.wait_for(func() -> bool: return bool(l.get(&"is_night")), 20.0, "night")
	await bot.wait(6.0)
	bot.shot("far_start")
	if bot.role == "host":
		bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe on both")
	await _steppe().net(bot.story())


## Two players in the steppe at once, without the ride there: both are on his last recording and both watch it. arg role=host|join.
func net_tape() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(3.0)
	if bot.role == "host":
		bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe on both")
	await _steppe().net(bot.story())


## Two copies: the guest runs to the end of the river path on foot while the host still stands with Arman. Nobody is taken into
## the night by it; the host rides after, and then it comes for both. arg role=host|join.
func net_ahead() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _first_scene()
	var l: Node = bot.level()
	var is_night: Callable = func() -> bool: return bool(l.get(&"is_night"))
	var last: float = float(l.get(&"LAST_Z"))
	var way: Array = Array(RiversideKit.ROUTE).filter(func(p: Vector3) -> bool: return p.z > last) + [Vector3(-9.0, 0.0, last - 4.0)]
	if bot.role == "join":
		await bot.go(way, 2.5, true, is_night, 20.0)
		bot.log_("AHEAD the runner is at %s, over the line: %s" % [bot.player().global_position.snapped(Vector3.ONE * 0.1), l.call(&"is_past_the_end", bot.player().global_position)])
		await bot.wait(8.0)
		_check("the runner waits there, it is still evening", not is_night.call(), _phase_now())
		bot.shot("runner_waits")
		await bot.wait_for(is_night, 200.0, "night for the runner")
	else:
		var runner: Callable = func() -> Player:
			for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
				if not node.is_multiplayer_authority():
					return node as Player
			return null
		# Awake all the while: whoever moves is not brought.
		var is_there: Callable = func() -> bool: return runner.call() != null and (runner.call() as Player).global_position.z <= last
		while not is_there.call() and not is_night.call():
			await bot.tap(&"move_left")
			await bot.tap(&"move_right")
			await bot.wait(3.0)
		_check("the ride has not begun", bot._phase_seen == "R:GATHER", bot._phase_seen)
		await bot.wait(5.0)
		_check("no night while the host is by the bikes", not is_night.call())
		await bot.mount()
		await _until("R:RIDE", 30.0)
		_check("no night as the ride begins", not is_night.call())
		await bot.go(way, 3.0, false, is_night, 30.0)
		await bot.wait_for(is_night, 60.0, "night for the rider")
	await bot.wait(6.0)
	_check("both are in the night", is_night.call() and bot.player().global_position.distance_to(l.call(&"far_spot", 0)) < 60.0, str(bot.player().global_position))
	bot.shot("night")


## Two copies: the guest never gets ready, and the host sends them away with the keys alone. They read why, cannot come back, and
## the host can start. arg role=host|join.
func net_remove() -> void:
	if bot.role == "join":
		if not await bot.wait_for(func() -> bool: return Net.registry.entries.has(bot.multiplayer.get_unique_id()), 60.0, "listed"):
			await _alone()
		await bot.wait_for(func() -> bool: return not _menus().is_empty(), 120.0, "back in the menu")
		await bot.wait(1.0)
		_check("the guest reads why", _reads(tr("MSG_REMOVED")))
		bot.shot("removed")
		bot._connect()
		await bot.wait(1.0)
		await bot.wait_for(func() -> bool: return not _menus().is_empty(), 20.0, "refused")
		await bot.wait(0.5)
		_check("and cannot come back", _reads(tr("MSG_REMOVED")))
		return
	if not await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2, 500.0, "a guest"):
		await _alone()
	await bot.wait(5.0)
	_check("nobody can start", not Net.registry.can_start())
	bot.shot("waits")
	(bot.main.find_child("Hero%d" % int(Net.registry.entries.values()[1]["character"]), true, false) as Control).grab_focus()
	await bot.tap_key(KEY_ENTER)
	await bot.wait(0.4)
	bot.shot("friend_en")
	await bot.tap_key(KEY_DOWN)
	await bot.tap_key(KEY_ENTER)
	await bot.wait(0.4)
	bot.shot("sure_en")
	var was: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	await bot.wait(0.4)
	bot.shot("sure_ru")
	await bot.tap_key(KEY_ESCAPE)
	await bot.wait(0.4)
	bot.shot("waits_ru")
	TranslationServer.set_locale(was)
	_check("Esc removes nobody", Net.registry.entries.size() == 2)
	await bot.tap_key(KEY_ENTER)
	await bot.wait(0.2)
	await bot.tap_key(KEY_DOWN)
	await bot.tap_key(KEY_ENTER)
	await bot.wait(0.2)
	await bot.tap_key(KEY_ENTER)
	await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 1, 5.0, "they are gone")
	await bot.wait(0.5)
	bot.shot("alone_again")
	_check("the host can start", Net.registry.can_start())
	await bot.wait(8.0)
	_check("nobody has come back", Net.registry.entries.size() == 1)


func _menus() -> Array[Node]:
	return bot.main.find_children("*", "MainMenu", true, false).filter(func(menu: Node) -> bool: return (menu as Control).visible)


func _reads(words: String) -> bool:
	return bot.main.find_children("*", "Label", true, false).any(func(node: Node) -> bool: return (node as Label).is_visible_in_tree() and tr((node as Label).text) == words)


## Two copies the whole way from the opening to the locusts, each at a player's own keys: the host shops and pays, the guest is
## with him and lays hands on the fence. arg role=host|join.
func net_pace() -> void:
	await _net_pace(false)


## The same two copies, both of whom play with Arman's mug; at night whoever does not have it rings the bell behind his back.
func net_mug() -> void:
	await _net_pace(true)


func _net_pace(plays: bool) -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	var is_host: bool = bot.role == "host"
	var ride: RiversideStory = bot.story() as RiversideStory
	await _first_scene()
	await bot.mount()
	await _until("R:RIDE", 30.0)
	await bot.tap(&"bike_bell")
	var aside: Vector3 = Vector3(-0.6 if is_host else 0.9, 0.0, 0.0)
	var is_night: Callable = func() -> bool: return bool(bot.level().get(&"is_night"))
	_count_the_bikes("by the river")
	if plays:
		_shoot_the_cards()
		_watch_the_mug(ride)
		await _tag(ride, PackedVector3Array(RiversideKit.ROUTE), is_night)
	else:
		await bot.go(Array(RiversideKit.ROUTE).map(func(p: Vector3) -> Vector3: return p + aside), 3.0, false, is_night)
	await bot.wait_for(is_night, 60.0, "night")
	await bot.wait(4.0)
	_count_the_bikes("at night")
	if plays:
		await _tag(ride, PackedVector3Array(_world(RiversideStory.ROUTE_FAR)), func() -> bool: return _phase_now() == "R:SHOPPING")
	await bot.go(_world(RiversideStory.ROUTE_FAR).map(func(p: Vector3) -> Vector3: return p + Vector3(0.0, 0.0, aside.x)), 3.0, false,
		func() -> bool: return _phase_now() == "R:SHOPPING", 40.0)
	await _until("R:SHOPPING", 60.0)
	await bot.tap(&"interact")
	if is_host:
		await bot.go(_world(RiversideStory.WAY_IN.slice(0, 3)), 0.9)
		await _shop_and_pay(ride)
		await bot.go(_world([Vector3(1579.9, 9.2, -103.2), Vector3(1576.8, 9.2, -103.3), Vector3(1573.3, 9.2, -102.7)]), 0.4, false, Callable(), 6.0)
	await _until("R:LEAVE", 150.0)
	if is_host:
		await _back_out()
	await bot.mount()
	await _until("R:TO_BRIDGE", 60.0)
	var bike: Vehicle = bot.player().vehicle
	if bike != null:
		var way: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_BACK[1]) - bike.global_position
		bike.rotation.y = atan2(-way.x, -way.z)
	await bot.go(_world(RiversideStory.ROUTE_BACK.slice(1)), 2.5, false, func() -> bool: return bot.player().vehicle == null, 20.0)
	if is_host:
		await bot.go(_world(RiversideStory.ROUTE_BACK.slice(4)), 2.0)
	else:
		await _move_the_fence(ride)
	await _until("R:CROSSING", 60.0)
	if bot.player().vehicle != null:
		await bot.tap(&"interact")
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(0, 1)), 0.4)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(1, 2)), 0.6)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, 10)), 1.2)
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	await bot.wait_for(func() -> bool: return ride.collapse.is_way_back_gone(), 60.0, "the way back falls")
	await _give_him_a_hand(ride)
	await bot.wait_for(func() -> bool: return not bot.player().feet_locked, 20.0, "feet free after the fall")
	await _down_the_hill()
	await bot.go(_world(RiversideStory.ROUTE_ROAD), 2.5, false, func() -> bool: return _phase_now() == "R:SKIP", 40.0)
	if is_instance_valid(ride):
		bot.log_("NET by the river heard %s" % [ride.narrator.heard])
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 90.0, "steppe on both")
	bot.release_all()
	var s: SteppeStory = bot.story() as SteppeStory
	await _until("S:RIDE", 40.0)
	await bot.go(_steppe().road(s, -1.2 if is_host else 1.2), 3.0, false, func() -> bool: return s.swarm.is_over(), 40.0)
	await bot.wait_for(func() -> bool: return s.swarm.is_over(), 60.0, "the locusts are gone")
	bot.log_("NET the locusts are gone; heard %s" % [s.narrator.heard])
	await bot.wait(6.0)


## Two copies: only the list of the camera holds the feet of both.
func _first_scene() -> void:
	await bot.wait_for(func() -> bool: return bot.player().feet_locked, 40.0, "the list of the camera")
	await bot.wait(1.0)
	bot.shot("intro")
	await bot.wait_for(func() -> bool: return not bot.player().feet_locked, 150.0, "feet free")
	await bot.wait(1.0 if bot.role == "host" else 2.0)


## The host leaves in the middle: what is left for the client?
func net_leave() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(4.0)
	if bot.role == "host":
		return
	await bot.wait_for(func() -> bool: return bot.main.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, 40.0, "host gone noticed")
	await bot.wait(2.0)
	_state("the host left")
	bot.shot("host_left")


# ---- performance ------------------------------------------------------------------------------------------

const VIEWS_DUSK: Array = [["under the bridge", Vector3(-23, 0.3, 423), Vector3(-30, 1.5, 380)], ["bike path", Vector3(-36.5, 0.9, 254), Vector3(-25, 1, 160)], ["path end", Vector3(-8.6, 0.2, 54), Vector3(0, 1, 0)], ["bike path, back", Vector3(-26, 0.2, 174), Vector3(-38, 2, 330)]]
const VIEWS_STEPPE: Array = [["start", Vector3(-300, 6.3, 0.4), Vector3(-258, 7, 1.9)], ["bikes", Vector3(166, 6.9, -3), Vector3(179, 8, 14)], ["tree to road", Vector3(178, 6.7, 10), Vector3(146, 7.5, -3.5)], ["road to herd", Vector3(290, 6.9, -4), Vector3(322, 7, -4)], ["corn in", Vector3(293, 1.4, 38), Vector3(298, 2.5, 80)], ["in the corn", Vector3(302, 1.5, 115), Vector3(306, 3, 151)], ["corn back", Vector3(308, 2.5, 200), Vector3(302, 3, 115)]]


func _far_views() -> Array:
	var made: Array = []
	for v: Array in [["night start", Vector3(1368.5, 9.8, -78.6), Vector3(1400, 10.5, -74)], ["station outside", Vector3(1560, 9.7, -80), Vector3(1576, 11, -99)], ["shop inside", Vector3(1577, 9.5, -99.5), Vector3(1572, 10.5, -103)], ["bridge", Vector3(1506, 10.6, -41), Vector3(1506, 11, -10)], ["road after", Vector3(1521, 0.5, 55), Vector3(1600, 1.5, 66)]]:
		made.append([v[0], RiversideKit.to_world(v[1]), RiversideKit.to_world(v[2])])
	return made


func _measure(name_: String, seconds: float = 2.5) -> Dictionary:
	var view: RID = (bot.main.get_node(^"Screen/SubViewport") as SubViewport).get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await bot.frames_(40)
	var list: Array[float] = []
	var gpu: float = 0.0
	var cpu: float = 0.0
	var process: float = 0.0
	var last: int = Time.get_ticks_usec()
	var end: int = last + int(seconds * 1e6)
	while last < end:
		await bot.get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		list.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view)
		process += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	list.sort()
	var n: int = list.size()
	var total: float = 0.0
	for v: float in list:
		total += v
	var worst: int = maxi(n / 100, 1)
	var low: float = 0.0
	for i: int in worst:
		low += list[n - 1 - i]
	var d: Callable = func(type: int, info: int) -> int: return RenderingServer.viewport_get_render_info(view, type, info)
	var made: Dictionary = {
		"avg": total / n, "low": low / worst, "max": list[n - 1], "gpu": gpu / n, "cpu": cpu / n,
		"draws": d.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"shadow_draws": d.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"prims": d.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadow_prims": d.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
	}
	bot.log_("PERF %-28s avg %5.2f  1%%low %5.2f  max %5.1f | gpu %5.2f cpu-render %5.2f process %5.2f physics-tick %5.2f | draws %4d+%4d prims %7d+%7d" % [
		name_, made["avg"], made["low"], made["max"], made["gpu"], made["cpu"], process / n,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, made["draws"], made["shadow_draws"], made["prims"], made["shadow_prims"]])
	return made


func _look_from(v: Array) -> void:
	bot.teleport(v[1])
	await bot.wait(0.4)
	bot.look_at_point(v[2])
	await bot.wait(0.2)


func _inventory(root: Node) -> void:
	var by: Dictionary = {}
	var ranged: int = 0
	var meshes: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = node as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		meshes += 1
		ranged += 1 if m.visibility_range_end > 0.0 else 0
		for surface: int in m.mesh.get_surface_count():
			var material: Material = m.get_active_material(surface)
			var kind: String = "other"
			if material is ShaderMaterial:
				kind = (material as ShaderMaterial).shader.resource_path.get_file()
			elif material is BaseMaterial3D:
				kind = "std transparency=%d" % (material as BaseMaterial3D).transparency
			var arrays: Array = m.mesh.surface_get_arrays(surface)
			var tris: int = ((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arrays[Mesh.ARRAY_INDEX] != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			var have: Array = by.get(kind, [0, 0, {}])
			have[0] += 1
			have[1] += tris
			(have[2] as Dictionary)[material] = true
			by[kind] = have
	bot.log_("INVENTORY meshes %d, with a visibility range %d" % [meshes, ranged])
	for kind: String in by:
		bot.log_("   %-28s surfaces %5d  triangles %8d  materials %d" % [kind, by[kind][0], by[kind][1], (by[kind][2] as Dictionary).size()])
	var lights: Array = root.find_children("*", "Light3D", true, false)
	bot.log_("   lights %d (shadowed %d)" % [lights.size(), lights.filter(func(l: Node) -> bool: return (l as Light3D).shadow_enabled).size()])


## What each part of the picture costs: it is switched off and the GPU time is read again.
func _ablate(name_: String) -> void:
	var root: Node = bot.level()
	var base: Dictionary = await _measure(name_ + " base", 1.5)
	var env: Environment = (root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var say: Callable = func(what: String, now: Dictionary) -> void:
		bot.log_("COST %-44s gpu %+.2f ms  cpu-render %+.2f ms  draws %+d" % [name_ + " / " + what, base["gpu"] - now["gpu"], base["cpu"] - now["cpu"], base["draws"] + base["shadow_draws"] - now["draws"] - now["shadow_draws"]])
	var old_vol: bool = env.volumetric_fog_enabled
	if old_vol:
		env.volumetric_fog_enabled = false
		say.call("volumetric fog", await _measure("  no volumetric fog", 1.2))
		env.volumetric_fog_enabled = true
	var torch: Light3D = bot.player().get_node(^"%Flashlight") as Light3D
	if torch.visible:
		torch.shadow_enabled = false
		say.call("flashlight shadow", await _measure("  no flashlight shadow", 1.2))
		torch.shadow_enabled = true
	var lit: Array = root.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool: return (l as Light3D).visible and not l is DirectionalLight3D)
	for l: Node in lit:
		(l as Light3D).visible = false
	say.call("%d lamps" % lit.size(), await _measure("  no lamps", 1.2))
	for l: Node in lit:
		(l as Light3D).visible = true
	for kind: String in ["psx_foliage.gdshader", "transparent", "psx_lit.gdshader"]:
		var off: Array[MeshInstance3D] = []
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = node as MeshInstance3D
			if m.mesh == null or not m.visible or m.mesh.get_surface_count() == 0:
				continue
			var material: Material = m.get_active_material(0)
			var is_it: bool = (material is ShaderMaterial and (material as ShaderMaterial).shader.resource_path.ends_with(kind)) if kind != "transparent" else (material is BaseMaterial3D and (material as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA)
			if is_it:
				m.visible = false
				off.append(m)
		say.call("%s (%d meshes)" % [kind, off.size()], await _measure("  no " + kind, 1.2))
		for m: MeshInstance3D in off:
			m.visible = true
	var sky: Sky = env.sky
	var mode: int = env.background_mode
	env.background_mode = Environment.BG_COLOR
	say.call("sky", await _measure("  no sky", 1.2))
	env.background_mode = mode
	env.sky = sky


func perf_riverside() -> void:
	await menu_solo()
	await bot.wait(8.0)
	bot.tag("perf")
	bot.story().set_physics_process(false)
	(bot.level() as Node).set_physics_process(false)
	_inventory(bot.level())
	await _light_on()
	for v: Array in VIEWS_DUSK:
		await _look_from(v)
		await _measure("dusk " + str(v[0]))
		bot.shot("perf_" + str(v[0]))
	await _look_from(VIEWS_DUSK[1])
	await _ablate("dusk bike path")
	bot.level().call(&"set_night", true)
	for v: Array in _far_views():
		await _look_from(v)
		await _measure("night " + str(v[0]))
		bot.shot("perf_" + str(v[0]))
	await _look_from(_far_views()[1])
	await _ablate("night station")


func perf_steppe() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait(6.0)
	bot.tag("perf")
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.3)
	s.set_physics_process(false)
	_inventory(bot.level())
	await _light_on()
	for v: Array in VIEWS_STEPPE:
		await _look_from(v)
		await _measure("steppe " + str(v[0]))
		bot.shot("perf_" + str(v[0]))
	await _look_from(VIEWS_STEPPE[4])
	await _ablate("steppe corn")


## Level to level and back: do nodes, objects and video memory come back?
func leaks() -> void:
	await bot.click("MENU_SOLO")
	for round: int in 6:
		for index: int in [12, 13]:
			bot.main.call(&"_go_to_level", index)
			await bot.wait(3.0)
			bot.log_("LEAK round %d level %d: nodes %d objects %d orphans %d resources %d static %.1f MB vram %.1f MB" % [
				round, index, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func profile_riverside() -> void:
	await menu_solo()
	await bot.wait(6.0)
	await bot.mount()
	await bot.go(Array(RiversideKit.ROUTE), 2.5, false, func() -> bool: return bool(bot.level().get(&"is_night")))
	await bot.wait(4.0)


func profile_steppe() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	await bot.go(_steppe().road(s), 3.0)
	await bot.wait(30.0)


## Walks off the route on both levels: to each side and around the edges. Where does he fall, stop or stand in the air?
func off_route() -> void:
	await menu_solo()
	await bot.wait(8.0)
	bot.story().set_physics_process(false)
	for spot: Array in [["bridge start", Vector3(-23, 0.3, 423)], ["bike path", Vector3(-36.5, 0.9, 254)], ["path end", Vector3(-8.6, 0.2, 54)]]:
		await _fan(spot)
	bot.level().call(&"set_night", true)
	for v: Array in _far_views():
		if not str(v[0]).contains("inside"):
			await _fan([v[0], v[1]])
	bot.main.call(&"_go_to_level", 13)
	await bot.wait(5.0)
	bot.story().set_physics_process(false)
	if bot.player().vehicle != null:
		bot.player().vehicle.release_rider(1)
	await bot.wait(1.0)
	for v: Array in VIEWS_STEPPE:
		await _fan([v[0], v[1]])


func _fan(spot: Array) -> void:
	var start: Vector3 = spot[1]
	for i: int in 8:
		bot.teleport(start)
		await bot.wait(0.5)
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var lowest: float = INF
		var air: float = 0.0
		var longest: float = 0.0
		var end: float = Time.get_ticks_msec() + 7000.0 / Engine.time_scale
		var jumped: bool = false
		var p: Player = bot.player()
		p.rotation.y = atan2(-way.x, -way.z)
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		var last: Vector3 = p.global_position
		while Time.get_ticks_msec() < end:
			await bot.get_tree().physics_frame
			lowest = minf(lowest, p.global_position.y)
			air = 0.0 if p.is_on_floor() else air + 1.0 / 60.0
			longest = maxf(longest, air)
			if p.global_position.distance_to(last) > 4.0:
				jumped = true
			last = p.global_position
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
		var flag: String = ""
		if jumped: flag += " RESET/TELEPORT"
		if longest > 1.0: flag += " FELL %.1f s" % longest
		if lowest < start.y - 12.0: flag += " VERY LOW"
		bot.log_("FAN %-16s dir %d from %s to %s walked %.1f lowest %.1f%s" % [spot[0], i * 45, start.snapped(Vector3.ONE * 0.1), bot._where(), Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length(), lowest, flag])
		bot.look_at_point(p.global_position + way * 10.0 + Vector3.UP * 1.2)
		await bot.wait(0.2)
		bot.shot("fan_%s_%d" % [spot[0], i * 45])


## Two players over the broken bridge: the edge may fall only when both are down, and it has to fall on both screens.
func net_bridge() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(4.0)
	if bot.role == "host":
		# The first scene holds everybody's feet: it is over before the leap.
		(bot.story() as RiversideStory).intro.end()
		bot.level().call(&"cut_to_far")
	await bot.wait_for(func() -> bool: return bool(bot.level().get(&"is_night")), 20.0, "night")
	await bot.wait(5.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	if bot.role == "host":
		for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			for peer: int in (node as Vehicle).occupants:
				if peer != 0:
					(node as Vehicle).release_rider(peer)
		ride.gate.open_at_once()
		ride.friend.walk_bike(true)
		ride._go(RiversideStory.ROUTE_OVER, RiversideStory.PUSH_SPEED, RiversideStory.Phase.CROSSING)
	await bot.wait(1.0)
	bot.teleport(RiversideKit.to_world(Vector3(1505.6, 9.8, -59.0 if bot.role == "host" else -62.0)))
	await bot.wait(0.5)
	var collapse: BridgeCollapse = bot.level().get(&"collapse")
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(0, 2)), 0.6)
	if bot.role == "join":
		# He dawdles on the narrow edge: it must hold.
		await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, 6)), 1.2)
		await bot.wait(12.0)
		bot.log_("waited on the edge: way back gone %s, at %s" % [collapse.is_way_back_gone(), RiversideKit.to_model(bot.player().global_position)])
		await bot.go(_world(RiversideStory.ROUTE_OVER.slice(6, 10)), 1.5)
	else:
		await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, 10)), 1.5)
		bot.log_("host is over: way back gone %s" % collapse.is_way_back_gone())
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	await bot.wait_for(func() -> bool: return collapse.is_way_back_gone(), 70.0, "the way back falls")
	await _give_him_a_hand(ride)
	bot.shot("net_bridge")
	var near: int = 0
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		near += 1 if RiversideKit.to_model((node as Node3D).global_position).z > 10.0 else 0
	bot.log_("BRIDGE %s: gone %s, state %d, bikes on this side %d" % [bot.role, collapse.is_way_back_gone(), collapse.state, near])
	await bot.wait(4.0)


## Two copies at the bridge, one far from the other. `until=ahead`: the guest runs over it and on down the hill while the host
## has not come yet; `until=behind`: the guest stands before it while the host runs on; `until=both`: the guest runs down the
## hill and the host after them, eighteen seconds later. Who is held, what is before the
## eyes when it falls, and whether everybody gets on a bike and away afterwards.
func net_bridge_apart() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(4.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		(bot.story() as RiversideStory).intro.end()
		bot.level().call(&"cut_to_far")
	await bot.wait_for(func() -> bool: return bool(bot.level().get(&"is_night")), 20.0, "night")
	await bot.wait(8.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	if is_host:
		for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			for peer: int in (node as Vehicle).occupants:
				if peer != 0:
					(node as Vehicle).release_rider(peer)
		ride.gate.open_at_once()
		ride.friend.walk_bike(true)
		ride._go(RiversideStory.ROUTE_OVER, RiversideStory.PUSH_SPEED, RiversideStory.Phase.CROSSING)
	await bot.wait(1.0)
	bot.teleport(RiversideKit.to_world(Vector3(1505.6, 9.8, -59.0 if is_host else -62.0)))
	await bot.wait(0.5)
	var collapse: BridgeCollapse = bot.level().get(&"collapse")
	var watch: Timer = Timer.new()
	watch.wait_time = 1.0
	watch.timeout.connect(func() -> void:
		if not is_instance_valid(collapse) or bot.player() == null:
			return
		bot.log_("APART %s %.1f; I %s feet locked %s, he %s" % [BridgeCollapse.State.keys()[collapse.state], collapse.clock, RiversideKit.to_model(bot.player().global_position).snapped(Vector3.ONE * 0.1),
			bot.player().feet_locked, RiversideKit.to_model(ride.friend.global_position).snapped(Vector3.ONE * 0.1)]))
	bot.add_child(watch)
	watch.start()
	var is_first: bool = is_host == (bot.until == "behind")
	if not is_first:
		await bot.wait(18.0 if bot.until == "both" else 25.0)
	var runs_down: bool = is_first or bot.until == "both"
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(0, 2)), 0.6)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, 13 if runs_down else 10)), 1.3, runs_down)
	bot.log_("APART over: %s, gone %s" % ["first" if is_first else "last", collapse.is_way_back_gone()])
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	var fell: bool = await bot.wait_for(func() -> bool: return collapse.is_way_back_gone(), 90.0, "the way back falls")
	if not fell and is_host:
		bot.shot("nothing_falls")
		bot.log_("APART nothing for 90 s: %s, waited %.1f s; back up the hill to him" % [BridgeCollapse.State.keys()[collapse.state], float(collapse.get(&"_waits"))])
		await bot.go(_world([RiversideStory.ROUTE_OVER[11], RiversideStory.ROUTE_OVER[10], RiversideStory.ROUTE_OVER[9]]), 1.3)
		bot.look_at_point(ride.friend.global_position + Vector3.UP)
		fell = await bot.wait_for(func() -> bool: return collapse.is_way_back_gone(), 60.0, "the way back falls when one has gone back up")
	_check("it falls", fell, "I at %s, he at %s" % [RiversideKit.to_model(bot.player().global_position), RiversideKit.to_model(ride.friend.global_position)])
	var began: int = Time.get_ticks_msec()
	var held: float = 0.0
	for index: int in 24:
		await bot.wait(0.5)
		if bot.player().feet_locked:
			held = (Time.get_ticks_msec() - began) / 1000.0
		if index % 2 == 0:
			bot.shot("falls")
	_check("nobody is held on", not bot.player().feet_locked, "held for %.1f s" % held)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(12 if runs_down else 10)), 1.5)
	var bikes: Array = bot.get_tree().get_nodes_in_group(&"vehicles").map(func(node: Node) -> Vector3: return RiversideKit.to_model((node as Node3D).global_position).snapped(Vector3.ONE * 0.1))
	bot.log_("APART bikes %s" % [bikes])
	# The phase is the host's; a guest looks whether a bike can be had.
	if is_host:
		await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TO_SKIP, 90.0, "TO_SKIP")
	else:
		await bot.wait_for(func() -> bool: return _phase_now() == "R:TO_SKIP", 90.0, "TO_SKIP of the host")
	# Both are at the foot of the hill now. Up the road again: straight at the bikes is over the parapet and into the river.
	await bot.go(_world([RiversideStory.ROUTE_OVER[12], RiversideStory.ROUTE_OVER[11], RiversideStory.ROUTE_OVER[10], RiversideStory.ROUTE_OVER[9]]), 1.3)
	await _down_the_hill()
	_check("on a bike again", bot.player().vehicle != null)
	bot.shot("on_again")
	watch.stop()
	_watch_the_light()
	await bot.go(_world(RiversideStory.ROUTE_ROAD.slice(1)), 2.5, false, func() -> bool: return bot.story() is SteppeStory)
	_check("the steppe comes", await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level"))


## Two copies under the last card: the host leaves first (`until=continue`: then the guest goes on with their own save). The guest keeps the card, closes it, stands in the menu, and
## plays a game of their own; the save they had before is the same file as before (a profile of its own: APPDATA).
func net_end() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(3.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 60.0, "farm on both")
	await bot.wait(8.0)
	var before: String = _save_now()
	bot.log_("END my save before: %s" % before)
	if is_host:
		(bot.story() as FarmsteadStory)._go_dark.rpc()
		await bot.wait(4.0)
		ChapterDirector.current.finish_game(Chapters.PAUSE)
		await bot.wait(5.0)
		bot.shot("host_card")
		bot.log_("END the host leaves")
		return
	await bot.wait_for(func() -> bool: return ChapterDirector.current.is_last_card_up(), 60.0, "the last card")
	bot.shot("card")
	var gone: bool = await bot.wait_for(func() -> bool: return bot.main.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, 60.0, "the host has gone")
	await bot.wait(0.5)
	_check("the card stays", gone and ChapterDirector.current.is_last_card_up(), "mouse %d" % Input.mouse_mode)
	for index: int in 6:
		bot.shot("card_alone_%d" % index)
		await bot.wait(2.5)
	_check("the mouse is free", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "mouse %d" % Input.mouse_mode)
	var buttons: Array = bot.main.find_children("*", "Button", true, false).filter(func(one: Node) -> bool: return (one as Button).is_visible_in_tree()).map(
		func(one: Node) -> String: return (one as Button).text)
	bot.log_("END buttons in the tree (the card covers the rest): %s" % [buttons])
	# Keys that open or work a menu elsewhere must not take the card or the mouse away.
	for code: Key in [KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_SPACE, KEY_E] as Array[Key]:
		await bot.tap_key(code)
		await bot.wait(0.4)
		var focus: Control = bot.get_viewport().gui_get_focus_owner()
		_check("%s under the card" % OS.get_keycode_string(code), Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and ChapterDirector.current.is_last_card_up(),
			"mouse %d, card %s, focus %s" % [Input.mouse_mode, ChapterDirector.current.is_last_card_up(), (focus as Button).text if focus is Button else str(focus)])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ChapterDirector.current.is_last_card_up():
		await bot.click("END_TO_MENU")
	await bot.wait(2.0)
	bot.shot("menu")
	_state("after the card")
	_check("my save is untouched", _save_now() == before, _save_now())
	await bot.click("MENU_CONTINUE" if bot.until == "continue" else "MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory, 60.0, "my own game")
	await bot.wait(8.0)
	bot.shot("my_own_game")
	_check("my own game runs", bot.player() != null and not bot.player().is_dead, "chapter %d, %s, story %s" % [ChapterDirector.current.chapter, bot._where(), bot.story().get(&"phase")])


## The save on the disk as a fingerprint.
func _save_now() -> String:
	var path: String = SaveData.resolve(SaveData.PATH)
	return "%s %s" % [path, FileAccess.get_md5(path) if FileAccess.file_exists(path) else "none"]


## Alone past the two on the bench, with a picture after each of the three lines.
func bench() -> void:
	await menu_solo()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory, 60.0, "riverside level")
	await bot.wait(5.0)
	await bot.mount()
	var ride: RiversideStory = bot.story() as RiversideStory
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.RIDE, 20.0, "RIDE")
	_shots_of_the_bench(ride)
	_look_at_the_bench(ride)
	var past: Array = Array(RiversideKit.ROUTE).filter(func(at: Vector3) -> bool: return at.z > 150.0)
	await bot.go(past, 2.5, false, func() -> bool: return ride.phase != RiversideStory.Phase.RIDE)
	_check("the three lines were said in order", _bench_lines(ride) == ["BC_AGAIN", "BC_LATER", "BC_WONDER"], str(ride.narrator.heard))


## The rider turns their head to the two while they pass.
func _look_at_the_bench(ride: RiversideStory) -> void:
	while is_instance_valid(ride) and ride.phase <= RiversideStory.Phase.RIDE:
		await bot.get_tree().process_frame
		var me: Player = bot.player()
		if me == null or me.vehicle == null or not is_instance_valid(ride):
			continue
		var to: Vector3 = ride.couple.global_position - me.global_position
		if to.length() < 26.0 and to.z < 6.0:
			me.set(&"_ride_look", clampf(wrapf(atan2(-to.x, -to.z) - me.vehicle.rotation.y, -PI, PI), -1.7, 1.7))


## Two players ride past the bench: both hear the same three lines. arg role=host|join.
func net_bench() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _first_scene()
	await bot.mount()
	await _until("R:RIDE", 60.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	var aside: Vector3 = Vector3(0.9 if bot.role == "join" else -0.6, 0.0, 0.0)
	var way: Array = Array(RiversideKit.ROUTE).filter(func(at: Vector3) -> bool: return at.z > 170.0 and at.z < 400.0).map(func(p: Vector3) -> Vector3: return p + aside)
	await bot.go(way, 3.0, false, func() -> bool: return _bench_lines(ride).size() >= 3)
	_check("the three lines were heard in order", _bench_lines(ride) == ["BC_AGAIN", "BC_LATER", "BC_WONDER"], str(ride.narrator.heard))
	_check("the two sit there", ride.couple != null or (bot.level().get(&"couple") as BenchCouple).visible)
	await bot.wait(2.0)


## A picture a moment after each of the lines.
func _shots_of_the_bench(ride: RiversideStory) -> void:
	for number: int in 3:
		while is_instance_valid(ride) and ride.couple.said <= number:
			await bot.get_tree().process_frame
		if not is_instance_valid(ride):
			return
		bot.log_("line %d at %.1f m from the bench" % [number, bot.player().global_position.distance_to(ride.couple.global_position)])
		await bot.wait(0.4)
		bot.shot("bench_line_%d" % number)


static func _bench_lines(ride: RiversideStory) -> Array:
	return ride.narrator.heard.filter(func(key: String) -> bool: return key.begins_with("BC_"))


## Looks up and around in the toilet and the shop (holes in ceilings), and at the farm after the cut.
func look_rooms() -> void:
	await menu_solo()
	await bot.wait(6.0)
	bot.story().set_physics_process(false)
	bot.level().call(&"set_night", true)
	await _light_on()
	for room: Array in [["toilet", Vector3(1572.4, 9.6, -106.0)], ["hall", Vector3(1577, 9.6, -99.5)]]:
		var at: Vector3 = RiversideKit.to_world(room[1])
		bot.teleport(at)
		await bot.wait(0.6)
		for i: int in 4:
			bot.look_at_point(at + Vector3(sin(TAU * i / 4.0 + 0.4) * 1.5, 2.6, cos(TAU * i / 4.0 + 0.4) * 1.5))
			await bot.wait(0.3)
			bot.shot("%s_up_%d" % [room[0], i])
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.UP * 8.0)
		var hit: Dictionary = bot.player().get_world_3d().direct_space_state.intersect_ray(ray)
		bot.log_("%s: above the head %s" % [room[0], hit.get("position", "nothing solid")])
	bot.main.call(&"_go_to_level", 14)
	await bot.wait(5.0)
	for i: int in 4:
		bot.look_at_point(bot.player().global_position + Vector3(sin(TAU * i / 4.0), 0.15, cos(TAU * i / 4.0)) * 8.0 + Vector3.UP * 1.6)
		await bot.wait(0.3)
		bot.shot("level14_%d" % i)


## What the freeze of a level change is made of: reading the files, building the nodes, entering the tree.
func load_split() -> void:
	await bot.wait(1.0)
	for path: String in ["res://levels/riverside_road/riverside_road.tscn", "res://levels/steppe_road/steppe_road.tscn"]:
		var t: int = Time.get_ticks_usec()
		var scene: PackedScene = load(path) as PackedScene
		var read: int = Time.get_ticks_usec()
		var made: Node = scene.instantiate()
		var built: int = Time.get_ticks_usec()
		made.name = "Level"
		var holder: Node = bot.main.get_node(^"Screen/SubViewport")
		var old: Node = holder.get_node(^"Level")
		holder.remove_child(old)
		old.queue_free()
		holder.add_child(made)
		var entered: int = Time.get_ticks_usec()
		PsxMaterial.apply_to(made)
		var dressed: int = Time.get_ticks_usec()
		bot.log_("SPLIT %s: load() %.0f ms, instantiate %.0f ms, add_child/_ready %.0f ms, PsxMaterial %.0f ms" % [path.get_file(), (read - t) / 1000.0, (built - read) / 1000.0, (entered - built) / 1000.0, (dressed - entered) / 1000.0])
		for i: int in 3:
			var a: int = Time.get_ticks_usec()
			await bot.get_tree().process_frame
			bot.log_("   frame after: %.0f ms" % ((Time.get_ticks_usec() - a) / 1000.0))
		await bot.wait(2.0)


## How light the places are: the sunset all round, then every night with the flashlight off and on.
func looks() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside")
	var level: Node3D = bot.level()
	await bot.wait(5.0)
	bot.teleport(Vector3(-23.0, 0.5, 340.0))
	for turn: int in 4:
		await _look_round("dusk", float(turn) * 90.0, 14.0)
	if bot.until == "dusk":
		return
	bot.story().set_physics_process(false)
	level.call(&"set_night", true)
	bot.teleport(level.call(&"far_spot", 0) as Vector3)
	await bot.wait(1.0)
	await _night("bridge", [0.0, 180.0])
	for place: Array in [[13, "steppe"], [9, "farm"], [10, "village"], [11, "forest"]]:
		bot.main.call(&"_go_to_level", place[0])
		await bot.wait(6.0)
		await _night(place[1] as String, [0.0, 120.0, 240.0])


func _night(name_: String, turns: Array) -> void:
	for turn: float in turns:
		await _look_round(name_, turn, 4.0)
	await _light_on()
	await _look_round(name_ + "_torch", turns[0] as float, -3.0)


func _look_round(name_: String, turn: float, up: float) -> void:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(up)).rotated(Vector3.UP, deg_to_rad(turn))
	bot.look_at_point(bot.player().global_position + Vector3.UP * 1.6 + way * 30.0)
	await bot.wait(0.5)
	bot.shot("%s_%03d" % [name_, int(turn)])


# ---- chapter 2: the farm --------------------------------------------------------------------------------

## The part under the farm is a stretch of its own (`farm_under`): the others go from the last part to the start.
func _farm_begin(with_under: bool = false) -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory, 60.0, "farm level")
	(bot.story() as FarmsteadStory).has_underground = with_under
	await bot.wait(3.0)
	bot.shot("farm_start")
	await light_up()
	# The level sees to it that everybody has come where the chapter begins (Arrivals): who is put elsewhere sooner is sent back.
	await bot.wait(5.0)


## Walks by the farmer's navigation mesh, as a player who knows the way, and opens the doors that are in it.
func _farm_go(to: Vector3, reach: float = 0.9) -> bool:
	var map: RID = (bot.level().get(&"hunters") as FarmHunters).farmer_map
	var near: Callable = func() -> bool: return bot.player().global_position.distance_to(to) < reach
	var there: bool = false
	for attempt: int in 4:
		var way: PackedVector3Array = NavigationServer3D.map_get_path(map, bot.player().global_position, to, true)
		var points: Array = Array(way.slice(1))
		# The mesh ends at the yard: the last steps are straight.
		if points.is_empty() or (points[points.size() - 1] as Vector3).distance_to(to) > reach:
			points.append(to)
		there = await bot.go(points, 0.45 if points.size() > 1 else reach, false, near, 2.5)
		if there:
			break
		if attempt < 3 and not await _open_door_ahead():
			# Caught on a corner the mesh does not know (a carried wheel is wide): a step to the side, then the way again.
			var at: Vector3 = bot.player().global_position
			var ahead: Vector3 = ((_along_way(map, at, to, 2.5) - at) * Vector3(1.0, 0.0, 1.0)).normalized()
			if ahead == Vector3.ZERO:
				break
			var aside: Vector3 = ahead.cross(Vector3.UP) * (1.2 if attempt % 2 == 0 else -1.2)
			# Past it too: the way of the farmer leads over things that a player walks round.
			await bot.go([at + aside - ahead * 0.5, at + aside + ahead * 2.8], 0.4, false, Callable(), 2.0)
	bot.log_("walk to %s: %s, now %s" % [to.snapped(Vector3.ONE * 0.1), there, bot._where()])
	return there


## The place so many metres on along the way.
func _along_way(map: RID, from: Vector3, to: Vector3, metres: float) -> Vector3:
	for point: Vector3 in NavigationServer3D.map_get_path(map, from, to, true):
		if point.distance_to(from) >= metres:
			return point
	return to


func _open_door_ahead() -> bool:
	for node: Node in bot.level().find_children("*", "Door", true, false):
		var door: Door = node as Door
		var shape: CollisionShape3D = door.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D
		if door.is_open or door.is_locked or shape.global_position.distance_to(bot.player().global_position) > 2.4:
			continue
		bot.look_at_point(shape.global_position)
		await bot.wait(0.3)
		bot.log_("door %s: prompt %s" % [door.name, bot._prompt()])
		await bot.tap(&"interact")
		await bot.wait(1.2)
		return door.is_open
	return false


## Nothing in view but a seat of a vehicle.
static func _is_only_a_seat(prompt: String) -> bool:
	return prompt in ["-", "PROMPT_RIDE"] or prompt.begins_with("TRUCK_PROMPT_")


## Looks at a point and holds E until `done` (or too long).
func _farm_use(what: String, at: Vector3, done: Callable, seconds: float) -> bool:
	await bot.wait(0.6)
	if bot.player().inspect.is_open():
		# What was just taken is before the eyes for the first time: "[E] puts it away".
		await bot.tap(&"interact")
		await bot.wait(0.5)
	for height: float in [0.0, 0.08, -0.08, 0.2, -0.2]:
		bot.look_at_point(at + Vector3.UP * height)
		await bot.wait(0.3)
		if not _is_only_a_seat(bot._prompt()):
			break
	bot.log_("%s: prompt %s" % [what, bot._prompt()])
	if _is_only_a_seat(bot._prompt()):
		bot.shot("no_prompt_" + what.to_snake_case())
		return false
	bot.key(&"interact", true)
	await bot.wait(0.4)
	if not bool(done.call()) and not Input.is_action_pressed(&"interact"):
		# The system lets go of every key when the focus moves between windows.
		bot.log_("%s: the key was let go by itself, pressed again" % what)
		bot.key(&"interact", false)
		bot.key(&"interact", true)
	var ok: bool = await bot.wait_for(done, seconds, what)
	if not ok:
		bot.log_("%s: key held=%s" % [what, Input.is_action_pressed(&"interact")])
	bot.key(&"interact", false)
	await bot.wait(0.3)
	if not ok:
		bot.shot("failed_" + what.to_snake_case())
	return ok


func _farm_fetch(part: String) -> void:
	var item: WorldItem = bot.level().parts[part] as WorldItem
	await _farm_go(_stand_by(item.global_position), 0.6)
	bot.shot("at_" + part)
	var taken: Callable = func() -> bool: return bot.player().inventory.find_item(item.data) != null
	if not await _farm_use("take " + part, item.global_position, taken, 2.0):
		await bot.tap(&"interact")


## The place on the farmer's mesh nearest to a thing, on the floor it lies over.
func _stand_by(thing: Vector3) -> Vector3:
	var map: RID = (bot.level().get(&"hunters") as FarmHunters).farmer_map
	return NavigationServer3D.map_get_closest_point(map, thing + Vector3.DOWN * 0.8)


func _farm_step(step: int) -> void:
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	var at: Vector3 = pickup.vehicle.global_transform * (FarmPickup.POINTS[step] as Vector3)
	var out: Vector3 = (at - pickup.vehicle.global_position) * Vector3(1.0, 0.0, 1.0)
	var side: Vector3 = pickup.vehicle.global_basis.z * -1.0 if absf((FarmPickup.POINTS[step] as Vector3).z) > 2.0 else pickup.vehicle.global_basis.x * signf((FarmPickup.POINTS[step] as Vector3).x)
	# From 1.1 m straight before the jack the hold is lost on the way down to the knees (a fault of the game, 2026-12-29).
	await _farm_go(Vector3(at.x, 0.1, at.z) + side * 1.1, 0.5)
	if step in FarmsteadRules.WHEEL_STEPS:
		bot.teleport(Vector3(at.x, 0.15, at.z) + side * 0.8)
		await bot.wait(0.3)
	await _farm_use("step %d (out %.1f)" % [step, out.length()], at, func() -> bool: return pickup.done.has(step), FarmsteadRules.HOLD_SECONDS[step as FarmsteadRules.Step] + 3.0)


## Out of the corn to the bent bars and through them, crouched.
func _farm_crawl_in() -> void:
	await bot.go([Vector3(77.0, 0.0, 70.0), Vector3(76.0, 0.0, 40.0), Vector3(76.0, 0.0, 12.0), Vector3(76.0, 0.0, 3.0)], 1.0)
	bot.look_at_point(Vector3(76.0, 0.6, -2.0))
	await bot.wait(0.3)
	bot.shot("the_gap")
	var standing: bool = await bot.go([FarmFence.inside_spot() + Vector3(0.0, 0.0, -1.0)], 0.5, false, Callable(), 2.0)
	Input.action_press(&"crouch")
	await bot.wait(0.4)
	var crouched: bool = await bot.go([Vector3(76.0, 0.0, 2.0), FarmFence.inside_spot() + Vector3(0.0, 0.0, -1.0)], 0.5, false, Callable(), 6.0)
	Input.action_release(&"crouch")
	bot.log_("through the gap: standing %s, crouched %s, now %s" % [standing, crouched, bot._where()])


## The chapter on foot with the keys a player has, in two halves that can run side by side: the meeting, the tarp and
## the wheel; then the keys, the belt, the battery and the way out. The farmer walks but sees nobody.
func farm() -> void:
	await _farm_begin()
	var level: Node3D = bot.level() as Node3D
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = level.get(&"pickup") as FarmPickup
	_blind_farmer()
	if bot.until == "wheel":
		# Only the work at the wheel: the meeting is behind him.
		story._begin_search(FarmHunters.REST_AT)
		pickup._apply_uncovered.rpc()
		bot.teleport(Vector3(84.0, 0.3, -60.0))
		await _the_wheel(pickup)
		return
	await _farm_crawl_in()
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.LOOK, 5.0, "LOOK")
	await _farm_go(_stand_by(pickup.vehicle.to_global(Vector3(-1.9, 0.8, 0.0))), 0.6)
	await _farm_use("tarp", pickup.vehicle.global_position + Vector3.UP, func() -> bool: return not pickup.is_covered, 4.0)
	bot.shot("truck")
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.MEETING, FarmsteadStory.LOOKED_AFTER + 5.0, "MEETING")
	for index: int in 3:
		bot.look_at_point((level.get(&"walk") as Node3D).global_position + Vector3.UP * 1.2)
		await bot.wait(0.3)
		bot.shot("meeting_%d" % index)
		await bot.wait(9.0)
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.SEARCH, 60.0, "SEARCH")
	await _empty_sack()
	await _the_wheel(pickup)


## A new game on the farm and straight to the kitchen, with the keys a player has: the fridge is opened, looked into and shut (until=shut),
## left open (until=leave), or a drink is taken out of it and he goes (until=soda). Nothing is set by hand.
func farm_fridge() -> void:
	await _farm_begin()
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var scares: FarmsteadScares = bot.level().get(&"scares") as FarmsteadScares
	var furniture: Openables = bot.level().get(&"furniture") as Openables
	var door: Openables.Part = furniture.parts_of(AselFridge.FURNITURE)[0]
	await _farm_crawl_in()
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.LOOK, 5.0, "LOOK")
	bot.log_("FRIDGE inside the fence; the door stands %s" % Openables.State.find_key(door.state))
	await _farm_go(Vector3(64.1, 0.62, -46.3), 0.5)
	bot.log_("FRIDGE at it %.1f s after LOOK, phase %s" % [story.phase_time, _phase_now()])
	var is_shut: Callable = func() -> bool: return door.state == Openables.State.SHUT
	var handle: Callable = func() -> Vector3: return door.node.global_transform * Openables.handle_of(door).origin
	if door.state != Openables.State.OPEN:
		bot.look_at_point(handle.call() as Vector3)
		await bot.wait(0.4)
		bot.log_("FRIDGE prompt %s" % bot._prompt())
		await bot.tap(&"interact")
		await bot.wait(0.9)
	bot.shot("fridge_open")
	if bot.until == "soda":
		var store: FridgeStore = bot.level().get(&"fridge") as FridgeStore
		bot.look_at_point(store.items["FridgeEnergy"].global_position)
		await bot.wait(0.7)
		bot.log_("FRIDGE prompt %s" % bot._prompt())
		await bot.tap(&"interact")
		await bot.wait(0.6)
		var taken: Array = store.items.keys().filter(func(called: String) -> bool: return store.items[called].state == WorldItem.State.HELD)
		_check("fridge: something is taken out", taken.size() == 1, str(taken))
	elif bot.until != "leave":
		for height: float in [0.0, 0.25, -0.25, 0.45, -0.45]:
			bot.look_at_point((handle.call() as Vector3) + Vector3.UP * height)
			await bot.wait(0.25)
			if bot._prompt() == "PROMPT_CLOSE":
				break
		bot.log_("FRIDGE prompt %s" % bot._prompt())
		await bot.tap(&"interact")
		bot.log_("FRIDGE shut: %s" % is_shut.call())
	if bot.until in ["soda", "leave"]:
		bot.look_at_point(Vector3(61.5, 1.9, -43.0))
		bot.key(&"move_forward", true)
		await bot.wait(0.35)
		bot.key(&"move_forward", false)
	_check("fridge: she is there", await bot.wait_for(func() -> bool: return scares.director.playing() == AselFridge.ID, 1.5, "her"), "%.1f s after LOOK" % story.phase_time)
	await bot.wait(0.7)
	bot.shot("fridge_face")
	await bot.wait(7.0)


## One ambush of docs/SCARES.md, section 8, met as a player meets it: in through the bars, on foot to where things lie, nothing started by hand.
func _ambush(id: String, way: Array[Vector3], look: Vector3, seconds: float = 12.0) -> void:
	await _farm_begin()
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var scares: FarmsteadScares = bot.level().get(&"scares") as FarmsteadScares
	scares.ambushes.struck.connect(func(hit: String) -> void:
		bot.log_("AMBUSH %s hits %.1f s after LOOK at %s" % [hit, story.phase_time, bot._where()])
		await bot.wait(0.12)
		bot.shot("strikes_" + hit))
	await _farm_crawl_in()
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.LOOK, 5.0, "LOOK")
	for to: Vector3 in way:
		if ScareDirector.has_been(id):
			break
		var there: bool = await _farm_go(to, 0.5)
		bot.log_("AMBUSH way to %s: %s, now %s" % [to, there, bot._where()])
	if id == HeRuns.ID:
		# Somebody in an open yard at night looks about.
		for turn: int in 28:
			if ScareDirector.has_been(id):
				break
			bot.look_at_point(bot.player().global_position + Vector3(0.0, 1.5, -9.0).rotated(Vector3.UP, turn * 0.5))
			await bot.wait(1.3)
	elif not ScareDirector.has_been(id):
		bot.look_at_point(look)
	_check("ambush %s has the player" % id, await bot.wait_for(func() -> bool: return ScareDirector.has_been(id), seconds, id), "evening %s" % [ScareDirector.evening])
	await bot.wait_for(func() -> bool: return not scares.director.is_playing(), 20.0, "its end")
	_check("ambush %s leaves the player free" % id, not bot.player().feet_locked and not bot.player().is_dead)
	bot.shot("after_" + id)


func farm_carcass() -> void:
	await _ambush(FourthCarcass.ID, [Vector3(87.1, 0.1, -89.5), Vector3(88.2, 0.1, -95.2), Vector3(87.6, 0.1, -92.9), Vector3(87.1, 0.1, -89.5)], FourthCarcass.RAIL)


func farm_letter() -> void:
	await _ambush(YourLetter.ID, [Vector3(114.6, 0.1, -8.0)], Vector3(114.6, 1.3, -6.7))


func farm_mirror() -> void:
	await _ambush(TheFitting.ID, [Vector3(70.9, 3.62, -36.75)], TheFitting.GLASS)


func farm_bed() -> void:
	await _ambush(UnderTheBed.ID, [Vector3(63.2, 3.62, -43.5)], Vector3(62.4, 4.1, -43.6))


func farm_yard() -> void:
	await _ambush(HeRuns.ID, [Vector3(68.0, 0.1, -72.0), Vector3(80.0, 0.1, -86.0), Vector3(66.0, 0.1, -70.0)], Vector3(60.0, 1.5, -88.0), 40.0)


## The first road at night, ridden as a player rides it, from the cut: the one of its two ambushes that is asked for (by lot in the game).
func _night_ambush(id: String) -> void:
	await menu_solo()
	await bot.wait(5.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	ride.intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.FAR_RIDE, 20.0, "FAR_RIDE")
	var post: Ambushes = Ambushes.of(bot.level())
	bot.log_("AMBUSH by lot %s, asked for %s" % [post.only, id])
	post.only = id
	post.struck.connect(func(hit: String) -> void:
		bot.log_("AMBUSH %s hits %.1f s into the road at %s" % [hit, ride.phase_time, bot._where()])
		bot.shot("hit_" + hit))
	await bot.wait(1.7)
	if bot.player().vehicle == null:
		await bot.mount()
	await bot.go(_world(RiversideStory.ROUTE_FAR), 2.5, false, func() -> bool: return ride.phase >= RiversideStory.Phase.SHOPPING, 40.0)
	_check("ambush %s has the rider" % id, ScareDirector.has_been(id), "evening %s, phase %s" % [ScareDirector.evening, _phase_now()])
	_check("the rider is still on the road", bot.player() != null and not bot.player().is_dead)


func night_hands() -> void:
	await _night_ambush(GuessWho.ID)


func night_rider() -> void:
	await _night_ambush(RidesBeside.ID)


## On foot to every piece of furniture that opens, with the keys a player has: each is opened, what lies in it looked at, and after each the
## poltergeist is let loose. The farmer walks but sees nobody. What he could not get to on foot he is set before, and it is told.
func farm_cupboards() -> void:
	await _farm_begin()
	var level: Node3D = bot.level() as Node3D
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var furniture: Openables = level.get(&"furniture") as Openables
	var ghost: Poltergeist = Poltergeist.of(level)
	_blind_farmer()
	story._begin_search(FarmHunters.REST_AT)
	bot.teleport(Vector3(76.0, 0.3, -30.0))
	await bot.wait(1.0)
	var left: Array = furniture._bodies.keys()
	var opened: int = 0
	var seen: int = 0
	var kinds: Dictionary[String, int] = {}
	ghost.stirred.connect(func(kind: Poltergeist.Kind) -> void: kinds[Poltergeist.Kind.find_key(kind)] = kinds.get(Poltergeist.Kind.find_key(kind), 0) + 1)
	while not left.is_empty():
		var here: Vector3 = bot.player().global_position
		left.sort_custom(func(a: String, b: String) -> bool:
			return _how_far(here, furniture._bodies[a]) < _how_far(here, furniture._bodies[b]))
		var called: String = left.pop_front()
		var body: MeshInstance3D = furniture._bodies[called] as MeshInstance3D
		var front: Vector3 = body.global_transform * Vector3(body.get_aabb().get_center().x, 0.1, 0.72)
		if not await _farm_go(front, 0.6):
			bot.log_("CUPBOARD %s: not on foot" % called)
			bot.teleport(front + Vector3.UP * 0.1)
			await bot.wait(0.4)
		for part: Openables.Part in furniture.parts_of(called):
			# As somebody would who missed the handle: a little beside it, then crouched, then in the middle of the piece.
			for attempt: int in 4:
				if part.state == Openables.State.OPEN or Openables.LOCKED.has(part.id) and attempt > 0:
					break
				var aim: Vector3 = Openables.handle_of(part).origin if attempt < 3 else part.node.get_aabb().get_center()
				if attempt == 2:
					Input.action_press(&"crouch")
				bot.look_at_point(part.node.global_transform * aim + Vector3.UP * (0.0 if attempt != 1 else 0.06))
				await bot.wait(0.6)
				await bot.tap(&"interact")
				await bot.wait(0.9)
				Input.action_release(&"crouch")
			if part.state == Openables.State.OPEN or Openables.LOCKED.has(part.id):
				opened += 1
			else:
				bot.log_("CUPBOARD %s stays shut, prompt %s" % [part.id, bot._prompt()])
			for find: Node3D in (level.get_node(FarmFinds.NODE_NAME) as FarmFinds).finds:
				if find.visible and find.global_position.distance_to(bot.player().global_position) < 2.2 and not find.has_meta(&"seen"):
					bot.look_at_point((find as MeshInstance3D).global_transform * (find as MeshInstance3D).get_aabb().get_center())
					await bot.wait(0.5)
					if bot._prompt() == FarmFinds.PROMPT:
						find.set_meta(&"seen", true)
						seen += 1
						await bot.tap(&"interact")
						bot.shot(String(find.name))
		ghost.stir()
		await bot.wait(0.6)
	_check("every piece answers the hand", opened >= furniture.parts.size() - 1, "%d of %d" % [opened, furniture.parts.size()])
	_check("the finds are looked at", seen >= 30, "%d of %d" % [seen, (level.get_node(FarmFinds.NODE_NAME) as FarmFinds).finds.size()])
	bot.log_("POLTERGEIST %s" % kinds)


static func _how_far(from: Vector3, body: Node3D) -> float:
	return from.distance_to(body.global_position) + absf(from.y - body.global_position.y) * 6.0


func _the_wheel(pickup: FarmPickup) -> void:
	await _farm_fetch("pickup_jack")
	if bot.until == "wheel" and bot.save_from != "short":
		await _the_jack_from_near(pickup)
	await _farm_step(FarmsteadRules.Step.JACK_UP)
	await _farm_fetch("wrench")
	await _farm_step(FarmsteadRules.Step.NUTS)
	if bot.until == "wheel":
		# The bot does not get round the leaf of the garage's back door, a player does; here only the work counts.
		bot.teleport(_stand_by((bot.level().parts["pickup_wheel"] as WorldItem).global_position) + Vector3(1.0, 0.3, 0.0))
		await bot.wait(0.5)
	await _farm_fetch("pickup_wheel")
	# The doors opened on the way out stand in the straight line back, and the bot does not walk round a leaf.
	bot.teleport(Vector3(91.5, 0.3, -67.6))
	await _farm_step(FarmsteadRules.Step.WHEEL_ON)
	await _farm_step(FarmsteadRules.Step.JACK_DOWN)
	bot.log_("parts in: %d, checkpoint %s" % [pickup.parts(), CheckpointService.current.last.get("checkpoint_id", "")])


## The same hold from an arm's length, from nearer and from the side: whoever kneels down must not lose it. What the eyes
## meet when it is lost is in the log.
func _the_jack_from_near(pickup: FarmPickup) -> void:
	var step: int = FarmsteadRules.Step.JACK_UP
	var truck: Node3D = pickup.vehicle
	var at: Vector3 = truck.global_transform * (FarmPickup.POINTS[step] as Vector3)
	var point: RepairPoint = pickup.get(&"_points")[step] as RepairPoint
	var ray: Interactor = bot.player().get_node(^"%Interactor") as Interactor
	for place: Vector2 in [Vector2(0.8, 0.0), Vector2(1.1, 0.0), Vector2(1.1, 0.4), Vector2(1.1, -0.4), Vector2(1.3, 0.0), Vector2(0.95, 0.0), Vector2(1.1, 0.0)]:
		bot.teleport(Vector3(at.x, 0.3, at.z) + truck.global_basis.x * place.x + truck.global_basis.z * place.y)
		await bot.wait(1.2)
		if bot.player().inspect.is_open():
			await bot.tap(&"interact")
			await bot.wait(0.5)
		bot.look_at_point(at)
		await bot.wait(0.4)
		var asked: String = bot._prompt()
		bot.key(&"interact", true)
		var most: float = 0.0
		var lost: String = "never"
		for index: int in 24:
			await bot.wait(0.1)
			most = maxf(most, point.interactable().progress)
			if lost == "never" and ray.focus != point.interactable():
				var hit: Node = ray.get_collider() as Node
				var eye: Transform3D = ray.global_transform
				lost = "after %.1f s: the ray from %s to %s meets %s at %s, the point is at %s" % [(index + 1) * 0.1, eye.origin.snapped(Vector3.ONE * 0.01),
					(-eye.basis.z).snapped(Vector3.ONE * 0.01), bot.level().get_path_to(hit) if hit != null else ^"nothing", ray.get_collision_point().snapped(Vector3.ONE * 0.01), at.snapped(Vector3.ONE * 0.01)]
		bot.shot("jack_from_%d_%d_cm" % [roundi(place.x * 100.0), roundi(place.y * 100.0)])
		bot.key(&"interact", false)
		_check("the jack from %s m" % place, most > 0.4, "prompt %s, best share %.2f, lost %s" % [asked, most, lost])
		point.start_over()
		await bot.wait(1.2)


## He has been back for his sack while nobody looked: the cloth, the blood, the mugs with the names.
func _empty_sack() -> void:
	var sack: FarmSack = bot.level().get_node(^"FarmSack") as FarmSack
	await bot.wait_for(func() -> bool: return sack.is_empty, 40.0, "the sack is empty")
	bot.log_("sack laid %s, empty %s, names %s" % [sack.is_laid, sack.is_empty, sack.names])
	await _farm_go(sack.to_global(Vector3(0.0, 0.0, 1.4)), 0.6)
	bot.look_at_point(sack.global_position)
	await bot.wait(0.5)
	bot.shot("empty_sack")
	await bot.go([sack.to_global(Vector3(0.0, 0.0, 0.35))], 0.4, false, Callable(), 3.0)
	await _farm_use("mugs", sack.names_at(), func() -> bool: return sack.is_read, 2.0)
	await bot.wait(1.2)
	bot.shot("mugs")
	_check("the names are read", sack.is_read, "%s" % [sack.names])
	await bot.wait(8.0)
	bot.log_("said of the sack: %s" % [(bot.story() as FarmsteadStory).narrator.heard.slice(-6)])


## The two rooms of map set v25 upstairs, and the diary in the wife's wardrobe.
func _rooms_upstairs() -> void:
	var farm: Node3D = bot.level().get(&"farm") as Node3D
	for room: String in ["marker_nursery", "marker_wife_room"]:
		_check(room, await _farm_go(SteppeKit.marker(farm, room), 0.7), bot._where())
		for quarter: int in 4:
			bot.player().rotation.y = quarter * PI / 2.0 + 0.4
			bot.player().set_pitch(-0.15)
			await bot.wait(0.4)
			bot.shot("%s_%d" % [room.trim_prefix("marker_"), quarter])
	await _farm_go(Vector3(66.7, 3.6, -34.2), 0.5)
	for height: float in [4.6, 4.2, 5.0]:
		bot.look_at_point(Vector3(66.4, height, -32.8))
		await bot.wait(0.3)
		bot.log_("the wife's wardrobe: %s" % bot._prompt())
		if bot._prompt() != "-":
			await bot.tap(&"interact")
			break
	await bot.wait(1.0)
	bot.look_at_point(Vector3(66.75, 3.95, -32.75))
	await bot.wait(0.4)
	bot.log_("in the wardrobe: %s" % bot._prompt())
	bot.shot("diary")


func farm_house() -> void:
	await _farm_begin()
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	_blind_farmer()
	story._begin_search(FarmHunters.REST_AT)
	pickup._apply_uncovered()
	for step: FarmsteadRules.Step in FarmsteadRules.WHEEL_STEPS:
		pickup._apply_step(step)
	await bot.wait(1.5)
	bot.teleport(Vector3(78.0, 0.3, -38.0))
	await _farm_fetch("pickup_keys")
	await _rooms_upstairs()
	await _farm_fetch("pickup_battery")
	await _farm_step(FarmsteadRules.Step.KEYS)
	await _farm_step(FarmsteadRules.Step.BATTERY)
	await _farm_fetch("pickup_belt")
	# The farmer's way back leads over the kerbs of the cowshed, which only he can step over.
	bot.teleport(Vector3(60.0, 0.3, -16.0))
	await _farm_step(FarmsteadRules.Step.BELT)
	await _farm_fetch("pickup_fuel")
	await _farm_step(FarmsteadRules.Step.FUEL)
	bot.log_("parts in: %d, checkpoint %s" % [pickup.parts(), CheckpointService.current.last.get("checkpoint_id", "")])
	if bot.until != "parts":
		await _farm_drive(pickup, story)


## The whole truck with real keys, the way the owner played it: the tarp, the jack, the wheel, and the jack left under it.
## Every other part in, a crank says what is wrong; the stuck clock is let run out and the hint shows; then the jack comes
## down and it starts at the third try and drives out. Screenshots of the objective card and the hint.
func farm_full() -> void:
	await _farm_begin()
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	var hud: Hud = bot.main.find_children("*", "Hud", true, false)[0] as Hud
	var card: HudNotice = hud.get_node(^"%Notice") as HudNotice
	_blind_farmer()
	story._begin_search(FarmHunters.REST_AT)
	await bot.wait_for(func() -> bool: return card.current.get("text", "") == "F2_OBJ_TRUCK", 12.0, "the objective card")
	await bot.wait(0.5)
	bot.log_("objective card: %s" % card.current)
	bot.shot("card_objective")
	bot.teleport(FarmsteadStory.SPAWN_BY_TRUCK)
	await _farm_go(_stand_by(pickup.vehicle.to_global(Vector3(-1.9, 0.8, 0.0))), 0.6)
	await _farm_use("tarp", pickup.vehicle.global_position + Vector3.UP, func() -> bool: return not pickup.is_covered, 4.0)
	await _farm_fetch("pickup_jack")
	await _farm_step(FarmsteadRules.Step.JACK_UP)
	await _farm_fetch("wrench")
	await _farm_step(FarmsteadRules.Step.NUTS)
	await _farm_fetch("pickup_wheel")
	await _farm_step(FarmsteadRules.Step.WHEEL_ON)
	bot.teleport(Vector3(78.0, 0.3, -38.0))
	await _farm_fetch("pickup_keys")
	await _farm_fetch("pickup_battery")
	await _farm_step(FarmsteadRules.Step.KEYS)
	await _farm_step(FarmsteadRules.Step.BATTERY)
	await _farm_fetch("pickup_belt")
	await _farm_step(FarmsteadRules.Step.BELT)
	await _farm_fetch("pickup_fuel")
	await _farm_step(FarmsteadRules.Step.FUEL)
	bot.log_("in: %s, parts %d, the jack still under it" % [pickup.done.keys(), pickup.parts()])
	var truck: PickupTruck = pickup.vehicle
	await _board(truck)
	var told: Array[String] = []
	bot.player().message_requested.connect(func(key: String) -> void: told.append(key))
	bot.key(&"interact", true)
	await bot.wait(VehicleRules.CRANK_HOLD + VehicleRules.CRANK_SECONDS + 0.3)
	bot.key(&"interact", false)
	await bot.wait(0.3)
	bot.log_("crank with the jack under it: engine %d, told %s, coughs left %d" % [truck.engine, told, truck.coughs_left])
	bot.shot("wont_start_jack")
	# Ten minutes on this step, in a moment: the clock of the story runs to its end on its own.
	story.hints.waited = StepHints.WAIT - 0.5
	await bot.wait_for(func() -> bool: return card.current.get("text", "") == "F2_HINT_JACK_DOWN", 3.0, "the jack hint")
	await bot.wait(0.5)
	bot.log_("hint card: %s" % card.current)
	bot.shot("card_hint_jack")
	await bot.tap(&"interact")
	await bot.wait_for(func() -> bool: return bot.player().vehicle == null and truck.moves.is_empty(), 8.0, "out of the truck")
	# Round the nose on foot: the way of the farmer leads over the truck itself.
	var round_nose: bool = await bot.go([truck.to_global(Vector3(-1.9, 0.0, -3.6)) * Vector3(1.0, 0.0, 1.0), truck.to_global(Vector3(1.9, 0.0, -3.6)) * Vector3(1.0, 0.0, 1.0)], 0.5, false, Callable(), 4.0)
	bot.log_("round the nose: %s, now %s" % [round_nose, bot._where()])
	await _farm_step(FarmsteadRules.Step.JACK_DOWN)
	bot.log_("parts in: %d, phase %d" % [pickup.parts(), story.phase])
	await bot.wait(0.5)
	bot.shot("card_objective_start")
	await _farm_drive(pickup, story)


func _board(truck: PickupTruck) -> void:
	await _farm_go(truck.to_global(Vector3(-1.9, 0.0, 0.1)) * Vector3(1.0, 0.0, 1.0), 0.4)
	await bot.wait(0.5)
	for height: float in [0.9, 0.7, 1.1, 0.5]:
		bot.look_at_point(truck.to_global(Vector3(-0.9, height, 0.0)))
		await bot.wait(0.2)
		await bot.tap(&"interact")
		if bot.player().vehicle == truck:
			break
	await bot.wait_for(func() -> bool: return truck.moves.is_empty(), 8.0, "sits")
	bot.log_("in the truck: %s on seat %d" % [bot.player().vehicle == truck, truck.seat_of(bot.player().get_multiplayer_authority())])


func _blind_farmer() -> void:
	(bot.level().get(&"hunters") as FarmHunters).farmer.is_out_of_play = func(_peer: int) -> bool: return true
	_keep_calm()


## The bot walks for minutes without a flashlight or sweets: the dark alone would stop its heart.
func _keep_calm() -> void:
	while is_instance_valid(bot) and bot.is_inside_tree() and bot.multiplayer.is_server():
		for player: Node in bot.get_tree().get_nodes_in_group(&"players"):
			StressDirector.current.relieve(player.get_multiplayer_authority(), 100.0)
		await bot.wait(5.0)


## Every part is in: he takes the team; the dream is cut short by the host, the bolt, the grate and the tunnels are
## worked with real keys, the key is pulled off his belt from behind and turned in the lock.
func farm_under() -> void:
	await _farm_begin(true)
	# The level still sees to it that everybody has come where the chapter begins (Arrivals).
	await bot.wait(5.0)
	_fill_truck(Vector3(91.0, 0.3, -67.0))
	await _be_taken()
	await _leave_basement()
	await _fetch_key()


## Killed in the basement, back at its checkpoint: one can get out of it all the same.
func farm_under_again() -> void:
	await _farm_begin(true)
	await bot.wait(5.0)
	_fill_truck(Vector3(91.0, 0.3, -67.0))
	await _be_taken()
	await bot.wait_for(func() -> bool: return (bot.story() as FarmsteadStory).phase == FarmsteadStory.Phase.BASEMENT, 90.0, "BASEMENT")
	await bot.wait(4.0)
	var before: Node = bot.level()
	DeathDirector.current.kill(1)
	await bot.wait_for(func() -> bool: return bot.level() != null and bot.level() != before and bot.story() is FarmsteadStory and not bot.player().is_dead, 40.0, "back at the checkpoint")
	await bot.wait(8.0)
	var cages: FarmCages = bot.level().get(&"cages") as FarmCages
	bot.log_("again: phase %s, held %s, asleep %s, %s" % [FarmsteadStory.Phase.keys()[(bot.story() as FarmsteadStory).phase], cages.inside, bot.player().is_asleep, bot._where()])
	bot.shot("again")
	await _leave_basement()
	await _fetch_key()


## The same with two players. arg role=host|join. The host is taken with the other, wakes first and opens both cages.
func farm_under_net() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() != null and bot.player() != null, 60.0, "a level on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await bot.wait(6.0)
	if bot.role == "host":
		bot.main.call(&"_go_to_level", FarmsteadStory.LEVEL_INDEX)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 60.0, "farm on both")
	await bot.wait(4.0)
	if bot.role == "host":
		_fill_truck(Vector3(91.0, 0.3, -67.0))
	else:
		bot.teleport(Vector3(88.0, 0.3, -72.5))
	await _be_taken()
	if bot.role == "host":
		await _leave_basement()
		await _fetch_key()
		return
	var cages: FarmCages = bot.level().get(&"cages") as FarmCages
	await bot.wait_for(func() -> bool: return not bot.player().is_asleep, 60.0, "woken")
	_check("woken_by_the_friend", not bot.player().is_asleep and not bot.player().input_locked)
	# Left alone in the dark the heart gives out.
	await bot.tap_key(_key_of(&"flashlight"))
	bot.log_("awake, held %s at %s" % [cages.inside, bot._where()])
	await bot.wait(1.0)
	bot.shot("awake")
	await bot.wait_for(func() -> bool: return (bot.level().get(&"under") as FarmUnderground).grate_open, 90.0, "the grate is off here too")
	bot.look_at_point(FarmUnderground.GRATE_POINT)
	await bot.wait(1.0)
	bot.shot("grate")
	await bot.wait_for(func() -> bool: return (bot.level().get(&"under") as FarmUnderground).belt.at == UndergroundRules.KeyAt.TAKEN, 240.0, "the key is off the belt here too")
	bot.log_("key %s, asleep %s" % [(bot.level().parts["pickup_keys"] as WorldItem).holder_id, bot.player().is_asleep])
	await bot.wait(20.0)


func _fill_truck(stand: Vector3) -> void:
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	story._begin_search(FarmHunters.REST_AT)
	pickup._apply_uncovered.rpc()
	bot.teleport(stand)
	for step: int in FarmPickup.POINTS:
		pickup._apply_step.rpc(step)


func _be_taken() -> void:
	var carry: FarmCarry = bot.level().get(&"carry") as FarmCarry
	var cages: FarmCages = bot.level().get(&"cages") as FarmCages
	var me: int = bot.multiplayer.get_unique_id()
	bot.look_at_point(FarmPickup.AT + Vector3.UP)
	await bot.wait(1.5)
	bot.shot("dark")
	var farmer: FarmsteadFarmer = (bot.level().get(&"hunters") as FarmHunters).farmer
	for second: int in 60:
		if carry.holds(me) or bot.player().is_asleep:
			break
		if second % 2 == 0:
			bot.log_("he %s %s active=%s quarry=%s speed %.1f" % [farmer.global_position.snapped(Vector3.ONE * 0.1),
				Zorka.State.keys()[farmer.state], farmer.is_active, farmer.quarry != null, farmer.velocity.length()])
			for index: int in farmer.get_slide_collision_count():
				var hit: KinematicCollision3D = farmer.get_slide_collision(index)
				if absf(hit.get_normal().y) < 0.7 and hit.get_collider() is Node:
					bot.log_("  against %s at %s, breaking=%s" % [bot.level().get_path_to(hit.get_collider() as Node), hit.get_position().snapped(Vector3.ONE * 0.1), farmer._breaking])
		await bot.wait(1.0)
	bot.log_("he has me: carried=%s asleep=%s" % [carry.holds(me), bot.player().is_asleep])
	for index: int in 9:
		if not carry.holds(me):
			break
		bot.shot("taken_%d" % index)
		await bot.wait(1.0)
	await bot.wait_for(func() -> bool: return bot.player().is_asleep, 60.0, "asleep")
	await bot.wait(3.0)
	bot.shot("dream")
	bot.log_("held %s, %s" % [cages.inside, bot._where()])


## Host: goes in to the sleeper and shakes them awake with the key held.
func _shake(cages: FarmCages, peer: int, cage: int) -> void:
	var sleeper: Player = null
	for player: Player in Graybox.players(bot.get_tree()):
		if player.get_multiplayer_authority() == peer:
			sleeper = player
	if sleeper == null or not cages.dreams.is_asleep(peer):
		return
	await bot.wait(1.0)
	if FarmCages.is_below(cage):
		await _farm_go(sleeper.global_position + Vector3(0.0, 0.1, 1.5), 0.5)
	else:
		# A cage of the barn is wide: in by its doorway and up to the sleeper's side.
		var doorway: Vector3 = cages.door_at(cage) + Vector3(0.5, 0.0, 0.0)
		await bot.go([doorway + Vector3(0.0, 0.0, 1.0), doorway + Vector3(0.0, 0.0, -1.1)], 0.3, false, Callable(), 3.0)
	bot.shot("friend_asleep")
	await _farm_use("shakes the friend", sleeper.global_position + Vector3.UP * 0.2, func() -> bool: return not cages.dreams.is_asleep(peer), DreamRules.SHAKE_SECONDS + 4.0)
	_check("friend_shaken_awake", not cages.dreams.is_asleep(peer))
	await _farm_go(cages.door_at(cage) + Vector3(0.5, 0.1, 1.3), 0.8)


## Host: wakes, shakes the bolt loose, opens the others, pulls the grate off and creeps out.
func _leave_basement() -> void:
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var cages: FarmCages = bot.level().get(&"cages") as FarmCages
	var under: FarmUnderground = bot.level().get(&"under") as FarmUnderground
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.BASEMENT, 90.0, "BASEMENT")
	_blind_farmer()
	await bot.wait(1.0)
	cages.dreams.wake(1)
	await _watch_him_and_arman(under)
	if bot.until == "shown":
		return
	await bot.tap_key(_key_of(&"flashlight"))
	await bot.wait(0.5)
	bot.shot("cage_torch")
	var mine: int = cages.inside.get(1, FarmCages.COUNT)
	var bolt: Vector3 = cages.door_at(mine) + Vector3(0.5, 1.1, -0.16)
	await _farm_use("the bolt from inside", bolt, func() -> bool: return not cages.inside.has(1), FarmCages.PRY_SECONDS + 3.0)
	for peer: int in cages.inside.keys():
		var other: int = cages.inside[peer]
		await _farm_go(cages.door_at(mine) + Vector3(0.5, 0.1, 1.3), 0.6)
		await _farm_go(cages.door_at(other) + Vector3(0.5, 0.1, 1.3), 0.6)
		await _farm_use("a friend's bolt", cages.door_at(other) + Vector3(0.5, 1.1, 0.26), func() -> bool: return not cages.inside.has(peer), FarmCages.OPEN_SECONDS + 3.0)
		await _shake(cages, peer, other)
	bot.shot("basement")
	await _up_to_arman(story)
	await _farm_go(Vector3(79.6, -2.9, -88.55), 0.5)
	bot.shot("vent")
	await _farm_use("the grate", FarmUnderground.GRATE_POINT, func() -> bool: return under.grate_open, UndergroundRules.GRATE_SECONDS + 3.0)
	bot.shot("vent_open")
	await bot.tap_key(_key_of(&"crouch"))
	await bot.wait(0.5)
	await _farm_go(Vector3(76.15, -2.95, -86.0), 0.5)
	bot.shot("tunnel")
	await _farm_go(Vector3(77.6, -2.9, -71.5), 0.6)
	await bot.tap_key(_key_of(&"crouch"))
	bot.shot("shelter")
	await _farm_go(Vector3(78.0, 0.0, -79.4), 0.8)
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.KEY, 5.0, "KEY")
	bot.shot("out")


## Awake in the cage: the farmer at the bars with the key; when he has gone, Arman opposite, and the eyes go there.
func _watch_him_and_arman(under: FarmUnderground) -> void:
	var him: ArmanRemains = bot.level().get(&"arman") as ArmanRemains
	var farmer: FarmsteadFarmer = (bot.level().get(&"hunters") as FarmHunters).farmer
	var step: int = -1
	for index: int in 160:
		if int(under.shown.step) != step:
			step = under.shown.step
			bot.log_("KEY SHOWN %s, he is %.1f m off" % [KeyShown.Step.keys()[step], farmer.global_position.distance_to(bot.player().global_position)])
		if step in [KeyShown.Step.COMES, KeyShown.Step.LOOKS, KeyShown.Step.LEAVES]:
			# While he looks in: at the ring in his hand; then at the back of his belt.
			var at: Vector3 = farmer.global_transform * KeyShown.HOLDS if step == KeyShown.Step.LOOKS else farmer.to_global(farmer.rig().hips())
			bot.look_at_point(at)
			await bot.wait(0.05)
			bot.shot("key_%s" % (KeyShown.Step.keys()[step] as String).to_lower())
			bot.log_("KEY %s, goal %s, waits %.1f s, speed %.1f, day %s, he at %s, facing %.0f deg, I at %s, the ring %.1f m off" % [Zorka.State.keys()[farmer.state], (farmer.get(&"_goal") as Vector3).snapped(Vector3.ONE * 0.1), float(farmer.get(&"_patrol_until")) - float(farmer.get(&"_clock")),
				farmer.velocity.length(), farmer.day.is_on, farmer.global_position.snapped(Vector3.ONE * 0.1), rad_to_deg(farmer.rotation.y), bot._where(), at.distance_to(bot.player().global_position)])
		if him.was_seen and step == KeyShown.Step.DONE:
			break
		await bot.wait(0.25)
	bot.shot("arman_from_the_cage")
	_check("arman is seen from the cage", him.was_seen, "%s" % [(bot.story() as FarmsteadStory).narrator.heard.slice(-6)])
	await bot.wait(7.0)


func _up_to_arman(story: FarmsteadStory) -> void:
	var him: ArmanRemains = bot.level().get(&"arman") as ArmanRemains
	await _farm_go(him.global_position + him.global_basis.z * 1.2, 0.6)
	await _farm_use("arman", him.body.bone_position(&"chest"), func() -> bool: return story.body_found, 1.5)
	bot.shot("arman_near")
	_check("arman is looked at", story.body_found)


## Host: he is sent to look at a cage of the barn; the key is pulled from behind and brought back to the truck.
func _fetch_key() -> void:
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var cages: FarmCages = bot.level().get(&"cages") as FarmCages
	var under: FarmUnderground = bot.level().get(&"under") as FarmUnderground
	var farmer: FarmsteadFarmer = (bot.level().get(&"hunters") as FarmHunters).farmer
	for second: int in 60:
		if farmer.state == Zorka.State.PATROL:
			break
		if second % 3 == 0:
			var fear: Array = StressDirector.current.meters.keys().map(func(peer: int) -> String: return "%d: %.0f" % [peer, StressDirector.current.value_of(peer)])
			bot.log_("he %s %s on all fours=%s fear %s" % [farmer.global_position.snappedf(0.1), Zorka.State.keys()[farmer.state], farmer.is_crawling(), fear])
		await bot.wait(1.0)
	_check("he_walks_again", farmer.state == Zorka.State.PATROL)
	var gate: Vector3 = cages.gates()[1]
	farmer.activate(gate + Vector3(0.0, 0.1, 6.0))
	bot.teleport(gate + Vector3(1.5, 0.2, 7.0))
	farmer.check_cage(gate, 25.0)
	await bot.wait_for(farmer.is_checking, 20.0, "he looks at the bolt")
	bot.shot("he_checks")
	await _farm_go(farmer.to_global(Vector3(0.0, 0.1, 1.5)), 0.4)
	for index: int in 5:
		bot.look_at_point(under.belt._touch.global_position)
		await bot.wait(0.1)
	bot.log_("at his back: prompt %s" % bot._prompt())
	bot.shot("belt")
	bot.key(&"interact", true)
	await bot.wait(0.7)
	bot.shot("pulling")
	await bot.wait_for(func() -> bool: return under.belt.at == UndergroundRules.KeyAt.TAKEN, 3.0, "the key is mine")
	bot.key(&"interact", false)
	bot.shot("got_it")
	bot.teleport(Vector3(91.0, 0.3, -67.0))
	await _farm_step(FarmsteadRules.Step.KEYS)
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.START, 5.0, "START")
	bot.log_("checkpoint %s" % CheckpointService.current.last.get("checkpoint_id", ""))


## Only the way out, everything already repaired.
func farm_gate() -> void:
	await _farm_begin()
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	_blind_farmer()
	story._begin_search(FarmHunters.REST_AT)
	pickup._apply_uncovered()
	for step: int in FarmPickup.POINTS:
		pickup._apply_step(step)
	bot.teleport(pickup.vehicle.to_global(Vector3(-2.2, 0.3, 0.2)))
	await _farm_drive(pickup, story)


## The garage gate in three runs, the main gate in two, the storm, the stalled engine, the cow, and away.
func _farm_way_out(truck: PickupTruck) -> void:
	var level: Node3D = bot.level() as Node3D
	var finale: FarmFinale = level.get(&"finale") as FarmFinale
	await _farm_ram(level.get(&"garage_gate") as GarageGate)
	await bot.wait(0.7)
	bot.shot("garage_open")
	var farm: Node3D = level.get(&"farm") as Node3D
	await bot.go([Vector3(125.0, 0.0, -70.5), Vector3(131.0, 0.0, -70.2)], 2.5)
	bot.shot("main_gate")
	await _farm_ram(level.get(&"gate") as YardGate)
	bot.shot("main_gate_open")
	await bot.go([Vector3(152.0, 0.0, -71.8)], 2.5)
	bot.log_("out: stage %s, truck at %s" % [FarmFinale.Stage.keys()[finale.stage], truck.global_position])
	bot.shot("storm")
	await bot.go([SteppeKit.marker(farm, "marker_exit_stall")], 2.5)
	await bot.wait_for(func() -> bool: return finale.stage >= FarmFinale.Stage.STALL, 6.0, "the engine dies")
	bot.player().set(&"_ride_look", 2.7)
	await bot.wait_for(func() -> bool: return finale.show != null and finale.show.clock > 3.4, 18.0, "the cow has him")
	bot.shot("look_back")
	await bot.wait_for(func() -> bool: return finale.stage == FarmFinale.Stage.GO, 8.0, "the engine catches")
	bot.shot("she_stands")
	bot.player().set(&"_ride_look", 0.0)
	var points: Array = []
	for mark: String in ["path_exit_after", "path_exit_02", "path_exit_03", "marker_exit_end"]:
		points.append(SteppeKit.marker(farm, mark))
	bot.log_("driven off: %s, stage %s" % [await bot.go(points, 5.0), FarmFinale.Stage.keys()[finale.stage]])


## Forward into the gate, back for a new run, until the chain tears.
func _farm_ram(gate: RammedGate) -> void:
	for ram: int in 8:
		if gate.is_broken:
			return
		bot.key(&"move_forward", true)
		var before: int = gate.hits
		await bot.wait_for(func() -> bool: return gate.hits > before, 4.0, "%s, ram %d" % [gate.name, before + 1])
		bot.key(&"move_forward", false)
		if not gate.is_broken:
			bot.key(&"move_back", true)
			await bot.wait(1.3)
			bot.key(&"move_back", false)


func _farm_drive(pickup: FarmPickup, story: FarmsteadStory) -> void:
	var truck: PickupTruck = pickup.vehicle
	await _farm_go(truck.to_global(Vector3(-1.9, 0.0, 0.1)) * Vector3(1.0, 0.0, 1.0), 0.4)
	# It slides on a little after the walk: only then is it clear which door is before it.
	await bot.wait(0.5)
	for height: float in [0.9, 0.7, 1.1, 0.5]:
		bot.look_at_point(truck.to_global(Vector3(-0.9, height, 0.0)))
		await bot.wait(0.2)
		bot.log_("at the door: %s" % bot._prompt())
		await bot.tap(&"interact")
		if bot.player().vehicle == truck:
			break
	bot.shot("getting_in")
	await bot.wait_for(func() -> bool: return truck.moves.is_empty(), 8.0, "everybody sits")
	bot.log_("in the truck: %s on seat %d" % [bot.player().vehicle == truck, truck.seat_of(bot.player().get_multiplayer_authority())])
	bot.shot("behind_the_wheel")
	for attempt: int in 4:
		if story.phase >= FarmsteadStory.Phase.ESCAPE:
			break
		bot.key(&"interact", true)
		await bot.wait(2.6)
		bot.key(&"interact", false)
		await bot.wait(1.2)
		bot.log_("crank %d: engine %d phase %d" % [attempt + 1, truck.engine, story.phase])
	bot.shot("engine_runs")
	bot.key(&"headlights", true)
	await bot.wait(0.15)
	bot.key(&"headlights", false)
	bot.player().set_pitch(0.0)
	await bot.wait(0.4)
	var eye: Camera3D = bot.get_viewport().get_camera_3d() if bot.player().get_viewport() == null else bot.player().get_viewport().get_camera_3d()
	bot.log_("eye over the truck: %s" % (truck.global_transform.affine_inverse() * eye.global_position))
	bot.shot("headlights")
	if bot.until != "village":
		_end_as_released()
	await _farm_way_out(truck)
	if bot.until == "village":
		await bot.wait_for(func() -> bool: return bot.story() is N3Story, 60.0, "chapter 3")
		await bot.wait(3.0)
		bot.shot("village")
		return
	await _the_end(story)


## A development build goes on to the drafts of chapter 3. The released game ends here: `ChapterDirector.complete_chapter`
## calls `finish_game(PAUSE)`. The bot keeps the first from happening and does the second.
func _end_as_released() -> void:
	(bot.level().get(&"finale") as FarmFinale).driven_off.connect(func() -> void:
		ChapterDirector.current.set(&"_busy_until_msec", Time.get_ticks_msec() + 600000))


## Black, the lantern and the tune; then the last card, the numbers and the main menu.
func _the_end(story: FarmsteadStory) -> void:
	if bot.multiplayer.is_server():
		await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.DONE, 30.0, "DONE")
	else:
		# The phase is the host's; a guest sees the black come.
		await bot.wait_for(func() -> bool: return CutscenePlayer.is_any_running(), 120.0, "the dark at the end")
	var began: int = Time.get_ticks_msec()
	while CutscenePlayer.is_any_running() and Time.get_ticks_msec() - began < 60000:
		bot.shot("dark_lantern")
		await bot.wait(1.5)
	bot.log_("the dark took %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	if bot.multiplayer.is_server():
		ChapterDirector.current.finish_game(Chapters.PAUSE)
	for index: int in 6:
		await bot.wait(1.5)
		bot.shot("ending_%d" % index)
	var buttons: Array = bot.main.find_children("*", "Button", true, false).filter(func(one: Node) -> bool: return (one as Button).is_visible_in_tree()).map(
		func(one: Node) -> String: return (one as Button).text)
	bot.log_("ending %s, buttons %s, mouse %d" % [ChapterDirector.current.ending, buttons, Input.mouse_mode])
	if not buttons.is_empty():
		await bot.click(buttons[-1])
		await bot.wait(2.5)
		_state("after the end")
		bot.shot("menu_again")


## Walks up to the farmer, is caught, gets out of the cage alone.
func farm_cage() -> void:
	await _farm_begin()
	var level: Node3D = bot.level() as Node3D
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var cages: FarmCages = level.get(&"cages") as FarmCages
	var carry: FarmCarry = level.get(&"carry") as FarmCarry
	story._begin_search(Vector3(60.0, 0.1, -20.0))
	bot.teleport(Vector3(60.0, 0.3, -12.0))
	await bot.wait(0.3)
	bot.look_at_point(Vector3(60.0, 1.4, -20.0))
	bot.shot("before_the_farmer")
	var farmer: FarmsteadFarmer = (level.get(&"hunters") as FarmHunters).farmer
	for index: int in 20:
		if carry.holds(1):
			break
		bot.log_("CAGE he %s at %s, %.1f m off, sees me %s, at his day's work %s" % [
			Zorka.State.keys()[farmer.state], farmer.global_position.snapped(Vector3.ONE * 0.1), farmer.global_position.distance_to(bot.player().global_position), farmer.sees(1), farmer.day.is_on])
		await bot.wait(1.0)
	if not carry.holds(1):
		# Only the rest is to be proven then: the hand, the way, the cage.
		bot.log_("CAGE he did not come by himself in 20 s")
		farmer._catch(bot.player())
	await bot.wait_for(func() -> bool: return carry.holds(1), 40.0, "caught")
	var since: int = Time.get_ticks_msec()
	await bot.wait(0.6)
	bot.shot("caught")
	for index: int in 4:
		await bot.wait(0.9)
		bot.shot("carried_%d" % index)
	await bot.wait_for(func() -> bool: return cages.is_held(1), 40.0, "in the cage")
	bot.log_("in the cage after %.1f s" % ((Time.get_ticks_msec() - since) / 1000.0))
	bot.shot("he_bolts_it")
	await bot.wait(2.5)
	bot.look_at_point(Vector3(12.6, 1.1, -69.7))
	await bot.wait(0.3)
	bot.shot("in_the_cage")
	bot.log_("cage: at %s held %s" % [bot._where(), cages.is_held(1)])
	await _dream()
	await bot.wait_for(func() -> bool: return not bot.player().is_asleep, 10.0, "awake")
	bot.log_("tag %s, he %s" % [EarTag.Colour.keys()[cages.tag_of(1)], Zorka.State.keys()[(level.get(&"hunters") as FarmHunters).farmer.state]])
	bot.shot("awake")
	await bot.wait(3.0)
	await _farm_use("pry", Vector3(12.6, 1.1, -69.75), func() -> bool: return not cages.is_held(1), FarmCages.PRY_SECONDS + 4.0)
	await bot.wait(1.0)
	var out: bool = await bot.go([Vector3(12.6, 0.0, -70.4), Vector3(12.6, 0.0, -68.6), Vector3(14.0, 0.0, -67.0)], 0.5, false, Callable(), 5.0)
	bot.shot("out_of_the_cage")
	bot.log_("out %s, held %s" % [out, cages.is_held(1)])


## Walks the dream to its end with the keys: from right mark to right mark, as somebody who has understood them.
## `until=lost`: stands still until the place has rotted.
func _dream() -> void:
	var dreams: DreamDirector = (bot.level().get(&"cages") as FarmCages).dreams
	if not await bot.wait_for(func() -> bool: return dreams.dream != null and dreams.dream.way != null, 15.0, "the dream"):
		return
	var began: int = Time.get_ticks_msec()
	var how: Array[StringName] = [&""]
	dreams.woke.connect(func(_who: Player, reason: StringName) -> void: how[0] = reason, CONNECT_ONE_SHOT)
	bot.log_("DREAM %s" % dreams.dream.theme)
	bot.tag("dream_%s" % dreams.dream.theme)
	var next: float = 0.0
	var way: Array[Vector3] = []
	var goal: Vector3 = Vector3.INF
	while is_instance_valid(dreams) and dreams.dream != null and bot.player().is_asleep:
		await bot.get_tree().physics_frame
		var dream: Dream = dreams.dream
		if dream == null or dream.walker == null:
			continue
		var past: float = (Time.get_ticks_msec() - began) / 1000.0
		if past >= next:
			next += 10.0
			bot.log_("DREAM %.0f s: scale %.0f, right %d, false %d, trap %s, at %s" % [past, dream.scale_of_it.value, dream.way.right_marks,
				dream.way.false_marks, dream.way.is_waiting, dream.walker.position.snapped(Vector3.ONE * 0.1)])
			bot.shot("dream_%s" % dream.theme)
		if bot.until == "lost":
			continue
		var right: Vector3 = dream.way.right_place()
		if right != goal:
			goal = right
			way = await _way_in_dream(dream, right)
		_step_in_dream(dream, way)
	bot.release_all()
	bot.log_("DREAM over after %.0f s: %s" % [(Time.get_ticks_msec() - began) / 1000.0, how[0]])


## The points to the right mark; in the house through its door, the two rooms and into the next corridor.
func _way_in_dream(dream: Dream, right: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if not right.is_finite():
		return points
	var house: DreamWayHouse = dream.way as DreamWayHouse
	var legs: Array[Vector3] = [right]
	if house != null:
		var key: Vector3i = house.right_door
		var beyond: Vector3i = Vector3i(key.x, key.y + key.z, -key.z)
		legs = [house._place_of(key, -0.7), house._place_of(key, 0.75), house._place_of(beyond, 0.75), house._place_of(beyond, -0.8)]
	var from: Vector3 = dream.walker.position
	for index: int in legs.size():
		# A shut door is no way for the search: straight through it.
		if house == null or index in [0, 2]:
			var search: DreamPath = DreamPath.to(dream.world, from, legs[index], DreamPath.FINE if house != null else DreamPath.CELL)
			while is_instance_valid(dream) and not search.advance():
				await bot.get_tree().physics_frame
			if search.is_there:
				points.append_array(Array(search.way()))
		points.append(legs[index])
		from = legs[index]
	return points


func _step_in_dream(dream: Dream, way: Array[Vector3]) -> void:
	var walker: DreamWalker = dream.walker
	while not way.is_empty() and DreamWay.flat(way[0] - walker.position).length() < 0.45:
		way.remove_at(0)
	if not way.is_empty():
		var to: Vector3 = way[0] - walker.position
		walker.rotation.y = atan2(-to.x, -to.z)
	bot.key(&"move_forward", not way.is_empty() or dream.walker.slow)


## Into the corn until she comes.
func farm_corn() -> void:
	await _farm_begin()
	bot.look_at_point(Vector3(84.0, 1.5, 60.0))
	await bot.go([Vector3(78.0, 0.0, 18.0)], 1.0)
	bot.shot("corn_warning")
	await bot.go([Vector3(80.0, 0.0, 38.0)], 1.0, false, func() -> bool: return (bot.level().get(&"hunters") as FarmHunters).cow.visible)
	bot.shot("she_comes")
	for index: int in 6:
		await bot.wait(1.0)
		bot.shot("kill_%d" % index)
	await bot.wait(14.0)
	bot.log_("after: dead %s phase %s at %s" % [bot.player().is_dead, bot.story().get(&"phase"), bot._where()])
	bot.shot("after_the_kill")


## Two players: the client lifts the tarp, fits the belt, is put in a cage; the host opens it; both drive out.
func net_farm() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(2.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 60.0, "farm on both")
	await bot.wait(5.0)
	var level: Node3D = bot.level() as Node3D
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = level.get(&"pickup") as FarmPickup
	var cages: FarmCages = level.get(&"cages") as FarmCages
	var hunters: FarmHunters = level.get(&"hunters") as FarmHunters
	var walk: SackWalk = level.get(&"walk") as SackWalk
	# The basement is a stretch of its own (`farm_under_net`).
	story.has_underground = false
	if is_host:
		_blind_farmer()
		bot.teleport(FarmFence.inside_spot() + Vector3(0.0, 0.3, -2.0))
	await bot.wait(1.0)
	if not is_host:
		bot.teleport(FarmsteadStory.SPAWN_BY_TRUCK)
		await bot.wait(0.5)
		await _farm_go(_stand_by(pickup.vehicle.to_global(Vector3(-1.9, 0.8, 0.0))), 0.6)
		await _farm_use("tarp", pickup.vehicle.global_position + Vector3.UP, func() -> bool: return not pickup.is_covered, 5.0)
	await bot.wait_for(func() -> bool: return not pickup.is_covered, 30.0, "uncovered on this side")
	await bot.wait_for(func() -> bool: return walk.is_playing, FarmsteadStory.LOOKED_AFTER + 10.0, "the sack walk")
	await bot.wait(4.0)
	bot.log_("walk at %s" % walk.global_position.snapped(Vector3.ONE * 0.1))
	if is_host:
		story._begin_search(Vector3(60.0, 0.1, -60.0))
		story._stop_walk.rpc()
	await bot.wait(1.0)
	bot.log_("farmer visible=%s at %s, walk=%s" % [hunters.farmer.visible, hunters.farmer.global_position.snapped(Vector3.ONE * 0.1), walk.visible])
	if not is_host:
		bot.teleport(Vector3(41.5, 0.3, -6.0))
		await bot.wait(0.5)
		await _farm_fetch("pickup_belt")
		bot.teleport(FarmsteadStory.SPAWN_BY_TRUCK)
		await bot.wait(0.5)
		await _farm_step(FarmsteadRules.Step.BELT)
	await bot.wait_for(func() -> bool: return pickup.parts() == 1, 40.0, "belt in on this side")
	await bot.wait(2.0)
	if is_host:
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			if node != bot.player():
				hunters.farmer._catch(node as Player)
	await bot.wait(1.2)
	bot.shot("client_taken")
	await bot.wait_for(func() -> bool: return not cages.inside.is_empty(), 40.0, "in the cage on this side")
	await bot.wait(1.5)
	bot.log_("held: me=%s at %s dead=%s locked=%s" % [cages.is_held(bot.player().get_multiplayer_authority()), bot._where(), bot.player().is_dead, bot.player().input_locked])
	var door: Door = level.get(&"farm").get_node(^"BarnCage1") as Door
	if is_host:
		bot.teleport(Vector3(12.6, 0.3, -68.6))
		await bot.wait(0.5)
		await _farm_use("unbolt", Vector3(12.6, 1.1, -69.65), func() -> bool: return door.is_open, 6.0)
	await bot.wait_for(func() -> bool: return door.is_open, 20.0, "cage open on this side")
	bot.shot("cage_open")
	if is_host:
		for peer: int in cages.dreams.sleepers():
			await _shake(cages, peer, 0)
	else:
		await bot.wait_for(func() -> bool: return not bot.player().is_asleep, 60.0, "woken by the host")
	if is_host:
		for step: int in FarmPickup.POINTS:
			if not pickup.done.has(step):
				pickup._apply_step.rpc(step)
	await bot.wait(1.0)
	bot.log_("parts %d phase %d" % [pickup.parts(), story.phase])
	if is_host:
		bot.teleport(pickup.vehicle.to_global(Vector3(-2.2, 0.3, 0.2)))
		await _farm_drive(pickup, story)
	else:
		var truck: PickupTruck = pickup.vehicle
		bot.teleport(truck.to_global(Vector3(0.4, 0.3, 4.2)))
		await bot.wait_for(func() -> bool: return truck.driver() == 1, 90.0, "the host drives")
		bot.shot("the_host_gets_in")
		for height: float in [0.9, 0.7, 1.1]:
			bot.look_at_point(truck.to_global(Vector3(0.3, height, 2.7)))
			await bot.wait(0.3)
			bot.log_("at the tail gate: %s" % bot._prompt())
			await bot.tap(&"interact")
			await bot.wait(0.4)
			if bot.player().vehicle != null:
				break
		await bot.wait_for(func() -> bool: return truck.moves.is_empty(), 8.0, "sits in the bed")
		bot.log_("client aboard: %s seat %d" % [bot.player().vehicle != null, pickup.vehicle.seat_of(bot.player().get_multiplayer_authority())])
		bot.shot("client_seat")
		await _the_end(story)


## The client quits in the middle of the farm: the host must go on where they were.
func net_farm_leave() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	await bot.wait(2.0)
	if bot.role == "host":
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 60.0, "farm on both")
	await bot.wait(5.0)
	if bot.role != "host":
		bot.teleport(Vector3(90.0, 0.3, -60.0))
		await bot.wait(6.0)
		return
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	_blind_farmer()
	story._begin_search(FarmHunters.REST_AT)
	pickup._apply_uncovered.rpc()
	pickup._apply_step.rpc(FarmsteadRules.Step.BELT)
	bot.teleport(Vector3(100.0, 0.3, -62.0))
	for index: int in 10:
		await bot.wait(1.5)
		bot.log_("alone=%s at %s parts %d phase %d story same=%s" % [bot.get_tree().get_nodes_in_group(&"players").size() == 1, bot._where(), pickup.parts() if is_instance_valid(pickup) else -1, (bot.story() as FarmsteadStory).phase, story == bot.story()])


## Two players: the goal, the notebook, the Tab card and the story's messages reach the client. The two copies should run
## with different profiles (APPDATA), as two real players have: their main menus are built differently. Prints CHECK lines.
func net_goals() -> void:
	var peers: Callable = func() -> bool: return Net.registry.entries.size() == 2
	if not await bot.wait_for(peers, 20.0, "two players in the lobby"):
		return
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(3.0)
	await _compare_goals("new_game")
	await _goal_card()
	if bot.role == "host":
		(bot.story().get(&"narrator") as StoryNarrator).message("MSG_HINT_NEW")
	var heard: PackedStringArray = []
	DialogueDirector.current.line_played.connect(func(_who: String, text: String, _colour: Color) -> void: heard.append(text))
	await bot.wait(1.0)
	if bot.role == "host":
		DialogueDirector.current.say("BARK_SANDBOX_TEST")
	var hud: Hud = bot.main.get_node(^"%Hud") as Hud
	await bot.wait_for(func() -> bool: return (hud.get_node(^"%Message") as Label).text == bot.tr("MSG_HINT_NEW"), 5.0, "story message")
	_check("message", (hud.get_node(^"%Message") as Label).text == bot.tr("MSG_HINT_NEW"))
	await bot.wait_for(func() -> bool: return not heard.is_empty(), 5.0, "spoken line")
	_check("subtitle", not heard.is_empty(), (hud.get_node(^"%Subtitle") as RichTextLabel).get_parsed_text())
	if bot.role == "host":
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 60.0, "farm on both")
	await bot.wait(4.0)
	await _compare_goals("chapter_2")
	if bot.role == "host":
		Notebook.current.set_page("f2_truck", "F2_NOTE_TITLE", "F2_NOTE_TEXT", (bot.level().get(&"pickup") as FarmPickup).checklist())
		CheckpointService.current.reach(bot.level(), "qa_goals", bot.player().global_position, 14)
	await bot.wait(1.0)
	await _compare_goals("page")
	if bot.role == "host":
		Notebook.current.set_objective("")
		bot.main.call(&"_reload_checkpoint")
	await bot.wait(8.0)
	await _compare_goals("checkpoint")
	_check("rpc_paths", _unnamed_rpc_nodes(bot.main).is_empty(), ", ".join(_unnamed_rpc_nodes(bot.main)))
	if bot.role == "host":
		await bot.wait(7.0)
		return
	# Out, and back in the middle of the chapter: refused with a reason, and nothing of the old game is left over.
	bot.main.call(&"_leave_to_main_menu")
	_check("left", Notebook.current.objective_key == "" and Notebook.current.entries.is_empty())
	await bot.wait(1.0)
	var reasons: PackedStringArray = []
	Net.rejected.connect(func(key: String) -> void: reasons.append(key))
	bot.call(&"_connect")
	await bot.wait_for(func() -> bool: return not reasons.is_empty(), 4.0, "the refusal")
	_check("join_mid_chapter", reasons == PackedStringArray(["MSG_ALREADY_STARTED"]), ", ".join(reasons))
	await bot.wait(0.5)
	bot.shot("refused")


## Pictures of the menus and the HUD in both languages; the language changes in the settings while everything is open.
func language() -> void:
	var menu: MainMenu = bot.main.find_children("*", "MainMenu", true, false)[0] as MainMenu
	menu._open_settings()
	for code: String in ["ru", "en"]:
		_pick_language(menu._settings, code)
		await bot.wait(0.3)
		bot.shot("settings_" + code)
		menu._close_settings()
		await bot.wait(0.3)
		bot.shot("menu_" + code)
		menu._open_settings()
	menu._settings._show_controls()
	await bot.wait(0.3)
	bot.shot("controls_en")
	menu._settings._hide_controls()
	menu._close_settings()
	bot.click("MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside")
	await bot.wait(5.0)
	var hud: Hud = bot.main.get_node(^"%Hud") as Hud
	var card: GoalHint = hud.get_node(^"%GoalHint") as GoalHint
	card.waited = GoalHint.WAIT
	await bot.wait(0.8)
	hud.show_message("MSG_PLAYER_LEFT", [PlayerRegistry.CHARACTERS[1]])
	DialogueDirector.current.say("BARK_SANDBOX_TEST")
	hud._on_prompt_changed("PROMPT_OPEN")
	for code: String in ["en", "ru"]:
		Settings.choose_language(code)
		await bot.wait(0.2)
		bot.shot("hud_" + code)
	bot.key(&"notebook", true)
	for code: String in ["ru", "en"]:
		Settings.choose_language(code)
		await bot.wait(0.2)
		bot.shot("notebook_" + code)
	bot.key(&"notebook", false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await bot.wait(0.3)
	var pause: PauseMenu = bot.main.get_node(^"%PauseMenu") as PauseMenu
	pause._open_settings()
	_pick_language(pause._settings, "ru")
	await bot.wait(0.2)
	bot.shot("pause_settings_ru")
	pause._close_settings()
	PauseMenu.dev_open = true
	await bot.wait(0.2)
	bot.shot("pause_ru")


## Every size of the window and the full screen, chosen in the settings as a player does: the picture fills all of it.
func screens() -> void:
	bot.click("MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside")
	await bot.wait(3.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await bot.wait(0.2)
	var settings: SettingsMenu = (bot.main.get_node(^"%PauseMenu") as PauseMenu)._settings
	(bot.main.get_node(^"%PauseMenu") as PauseMenu)._open_settings()
	var row: ScreenChoice = settings.find_child("Screen", true, false) as ScreenChoice
	var window: Window = bot.get_window()
	var wanted: Array[String] = []
	wanted.assign(row._choices.filter(func(choice: String) -> bool: return choice != ""))
	wanted.reverse()
	for choice: String in wanted:
		row.item_selected.emit(row._choices.find(choice))
		await bot.wait(0.8)
		var filled: Vector2 = window.get_visible_rect().size * window.get_screen_transform().get_scale()
		_check("screen " + choice, filled.distance_to(Vector2(window.size)) < 2.0 and window.get_screen_transform().origin.length() < 2.0,
			"window %s, picture %s, shown as '%s'" % [window.size, window.get_visible_rect().size, row.text])
		bot.shot("screen_" + choice)
	for expected: bool in [false, true]:
		await bot.tap_key(KEY_F11)
		await bot.wait(0.8)
		_check("F11", Settings.screen_mode.is_full() == expected, Settings.screen)
	window.mode = Window.MODE_WINDOWED
	await bot.wait(0.5)
	for odd: Vector2i in [Vector2i(1024, 768), Vector2i(2000, 800)]:
		window.size = odd
		await bot.wait(0.5)
		_check("odd", window.get_screen_transform().origin.length() < 2.0, "%s shown as '%s'" % [window.size, row.text])
		bot.shot("odd_%d" % odd.x)


func _pick_language(menu: SettingsMenu, code: String) -> void:
	var row: OptionButton = menu.find_child("Language", true, false) as OptionButton
	var index: int = Settings.LANGUAGES.keys().find(code)
	row.select(index)
	row.item_selected.emit(index)


## Two players in the village: the client is caught. Both see the body on the ground, the black screen, and both stand at
## the checkpoint again, alive, with the goal.
func net_caught() -> void:
	if not await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2, 20.0, "two players in the lobby"):
		return
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(1.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 3)
	await bot.wait_for(func() -> bool: return bot.level() != null and bot.level().scene_file_path.contains("n3_village") and bot.player() != null, 30.0, "village on both")
	await bot.wait(4.0)
	var hud: Hud = bot.main.get_node(^"%Hud") as Hud
	var fade: ColorRect = hud.get_node(^"%Fade") as ColorRect
	var client: Callable = func() -> Player:
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			if node.get_multiplayer_authority() != 1:
				return node as Player
		return null
	var victim: int = (client.call() as Player).get_multiplayer_authority()
	if is_host:
		await bot.wait(1.0)
		DeathDirector.current.kill(victim)
	_check("dead", await bot.wait_for(func() -> bool: return (client.call() as Player).is_dead, 8.0, "death"))
	await bot.wait(5.0)
	_check("plays_on", not DeathDirector.current.is_going_back() and fade.color.a < 0.05 and not bot.main.get_tree().paused, "one death takes nobody back")
	if not is_host:
		_check("watches", bot.player().spectator.target() != null and bot.player().spectator.target().get_multiplayer_authority() == 1)
	bot.shot("one_dead")
	if is_host:
		CheckpointService.current.reach(bot.level(), "cp3_1", bot.player().global_position, 10)
	_check("raised", await bot.wait_for(func() -> bool: return not (client.call() as Player).is_dead, 8.0, "raised at the checkpoint"))
	await bot.wait(2.0)
	bot.shot("raised")
	if is_host:
		DeathDirector.current.kill(victim)
		DeathDirector.current.kill(1)
	_check("all_dead", await bot.wait_for(func() -> bool: return bot.player().is_dead and (client.call() as Player).is_dead, 8.0, "both dead"))
	await bot.wait(0.3)
	_check("going_back", DeathDirector.current.is_doomed and CutscenePlayer.is_any_running(), "the scene of the last death")
	await bot.wait(1.5)
	bot.shot("dead")
	_check("fade", await bot.wait_for(func() -> bool: return fade.color.a > 0.9, 12.0, "black screen"))
	_check("alive", await bot.wait_for(func() -> bool: return client.call() != null and not (client.call() as Player).is_dead and not bot.player().is_dead, 10.0, "revived"))
	await bot.wait(4.0)
	_check("picture_back", fade.color.a < 0.05 and not DeathDirector.current.is_doomed)
	_check("goal_kept", Notebook.current.objective_key != "", Notebook.current.objective_key)
	var at: Vector3 = bot.player().global_position
	await bot.go([at + Vector3(0.0, 0.0, -2.5)], 0.8, false, Callable(), 3.0)
	_check("walks", bot.player().global_position.distance_to(at) > 1.0, "%s -> %s" % [at, bot.player().global_position])
	bot.shot("alive")
	await bot.wait(2.0)


const PACK_GOODS: Array[String] = ["bottle", "battery", "matches", "stone", "chocolate", "soda", "whistle", "fuse"]


## Two players: the host hands the client eight things and the camcorder; the client opens the backpack with the real
## key, takes the camcorder out and puts it back by clicking, and leaves; what was carried lies where it stood.
func net_backpack() -> void:
	if bot.role == "host":
		_post({})
	if not await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2, 20.0, "two players in the lobby"):
		return
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(2.0)
	var is_host: bool = bot.role == "host"
	var level: Node3D = bot.level() as Node3D
	var client: Callable = func() -> Player:
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			if node.get_multiplayer_authority() != 1:
				return node as Player
		return null
	var them: Player = client.call() as Player
	# The same things, by the same names, on both peers.
	var things: Array[WorldItem] = []
	for index: int in PACK_GOODS.size() + 1:
		var data_name: String = PACK_GOODS[index] if index < PACK_GOODS.size() else "camcorder"
		var data: ItemData = ResourceLoader.load(StartKit.DATA_DIR + data_name + ".tres") as ItemData
		var thing: WorldItem = Graybox.item(level, "QaPack%d" % index, data, them.global_position + Vector3(0.3 * index - 1.2, 0.3, 1.5))
		things.append(thing)
	await bot.wait(1.0)
	if is_host:
		for thing: WorldItem in things:
			them.inventory.pick_up(thing)
			await bot.wait(0.15)
	await bot.wait_for(func() -> bool: return them.inventory.model.backpack.size() == InventoryModel.CAPACITY and them.inventory.strap_item() != null, 15.0, "the things in the client's hands")
	await bot.wait(1.0)
	var mine: InventoryModel = them.inventory.model
	_check("filled", mine.hand != "" and mine.room_used() == InventoryModel.CAPACITY and mine.strap != "",
		"hand %s, %d in the backpack, %d places used" % [mine.hand.get_file(), mine.backpack.size(), mine.room_used()])
	await _compare_pack("filled", them)
	if not is_host:
		var hud: Hud = bot.main.get_node(^"%Hud") as Hud
		var panel: BackpackPanel = hud.get_node(^"Backpack") as BackpackPanel
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		await bot.tap_key(KEY_I)
		await bot.wait(0.4)
		_check("opens", panel.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
		bot.shot("backpack_open")
		_cell(panel, bot.tr("ITEM_MATCHES")).pressed.emit()
		await bot.wait(0.6)
		_check("swap", them.inventory.hand_item() == things[2] and mine.backpack.has(String(things[0].get_path())), mine.hand.get_file())
		await bot.tap_key(KEY_I)
		await bot.tap_key(KEY_G)
		await bot.wait(0.6)
		_check("dropped", them.inventory.hand_item() == null and things[2].state != WorldItem.State.HELD)
		await bot.tap_key(_key_of(CameraStrap.ACTION))
		await bot.wait(1.6)
		_check("camcorder_out", them.inventory.held_item() == things[-1] and them.camera_strap.is_viewing())
		bot.shot("backpack_camera")
		# Up at the eyes, the camcorder shows its files on a click.
		await _left_click()
		await bot.wait(0.6)
		_check("files", them.camera_strap.is_browsing())
		bot.shot("camera_rewatch")
		await bot.tap_key(_key_of(CameraStrap.ACTION))
		await bot.wait(1.6)
		_check("camcorder_back", them.inventory.held_item() == null and them.inventory.strap_item() == things[-1])
		await bot.tap_key(KEY_I)
		await bot.tap_key(KEY_I)
		await bot.wait(0.3)
		_check("closes", not panel.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
		bot.shot("hud_hand")
	await bot.wait(3.0)
	await _compare_pack("after_clicks", them)
	if not is_host:
		await bot.wait(2.0)
		bot.main.call(&"_leave_to_main_menu")
		return
	var stood: Vector3 = them.global_position
	await bot.wait(4.5)
	# All but the camcorder: that one goes to somebody else of the team.
	var dropped: int = things.filter(func(thing: WorldItem) -> bool: return is_instance_valid(thing) and thing.state != WorldItem.State.HELD and thing.global_position.distance_to(stood) < 3.0).size()
	_check("left_behind", dropped == things.size() - 1, "%d of %d lie where the client stood" % [dropped, things.size()])


func _left_click() -> void:
	for down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		Input.parse_input_event(click)
		for i: int in 4:
			await bot.get_tree().process_frame


func _gallery_of() -> TapeGallery:
	if TapeLog.current == null:
		return null
	for child: Node in TapeLog.current.get_children():
		if child is TapeGallery:
			return child as TapeGallery
	return null


const PACK_BOARD: String = "/../pack_board.json"


func _write_pack_board(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(bot.out + PACK_BOARD, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))


func _read_pack_board() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(bot.out + PACK_BOARD))
	return parsed as Dictionary if parsed is Dictionary else {}


func _cell(panel: BackpackPanel, words: String) -> Button:
	for cell: Node in panel.find_children("*", "Button", true, false):
		if (cell as Button).text.contains(words):
			return cell as Button
	return Button.new()


## The client writes its own hand and backpack, the host compares them with its copy of the client.
func _compare_pack(step: String, them: Player) -> void:
	var model: InventoryModel = them.inventory.model
	var text: String = "%s|%s" % [model.hand, ",".join(model.backpack)]
	if bot.role != "host":
		var board: Dictionary = _read_pack_board()
		board["pack_" + step] = text
		_write_pack_board(board)
		await bot.wait(0.5)
		return
	await bot.wait_for(func() -> bool: return _read_pack_board().has("pack_" + step), 20.0, "the client's backpack " + step)
	_check("same_" + step, _read_pack_board().get("pack_" + step, "") == text, text.get_file())


func _check(what: String, is_ok: bool, detail: String = "") -> void:
	bot.log_("CHECK %s %s %s" % ["ok  " if is_ok else "FAIL", what, detail])


## The host writes what it sees on the board, the client compares it with its own notebook.
func _compare_goals(step: String) -> void:
	var book: Notebook = Notebook.current
	var mine: Array = [book.objective_key, JSON.stringify(book.entries)]
	if bot.role == "host":
		_post({"step": step, "goal": mine[0], "pages": mine[1]})
		_check(step, mine[0] != "", mine[0])
		await bot.wait(2.0)
		return
	await bot.wait_for(func() -> bool: return _read_board().get("step", "") == step, 8.0, "the host's board " + step)
	await bot.wait(0.5)
	mine = [book.objective_key, JSON.stringify(book.entries)]
	var theirs: Dictionary = _read_board()
	_check(step, mine[0] != "" and mine[0] == theirs.get("goal") and mine[1] == theirs.get("pages"), "'%s' vs '%s', %d pages" % [mine[0], theirs.get("goal"), book.entries.size()])
	if mine[1] != theirs.get("pages"):
		bot.log_("pages here %s, pages of the host %s" % [mine[1], theirs.get("pages")])


## Two minutes on one goal bring the Tab card; the wait is cut short here.
func _goal_card() -> void:
	var card: GoalHint = bot.main.get_node(^"%Hud").get_node(^"%GoalHint") as GoalHint
	card.waited = GoalHint.WAIT - 0.5
	await bot.wait_for(func() -> bool: return card.is_called(), 4.0, "goal card")
	_check("goal_card", card.is_called())
	await bot.wait(0.8)
	bot.shot("goal_card")
	bot.key(&"notebook", true)
	await bot.wait(0.4)
	bot.shot("notebook")
	bot.key(&"notebook", false)


## Nodes that send messages but have a made-up name (@Node@12): the name differs between two copies, so nothing arrives.
func _unnamed_rpc_nodes(root: Node) -> PackedStringArray:
	var found: PackedStringArray = []
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		if script != null and not (script.get_rpc_config() as Dictionary).is_empty() and str(root.get_path_to(node)).contains("@"):
			found.append("%s (%s)" % [root.get_path_to(node), script.resource_path.get_file()])
	return found


## The farmer as he is: he hears a noise upstairs in the house, comes through the doors and takes the player.
func farm_hunted() -> void:
	await _farm_begin()
	var level: Node3D = bot.level() as Node3D
	var farmer: FarmsteadFarmer = (level.get(&"hunters") as FarmHunters).farmer
	(bot.story() as FarmsteadStory)._begin_search(Vector3(84.0, 0.1, -36.0))
	bot.teleport(SteppeKit.marker(level.get(&"farm") as Node3D, "item_keyring") + Vector3(-0.3, 0.2, 1.2))
	await bot.wait(0.5)
	for index: int in 45:
		if index % 6 == 0:
			NoiseSystem.report(bot.player().global_position, 60.0, NoiseSystem.Kind.ENGINE)
		await bot.wait(1.0)
		bot.log_("farmer %s state %s, %.1f m away, me %s" % [farmer.global_position.snapped(Vector3.ONE * 0.1), farmer.get(&"state"), farmer.global_position.distance_to(bot.player().global_position), bot._where()])
		if (level.get(&"cages") as FarmCages).is_held(1):
			bot.log_("TAKEN after %d s" % index)
			break
	bot.shot("hunted")


## The torch's beam on the steppe's ground at night, and what is in the hand: level, down, with and without its shadow.
func beam() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	await bot.wait(3.0)
	bot.story().set_physics_process(false)
	if bot.player().vehicle != null:
		bot.player().vehicle.request_exit()
	await bot.wait(1.0)
	await _light_on()
	var torch: Light3D = bot.player().get_node(^"%Flashlight") as Light3D
	for place: Vector3 in _m([bot.until if bot.until != "" else "marker_slide_bottom_04"]):
		bot.teleport(place + Vector3.UP * 0.3)
		await bot.wait(1.0)
		for up: float in [-6.0, -18.0, -35.0]:
			torch.shadow_enabled = true
			await _look_round("beam%d" % int(-up), 60.0, up)
		torch.shadow_enabled = false
		await _look_round("beam18_no_shadow", 60.0, -18.0)


## Riding in the steppe: both hands, then the torch in one of them with nobody steering, then with somebody who does; the
## top speed beside the friend's, the lost balance and the card that tells of the goals.
func one_hand() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	await bot.wait(3.0)
	var me: Player = bot.player()
	if me.vehicle == null:
		await bot.mount()
	var bike: Vehicle = me.vehicle
	if bike == null:
		bot.log_("no bike under the rider")
		return
	var friend: RoadFriend = (bot.story() as SteppeStory).friend
	var torch: Flashlight = me.get_node(^"%Flashlight") as Flashlight
	if torch.is_on:
		await _light_on()
	await bot.shot("seat")
	bot.key(&"move_forward", true)
	var fastest: Vector2 = Vector2.ZERO
	for i: int in 12:
		await _keep_straight(bike, friend, 0.5, 1.0)
		fastest = fastest.max(Vector2(absf(bike.speed), friend.speed))
	bot.log_("two hands: bike %.2f, friend %.2f m/s, lean %.2f" % [fastest.x, fastest.y, bike.balance.lean])
	await bot.shot("two_hands")
	await _light_on()
	await _keep_straight(bike, friend, 1.0, 0.0)
	await bot.shot("torch_out")
	var clock: float = 0.0
	while bike.balance.foot_left <= 0.0 and clock < 15.0:
		await bot.frames_(1)
		clock += bot.get_process_delta_time()
	bot.log_("nobody steers: foot down %s after %.1f s, lean %.2f" % [bike.balance.foot_left > 0.0, clock, bike.balance.lean])
	await bot.wait(0.4)
	await bot.shot("foot_down")
	bot.log_("speed after it: %.2f" % bike.speed)
	var lost: int = 0
	fastest = Vector2.ZERO
	for i: int in 40:
		await _keep_straight(bike, friend, 0.4, 1.0)
		fastest = fastest.max(Vector2(absf(bike.speed), friend.speed))
		lost += 1 if bike.balance.foot_left > 0.0 else 0
	bot.log_("16 s of steering against it: lost %d times, fastest %.2f" % [lost, fastest.x])
	bot.key(&"move_forward", false)
	var card: GoalHint = bot.get_tree().root.find_child("GoalHint", true, false) as GoalHint
	card.waited = GoalHint.WAIT - 0.5
	await bot.wait(1.5)
	await bot.shot("goal_card")
	bot.key(&"notebook", true)
	await bot.wait(0.7)
	await bot.shot("goal_open")
	bot.key(&"notebook", false)


## Holds a bike behind the friend: steers for the way the friend goes and, with `against` 1, also against its own lean.
func _keep_straight(bike: Vehicle, friend: RoadFriend, seconds: float, against: float) -> void:
	var clock: float = 0.0
	while clock < seconds:
		var to: Vector3 = friend.global_position - friend.global_basis.z * 6.0 - bike.global_position
		var off: float = angle_difference(bike.global_rotation.y, atan2(-to.x, -to.z))
		var wish: float = (-off * 2.0 - bike.balance.lean * 1.5) * against
		bot.key(&"move_left", wish < -0.2)
		bot.key(&"move_right", wish > 0.2)
		await bot.frames_(1)
		clock += bot.get_process_delta_time()
	bot.key(&"move_left", false)
	bot.key(&"move_right", false)


## Two players: the last time the farmer gets somebody, the client (or, `net_choke_host`, the host); the other stands near. Both print what their copy of the scene did. Prints CHECK lines.
func net_choke() -> void:
	await _net_choke(false)


func net_choke_host() -> void:
	await _net_choke(true)


func _net_choke(host_is_caught: bool) -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(1.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 60.0, "farm on both")
	await bot.wait(2.0)
	var caught: bool = is_host == host_is_caught
	var carry: FarmCarry = bot.level().get(&"carry") as FarmCarry
	var farmer: FarmsteadFarmer = (bot.level().get(&"hunters") as FarmHunters).farmer
	if is_host:
		_blind_farmer()
		(bot.story() as FarmsteadStory)._begin_search(Vector3(60.0, 0.1, -60.0))
	bot.teleport(Vector3(60.0, 0.3, -62.5) if caught else Vector3(64.0, 0.3, -64.0))
	await bot.wait(1.5)
	if is_host:
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			if (node == bot.player()) == host_is_caught:
				(bot.level().get(&"cages") as FarmCages).catches[node.get_multiplayer_authority()] = FarmCages.CATCHES
				farmer._catch(node as Player)
	if not await bot.wait_for(func() -> bool: return carry.is_choking(), 10.0, "the scene on this side"):
		return
	var choke: FarmChoke = carry.choke
	if not caught:
		var to: Vector3 = farmer.global_position - bot.player().global_position
		bot.player().rotation.y = atan2(-to.x, -to.z)
		bot.player().set_pitch(0.25)
	await bot.wait_for(func() -> bool: return choke.share(FarmChoke.Stage.CHOKE) > 0.5, 6.0, "in the hand")
	bot.shot("choke")
	_check("in_the_hand", choke.throat_place().distance_to(farmer.global_transform * farmer.rig().throat()) < 0.2, "%.2f" % choke.throat_place().distance_to(farmer.global_transform * farmer.rig().throat()))
	await bot.wait_for(func() -> bool: return not carry.is_on(), 15.0, "over")
	await bot.wait(0.2)
	# Two players: half the team is dead, so the other one follows soon (`DeathDirector`).
	_check("dead", bot.player().is_dead == caught)
	await bot.wait(0.8)
	bot.shot("after")
	_check("on_the_ground", absf(choke.body.global_position.y - farmer.global_position.y) < 0.3, "%.2f" % choke.body.global_position.y)
	_check("his_hand", farmer.rig().choke == 0.0)
	await bot.wait(3.0)
	_check("camera", is_instance_valid(choke) and (choke.camera != null) == caught, "nobody is left to watch")
	bot.shot("later")


## Two players: the client is caught and let out by the host. Then everything must work for them as before: take an
## item, open a door, be seen and hunted by the farmer.
func net_farm_freed() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(1.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 30.0, "farm on both")
	# Till the level has counted who has arrived.
	await bot.wait(6.0)
	var level: Node3D = bot.level() as Node3D
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var cages: FarmCages = level.get(&"cages") as FarmCages
	var farmer: FarmsteadFarmer = (level.get(&"hunters") as FarmHunters).farmer
	var mate: Player = null
	for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
		if node != bot.player():
			mate = node as Player
	var caught: Player = mate if is_host else bot.player()
	var peer: int = caught.get_multiplayer_authority()
	if is_host:
		bot.teleport(Vector3(12.6, 0.3, -67.6))
		story._begin_search(Vector3(60.0, 0.1, -20.0))
	else:
		bot.teleport(Vector3(60.0, 0.3, -12.0))
	await bot.wait(1.0)
	if is_host:
		# The one who helps is not to be caught as well.
		var carry: FarmCarry = level.get(&"carry") as FarmCarry
		farmer.is_out_of_play = func(who: int) -> bool: return who == 1 or cages.is_held(who) or carry.holds(who)
		farmer._catch(caught)
	await bot.wait_for(func() -> bool: return caught.carrier != null, 6.0, "caught")
	await bot.wait(1.5)
	if is_host:
		bot.look_at_point(farmer.global_position + Vector3.UP * 2.0)
	bot.shot("caught")
	await bot.wait_for(func() -> bool: return cages.is_held(peer), 40.0, "in the cage")
	bot.shot("bolted")
	await bot.wait(1.0)
	bot.log_("in: dead=%s locked=%s at %s" % [caught.is_dead, caught.input_locked, caught.global_position.snapped(Vector3.ONE * 0.1)])
	if is_host:
		var cage: int = cages.inside.get(peer, 0)
		var door: Door = level.get(&"farm").get_node("BarnCage%d" % (cage + 1)) as Door
		bot.teleport(door.global_position + Vector3(0.5, 0.3, 1.3))
		await bot.wait(0.4)
		await _farm_use("unbolt", door.global_position + Vector3(0.5, 1.1, 0.26), func() -> bool: return door.is_open, 6.0)
		for sleeper: int in cages.dreams.sleepers():
			await _shake(cages, sleeper, cage)
	await bot.wait_for(func() -> bool: return not cages.is_held(peer), 20.0, "let out")
	bot.log_("out: dead=%s locked=%s spot=%s vehicle=%s" % [caught.is_dead, caught.input_locked, caught.hiding.spot, caught.vehicle])
	if is_host:
		farmer.process_mode = Node.PROCESS_MODE_DISABLED
		await bot.wait(6.0)
		farmer.process_mode = Node.PROCESS_MODE_INHERIT
		farmer.global_position = Vector3(60.0, 0.1, -20.0)
		farmer.rotation.y = PI
		for index: int in 6:
			await bot.wait(1.0)
			if not is_instance_valid(caught):
				return
			bot.log_("farmer %s sees=%s held=%s mate at %s" % [Zorka.State.keys()[farmer.state], farmer.sees(peer), cages.is_held(peer), caught.global_position.snapped(Vector3.ONE * 0.1)])
		return
	bot.teleport(Vector3(41.5, 0.3, -6.0))
	await bot.wait(0.5)
	await _farm_fetch("pickup_belt")
	bot.log_("belt taken: %s" % (bot.player().inventory.held_item() != null))
	bot.teleport(Vector3(60.0, 0.3, -12.0))
	await bot.wait(9.0)
	bot.log_("end: held=%s at %s" % [cages.is_held(peer), bot._where()])


# ---- the chase from the bikes (chapter 1) ------------------------------------------------------------------

## A camera above and behind the player that keeps both the player and her in the picture (for the film only).
func _film_camera(s: SteppeStory) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	camera.name = "FilmCamera"
	camera.fov = 70.0
	bot.level().add_child(camera)
	camera.make_current()
	var follow: Callable = func() -> void:
		if not is_instance_valid(camera) or bot.player() == null:
			return
		var me: Vector3 = bot.player().global_position
		var her: Vector3 = s.cow.global_position if s.cow.visible else bot.marker("marker_cow_herd_behind")
		var gap: float = me.distance_to(her)
		var middle: Vector3 = me.lerp(her, clampf(0.75 - gap / 80.0, 0.3, 0.75))
		var back: Vector3 = ((me - her) * Vector3(1.0, 0.0, 1.0)).normalized()
		var wanted: Vector3 = me + back * 3.5 + Vector3.UP * 2.4 + back.cross(Vector3.UP) * 2.2
		camera.global_position = camera.global_position.lerp(wanted, 0.1) if camera.global_position.length() > 1.0 else wanted
		camera.look_at(middle + Vector3.UP * 1.0)
	bot.get_tree().process_frame.connect(follow)
	return camera


# ---- the owner's riverside fixes of 2026-12-21 ----------------------------------------------------------

const BUMP_BOARD: String = "/../bump_board.json"


func _bump_post(data: Dictionary) -> void:
	var board: Dictionary = _bump_read()
	board.merge(data, true)
	var file: FileAccess = FileAccess.open(bot.out + BUMP_BOARD, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(board))
		file.close()


func _bump_read() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(bot.out + BUMP_BOARD)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	return parsed as Dictionary if parsed is Dictionary else {}


func _flag(name_: String, seconds: float) -> bool:
	return await bot.wait_for(func() -> bool: return _bump_read().has(name_), seconds, "flag " + name_)


## Two players at the start of the riverside: the host rides into the joiner standing on the path (pushed and knocked
## down on the joiner's own screen), then into the joiner's bike (thrown off), then the host breaks every bike and both
## walk up to one (the line that the bikes are broken). arg role=host|join, port=<n>.
func net_bump() -> void:
	if bot.role == "host":
		_bump_post({"reset": true})
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	var said: Array[String] = []
	bot.player().message_requested.connect(func(key: String) -> void: said.append(key))
	var route: PackedVector3Array = RiversideKit.ROUTE
	var stand: Vector3 = PathWalker.point_at(route, 14.0)
	var beyond: Vector3 = PathWalker.point_at(route, 32.0)
	await bot.wait(4.0)
	if bot.role == "host":
		# Arman stays put: nobody is seated for him (he would seat the joiner after 45 s).
		bot.story().set_physics_process(false)
		await _flag("join_standing", 60.0)
		await bot.mount()
		var bike: Vehicle = bot.player().vehicle
		# A lambda keeps a copy of a number: the top speed lives in an array.
		var top: Array[float] = [0.0]
		await bot.go([stand + (stand - bike.global_position).normalized() * 0.1, beyond], 1.5, false,
			func() -> bool:
				top[0] = maxf(top[0], bike.speed)
				return _bump_read().has("join_knocked"), 14.0)
		bot.log_("HOST rode in at up to %.2f m/s, now %.2f m/s, seated %s, down %.2f" % [top[0], bike.speed, bot.player().vehicle != null, bot.player().down_left])
		bot.release_all()
		await _flag("join_on_bike", 60.0)
		var target: Array = _bump_read()["join_on_bike"] as Array
		var at: Vector3 = Vector3(float(target[0]), float(target[1]), float(target[2]))
		await bot.wait_for(func() -> bool: return bot.player().down_left <= 0.0, 10.0, "host up again")
		if bot.player().vehicle == null:
			await bot.mount()
		bike = bot.player().vehicle
		# The run-up along the path, from its start, straight into the joiner's bike.
		await bot.go([route[0]], 2.0, false, Callable(), 14.0)
		top[0] = 0.0
		await bot.go([at], 0.3, false, func() -> bool:
			top[0] = maxf(top[0], absf(bike.speed))
			return _bump_read().has("join_thrown") or bot.player().vehicle == null, 16.0)
		bot.release_all()
		bot.log_("HOST rode into the bike at up to %.2f m/s; host still seated %s, down %.2f" % [top[0], bot.player().vehicle != null, bot.player().down_left])
		bot.shot("host_after_bike_hit")
		await bot.wait(2.0)
		for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			(node as Vehicle).hurt(1000.0)
		_bump_post({"broken": true})
		await bot.wait(4.0)
		await bot.go([bike.global_position], 1.6)
		await bot.wait(1.0)
		bot.log_("HOST messages %s" % [said])
		bot.shot("host_broken")
		await _flag("join_done", 60.0)
	else:
		bot.teleport(stand + Vector3.UP * 0.3)
		bot.look_at_point(route[0] + Vector3.UP * 1.0)
		await bot.wait(1.0)
		var from: Vector3 = bot.player().global_position
		_bump_post({"join_standing": true})
		var knocked: bool = await bot.wait_for(func() -> bool: return bot.player().down_left > 0.0, 60.0, "knocked down")
		var down: float = bot.player().down_left
		await bot.wait(0.3)
		bot.shot("join_knocked")
		await bot.wait(0.7)
		bot.log_("JOIN KNOCKED %s down %.2f s, pushed %.2f m, crouched %s" % [knocked, down,
			from.distance_to(bot.player().global_position), (bot.player().get_node(^"%Stance") as Stance).is_crouched])
		_bump_post({"join_knocked": true})
		await bot.wait_for(func() -> bool: return bot.player().down_left <= 0.0, 10.0, "up again")
		await bot.mount()
		var bike: Vehicle = bot.player().vehicle
		# Rides back onto the path and stops there, in the way of the host's run-up.
		await bot.go([stand], 1.0, false, Callable(), 14.0)
		bot.release_all()
		await bot.wait_for(func() -> bool: return absf(bike.speed) < 0.05, 6.0, "stopped")
		bot.log_("JOIN on %s at %s" % [bike.name if bike != null else "-", bot._where()])
		var at: Vector3 = bot.player().global_position
		_bump_post({"join_on_bike": [at.x, at.y, at.z]})
		var thrown: bool = await bot.wait_for(func() -> bool: return bot.player().vehicle == null, 60.0, "thrown off")
		await bot.wait(0.3)
		bot.shot("join_thrown")
		bot.log_("JOIN THROWN %s, down %.2f, messages %s" % [thrown, bot.player().down_left, said])
		_bump_post({"join_thrown": true})
		await _flag("broken", 60.0)
		await bot.wait(1.5)
		said.clear()
		var nearest: Vehicle = null
		for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			var b: Vehicle = node as Vehicle
			if nearest == null or b.global_position.distance_to(bot.player().global_position) < nearest.global_position.distance_to(bot.player().global_position):
				nearest = b
		bot.log_("JOIN sees %s wrecked=%s" % [nearest.name, nearest.is_wrecked])
		await bot.go([nearest.global_position], 1.6)
		await bot.wait(0.6)
		bot.shot("join_broken_line")
		await bot.tap_key(_key_of(&"push_bike"))
		await bot.wait(0.5)
		bot.log_("JOIN BROKEN messages %s" % [said])
		_bump_post({"join_done": true})
	await bot.wait(2.0)


## The hands in the real farmhouse at night, with the real keys: a flashlight and a snack are taken where they lie, the
## light clicks, the phone borrows the hand, the snack is eaten, something is put down, a wardrobe hides. Many pictures.
func hands() -> void:
	await _farm_begin()
	_blind_farmer()
	# Not the arrival with the cow behind: the quiet search of the farm.
	(bot.story() as FarmsteadStory)._begin_search(FarmHunters.REST_AT)
	await bot.wait(1.0)
	var me: Player = bot.player()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var torch: WorldItem = bot.level().find_child("TorchHallSofa", true, false) as WorldItem
	await _walk_up_and_take(torch, Vector3(0.0, 0.0, 0.95), "torch")
	_check("torch_left", me.flashlight.is_out and not me.flashlight.is_on and me.inventory.held_item() == null)
	bot.raw_key(KEY_F, true)
	bot.raw_key(KEY_F, false)
	await bot.wait(0.3)
	_check("torch_on", me.flashlight.is_on and me.flashlight.visible)
	bot.shot("torch_on")
	for _press: int in 9:
		bot.raw_key(KEY_F, true)
		bot.raw_key(KEY_F, false)
		await bot.wait(0.06)
	await bot.wait(0.3)
	_check("torch_steady", me.animator.light_amount(me.flashlight.kind()) == 1.0)
	if not me.flashlight.is_on:
		await bot.tap(&"flashlight")
	await bot.tap_key(_key_of(&"phone"))
	await bot.wait(0.35)
	bot.shot("phone_comes")
	await bot.wait(0.6)
	_check("phone_up", me.pocket_light.lift == 1.0 and is_equal_approx(me.camera().fov, Settings.field_of_view), "the world is not nearer")
	bot.shot("phone_up")
	await bot.tap_key(_key_of(&"phone"))
	await bot.wait(0.8)
	_check("light_back", me.flashlight.is_on)
	var bar: WorldItem = bot.level().find_child("BarKitchenTable", true, false) as WorldItem
	await _walk_up_and_take(bar, Vector3(0.0, 0.0, 0.8), "bar")
	_check("bar_right", me.inventory.held_item() == bar and me.flashlight.is_on)
	bot.look_at_point(me.global_position + Vector3(0.0, 1.5, -4.0))
	await bot.wait(0.3)
	bot.shot("both_hands")
	await _act(&"throw_item")
	await bot.wait(0.45)
	bot.shot("eats")
	await bot.wait(1.2)
	_check("eaten", bar.state == WorldItem.State.CONSUMED)
	var can: WorldItem = await _give("soda", 0.9)
	can.global_position = bar.home + Vector3.UP * 0.15
	await bot.wait(0.5)
	bot.look_at_point(can.global_position)
	await bot.wait(0.5)
	await bot.tap(&"interact")
	await bot.wait(0.8)
	if me.inspect.is_open():
		await bot.tap(&"interact")
	await bot.wait(0.4)
	await _act(&"drop_item")
	await bot.wait(0.1)
	bot.shot("puts_down")
	await bot.wait(0.8)
	_check("put_down", can.state == WorldItem.State.IN_WORLD)
	bot.look_at_point(can.global_position)
	await bot.wait(0.4)
	bot.shot("lies")
	bot.raw_key(KEY_F, true)
	await bot.wait(0.6)
	bot.raw_key(KEY_F, false)
	await bot.wait(0.3)
	_check("held_puts_away", not me.flashlight.is_out and me.animator.light_amount(me.flashlight.kind()) == 0.0)
	bot.shot("empty_hands")


## An action that has no key in the bot's list, pressed for a moment.
func _act(action: StringName) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await bot.wait(0.08)


## Stands at `aside` of a thing, looks at it, presses E; pictures of the hand on its way.
func _walk_up_and_take(thing: WorldItem, aside: Vector3, shot_name: String) -> void:
	bot.teleport(thing.global_position * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.45, 0.0) + aside)
	await bot.wait(0.8)
	bot.look_at_point(thing.global_position)
	await bot.wait(0.4)
	bot.shot(shot_name + "_lies")
	await bot.tap(&"interact")
	for step: int in 4:
		await bot.wait(0.07)
		bot.shot("%s_%d" % [shot_name, step])
	await bot.wait(0.5)
	var me: Player = bot.player()
	_check(shot_name + "_taken", me.inventory.carries(thing), me.inventory.model.hand)
	if me.inspect.is_open():
		bot.shot(shot_name + "_looked_over")
		await bot.tap(&"interact")
		await bot.tap(&"interact")
		await bot.wait(0.4)
	if me.inspect.is_open():
		me.inspect.close()
	await bot.wait(0.4)


## A flashlight in the pocket, if there is none yet, and its beam on (without one the F key lights the phone).
func _light_on() -> void:
	var me: Player = bot.player()
	if me.inventory.best_torch() == null and bot.multiplayer.is_server():
		(await _give("flashlight")).take(me)
		await bot.wait(0.3)
	if not me.flashlight.is_on:
		await bot.tap(&"flashlight")


## A thing on the ground before the player, `ahead` metres away and `aside` to the right.
func _give(file_name: String, ahead: float = 1.2, aside: float = 0.0) -> WorldItem:
	var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	item.name = "Qa_%s_%d" % [file_name, bot.level().get_child_count()]
	item.data = load(StartKit.DATA_DIR + file_name + ".tres") as ItemData
	var me: Player = bot.player()
	bot.level().add_child(item)
	item.global_position = me.global_position + me.global_basis * Vector3(aside, 0.4, -ahead)
	await bot.wait(0.8)
	return item


func _turn_label() -> void:
	var inspect: ItemInspect = bot.player().inspect
	for i: int in 60:
		if inspect.is_readable() and inspect.facing() > 0.95:
			return
		bot.player().look(Vector2(-25.0, 0.0))
		await bot.wait(0.03)


## The phone in the real game, with real keys: out of the pocket, menu, snake, walking meanwhile, and away.
func phone_look() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_start_chapter", 0)
	await bot.wait_for(func() -> bool: return bot.player() != null and not bot.player().input_locked and not bot.player().feet_locked, 90.0, "free feet")
	await bot.wait(1.0)
	var me: Player = bot.player()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await bot.tap_key(_key_of(&"phone"))
	await bot.wait(0.8)
	_check("phone_reads", me.pocket_light.is_reading)
	bot.shot("under_the_card")
	await bot.wait(12.0)
	bot.shot("home")
	await bot.wait_for(func() -> bool: return not me.input_locked and not me.feet_locked, 120.0, "the talk of the beginning is over")
	var from: Vector3 = me.global_position
	bot.key(&"move_back", true)
	await bot.wait(1.0)
	bot.key(&"move_back", false)
	var walked: float = me.global_position.distance_to(from)
	_check("phone_walks", walked > 0.4 and walked < 2.2, "%.2f m" % walked)
	await bot.tap_key(KEY_ENTER)
	await bot.wait(0.3)
	bot.shot("menu")
	await bot.tap_key(KEY_4)
	await bot.tap_key(KEY_UP)
	await bot.wait(1.0)
	bot.shot("snake")
	await bot.tap_key(KEY_END)
	for digit: Key in [KEY_1, KEY_1, KEY_2] as Array[Key]:
		await bot.tap_key(digit)
	await bot.tap_key(KEY_HOME)
	await bot.wait(5.0)
	bot.shot("call")
	await bot.tap_key(_key_of(&"phone"))
	await bot.wait(0.1)
	_check("phone_away", me.pocket_light.kind == PocketLight.Kind.NONE)
	await bot.wait(0.5)
	bot.shot("away")


## The things of the v15 script in the night village: the rim, the looking over, the three lights, the backpack.
func items_look() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_start_chapter", 3)
	await bot.wait_for(func() -> bool: return bot.level() != null and bot.level().scene_file_path.contains("n3_village") and bot.player() != null, 40.0, "village")
	await bot.wait(5.0)
	var me: Player = bot.player()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	bot.teleport(Vector3(0.0, 0.1, 418.0))
	await bot.wait(0.5)
	me.set_pitch(-0.9)
	var row: PackedStringArray = ["tape", "water", "energy_drink", "chocolate", "dog_food", "bike_pump", "flashlight"]
	var laid: Array[WorldItem] = []
	for i: int in row.size():
		laid.append(await _give(row[i], 1.0, (i - 3) * 0.24))
		bot.log_("%s lies at %.3f, model %s" % [row[i], laid[i].global_position.y, laid[i].model_bounds()])
	bot.shot("rim_dark")
	await bot.tap(&"flashlight")
	await bot.wait(0.6)
	_check("weak_light", me.pocket_light.kind == PocketLight.Kind.PHONE)
	bot.look_at_point(laid[3].global_position)
	await bot.wait(0.4)
	bot.shot("rim_phone_focus")
	bot.look_at_point(laid[0].global_position)
	await bot.wait(0.3)
	await bot.tap(&"interact")
	_check("inspect_opens", await bot.wait_for(func() -> bool: return me.inspect.is_open(), 2.0, "inspection"))
	await bot.wait(0.4)
	bot.shot("inspect_turned_away")
	await _turn_label()
	bot.shot("inspect_label")
	await bot.tap(&"interact")
	await bot.wait(0.3)
	_check("reads", me.inspect.is_reading)
	bot.shot("inspect_text")
	await bot.tap(&"interact")
	await bot.wait(0.5)
	_check("closed", not me.inspect.is_open() and me.inventory.held_item() == laid[0])
	bot.shot("tape_in_hand")
	for i: int in [1, 5]:
		bot.look_at_point(laid[i].global_position)
		await bot.wait(0.3)
		await bot.tap(&"interact")
		await bot.wait(0.8)
		await _turn_label()
		bot.shot("inspect_" + row[i])
		await bot.tap(&"throw_item")
		_check("mouse_only_turns_" + row[i], me.inspect.is_open() and me.inventory.carries(laid[i]))
		await bot.tap(&"interact")
		await bot.tap(&"interact")
		await bot.wait(0.5)
	var note: WorldItem = await _give("note_missing", 1.3)
	bot.look_at_point(note.global_position)
	await bot.wait(0.3)
	await bot.tap(&"interact")
	await bot.wait(0.4)
	await bot.tap(&"interact")
	await bot.wait(0.3)
	_check("note_reads", me.inspect.is_reading)
	bot.shot("note_text")
	await bot.tap(&"interact")
	await bot.wait(0.5)
	_check("note_stays", note.visible and note.state == WorldItem.State.IN_WORLD)
	me.set_pitch(-0.1)
	await bot.wait(0.4)
	bot.shot("light_phone")
	await bot.tap_key(KEY_Q)
	await bot.wait(0.6)
	bot.shot("light_phone")
	await _light_on()
	await bot.wait(0.6)
	_check("torch", me.flashlight.is_on and me.pocket_light.kind == PocketLight.Kind.NONE)
	bot.shot("light_flashlight")
	await bot.tap_key(KEY_I)
	await bot.wait(0.4)
	bot.shot("backpack")
	await bot.tap_key(KEY_I)
	StressDirector.current.forced_active = true
	StressDirector.current.add_stress(1, 80.0)
	await bot.wait(0.5)
	bot.shot("stress_80")


## Two players face to face in the village: each sees the other's phone, then flashlight; the client's
## burned-out flashlight stays dead on the host; the client looks over what it took.
func net_lights() -> void:
	if not await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2, 20.0, "two players in the lobby"):
		return
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(1.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 3)
	await bot.wait_for(func() -> bool: return bot.level() != null and bot.level().scene_file_path.contains("n3_village") and bot.player() != null, 30.0, "village on both")
	await bot.wait(5.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var me: Player = bot.player()
	var other: Player = Graybox.players(bot.get_tree()).filter(func(p: Player) -> bool: return p != me)[0]
	bot.teleport(Vector3(0.0, 0.1, 418.0 if is_host else 415.6))
	await bot.wait(1.5)
	bot.look_at_point(other.global_position + Vector3.UP * 1.1)
	await bot.tap(&"flashlight")
	await bot.wait(1.0)
	_check("other_light", other.pocket_light.kind == PocketLight.Kind.PHONE)
	bot.shot("other_light")
	await bot.tap_key(KEY_Q)
	await bot.wait(1.0)
	_check("other_phone", other.pocket_light.kind == PocketLight.Kind.PHONE)
	bot.shot("other_phone")
	var torches: Array[Node] = bot.level().find_children("Kit_flashlight_*", "WorldItem", true, false)
	_check("kit", torches.size() == 2, str(torches.size()))
	var mine: WorldItem = torches[0 if is_host else 1] as WorldItem
	# One after the other: they lie a hand apart, and two bodies push each other away.
	if not is_host:
		await bot.wait(4.0)
	bot.teleport(mine.global_position + Vector3(0.0, 0.1, 0.9))
	await bot.wait(0.6)
	bot.look_at_point(mine.global_position)
	await bot.wait(0.4)
	await bot.tap(&"interact")
	_check("looks", await bot.wait_for(func() -> bool: return me.inspect.is_open(), 2.0, "inspection"))
	bot.shot("inspect_flashlight")
	await bot.tap(&"interact")
	await bot.wait(0.6)
	bot.teleport(Vector3(0.0, 0.1, 418.0 if is_host else 415.6))
	await bot.wait(1.0)
	if is_host:
		await bot.wait(4.0)
	bot.look_at_point(other.global_position + Vector3.UP * 1.1)
	await bot.tap(&"flashlight")
	await bot.wait(1.0)
	_check("other_torch", other.flashlight.is_on)
	bot.shot("other_torch")
	if not is_host:
		me.flashlight.call(&"_set_charge", 0.004)
	await bot.wait(3.0)
	var burned: WorldItem = torches[1] as WorldItem
	_check("burned_out", is_zero_approx(burned.charge), "%.3f" % burned.charge)
	_check("host_still_lit", (me if is_host else other).flashlight.is_on)
	_check("client_dark", not (other if is_host else me).flashlight.is_on)
	await bot.wait(1.0)


# ---- the den: whoever runs from the match (docs/SCARES.md, S14) ------------------------------------------------

## The farm with the ways underground open and the farmer about, as after the basement.
func _den_phase() -> void:
	await _farm_begin(true)
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	story._begin_search(FarmHunters.REST_AT)
	pickup._apply_uncovered.rpc()
	pickup._apply_all(false, FarmsteadRules.Step.values())
	story.phase = FarmsteadStory.Phase.BASEMENT
	pickup.take_key_out()
	await bot.wait(1.0)
	story.out_of_basement()
	await bot.wait(4.0)
	(bot.level().get(&"under") as FarmUnderground).open_grate()
	await bot.wait(3.0)
	_keep_calm()


## Where the ways out of the den lead to, and the one hiding place in it.
const TOP_OF_STAIRS: float = -28.0
const DEN_WAYS: Dictionary[String, Vector3] = {
	"truck": FarmsteadStory.SPAWN_BY_TRUCK, "yard": Vector3(50.0, 0.1, -20.0), "barn": Vector3(12.0, 0.2, -60.0), "west": Vector3(5.1, -3.0, -42.2), "bunk": Vector3(79.1, -3.0, -62.0),
	"stay": Vector3.ZERO, "clothes": Vector3(30.3, -3.0, -57.0),
}


## The way of the map touches the corners; a body goes round them.
func _round_the_corners(map: RID, way: PackedVector3Array) -> PackedVector3Array:
	var made: PackedVector3Array = way.duplicate()
	for index: int in range(1, way.size() - 1):
		var into: Vector3 = (way[index] - way[index - 1]) * Vector3(1.0, 0.0, 1.0)
		var on: Vector3 = (way[index + 1] - way[index]) * Vector3(1.0, 0.0, 1.0)
		if into.length() > 0.3 and on.length() > 0.3:
			made[index] = NavigationServer3D.map_get_closest_point(map, way[index] + (into.normalized() - on.normalized()).limit_length(1.0) * 0.4)
	return made


## The key is taken, he strikes his match, and the bot runs: until=<way>:<seconds late>,... save=refused (too soon after another hit), torch (its light is on).
## One line a run: caught or not, when, and how much too late he came to the end of the crawl.
func den_run() -> void:
	await _den_phase()
	# Held, not switched: the key says how it stands.
	Settings.crouch_toggle = false
	for run: String in bot.until.split(",", false):
		await _den_try(run.get_slice(":", 0), run.get_slice(":", 1).to_float())
	bot.log_("DEN done")


func _den_try(way_name: String, late: float) -> void:
	var scares: FarmsteadScares = bot.level().get(&"scares") as FarmsteadScares
	var under: FarmUnderground = bot.level().get(&"under") as FarmUnderground
	var cages: FarmCages = bot.level().get(&"cages") as FarmCages
	var carry: FarmCarry = bot.level().get(&"carry") as FarmCarry
	var farmer: FarmsteadFarmer = (bot.level().get(&"hunters") as FarmHunters).farmer
	ScareDirector.rhythm.advance(1200.0)
	ScareDirector.evening.clear()
	bot.teleport(Vector3(90.0, 0.3, -20.0))
	farmer.activate(DenLurk.SEAT + Vector3(-0.4, 0.05, -0.2))
	under.belt.item().release(under.belt._den + Vector3.UP * 0.1, Vector3.ZERO)
	under.belt._set_at(UndergroundRules.KeyAt.DEN)
	scares._on_left_in_den()
	if not await bot.wait_for(func() -> bool: return scares.lurk.step == DenLurk.Step.SITS, 30.0, "he sits"):
		bot.log_("DEN %s: he never sat down, he is in %s at %s" % [way_name, Zorka.State.keys()[farmer.state], farmer.global_position])
		return
	bot.teleport(Vector3(27.98, -2.9, -57.1))
	await bot.wait(0.8)
	var torch: Flashlight = bot.player().get_node(^"%Flashlight") as Flashlight
	torch.is_on = bot.torch
	scares._since_hit = 5.0 if bot.save_from == "refused" else 500.0
	# By the real key and the real hand.
	bot.look_at_point(under.belt.item().global_position)
	await bot.wait(0.4)
	await bot.tap(&"interact")
	if not await bot.wait_for(func() -> bool: return scares.lurk.step != DenLurk.Step.SITS or scares.director.is_playing(), 3.0, "the match"):
		return
	var began: float = under.belt._farmer._clock
	var clock: Callable = func() -> float: return farmer._clock - began
	await bot.wait(late)
	var map: RID = (bot.level().get(&"hunters") as FarmHunters).farmer_map
	var way: PackedVector3Array = [bot.player().global_position]
	if way_name != "stay":
		# Straight into the middle of the hole: it is no wider than a body.
		var hole: PackedVector3Array = [Vector3(25.15, -3.0, -56.3), Vector3(25.15, -3.0, -52.5)] if way_name == "west" else [Vector3(29.9, -3.0, -59.95), Vector3(33.0, -3.0, -60.0)]
		way.append_array(hole)
		way.append_array(_round_the_corners(map, NavigationServer3D.map_get_path(map, hole[1], DEN_WAYS[way_name], true)))
	# The map cuts across the last step of the stairs into the cowshed: up to the top first, then round.
	for index: int in range(way.size() - 1, -1, -1):
		if absf(way[index].x - 38.2) < 0.7 and absf(way[index].z + 28.8) < 0.5:
			way[index] = Vector3(38.1, 0.0, TOP_OF_STAIRS)
	bot.log_("DEN way %s: %s" % [way_name, Array(way).map(func(at: Vector3) -> Vector3: return at.snapped(Vector3.ONE * 0.1))])
	var seen: Dictionary = {"in": -1.0, "out": -1.0, "he_comes": -1.0, "he_out": -1.0, "caught": -1.0, "gap": -1.0}
	var space: PhysicsDirectSpaceState3D = bot.level().get_world_3d().direct_space_state
	# Nobody could stand upright anywhere from here to a metre on (the ray begins over the next step of a stair).
	var low: Callable = func(at: Vector3) -> bool:
		return [0.0, 0.35, 0.7, 1.05, 1.4, 1.75].any(func(on: float) -> bool:
			var here: Vector3 = at - bot.player().global_basis.z * on
			return not space.intersect_ray(PhysicsRayQueryParameters3D.create(here + Vector3.UP * 0.75, here + Vector3.UP * 1.65, 1)).is_empty())
	var free_for: Array[int] = [99]
	var held_for: Array[int] = [0]
	var out_at: Array[Vector3] = [Vector3.INF]
	var watch: Callable = func() -> bool:
		var me: Player = bot.player()
		if seen["he_comes"] < 0.0 and farmer.is_hunting():
			seen["he_comes"] = clock.call()
			bot.log_("DEN he comes at %.1f s, me %s, crawled %.1f s" % [seen["he_comes"], bot._where(), clock.call() - seen["in"]])
		free_for[0] = 0 if low.call(me.global_position) else free_for[0] + 1
		# Something holds it that the rays do not see: it ducks, as people do.
		held_for[0] = held_for[0] + 1 if Vector2(me.velocity.x, me.velocity.z).length() < 0.4 else maxi(held_for[0] - 1, 0)
		if held_for[0] > 24:
			held_for[0] = 24
			free_for[0] = 0
		var is_low: bool = free_for[0] < 12
		if way_name != "stay" and (is_low or seen["in"] > 0.0):
			bot.key(&"crouch", is_low)
		# The last step of a stair is a jump.
		bot.key(&"jump", way_name != "stay" and not is_low and seen["in"] > 0.0 and Vector2(me.velocity.x, me.velocity.z).length() < 0.6 and Engine.get_physics_frames() % 20 < 5)
		if is_low and seen["in"] < 0.0:
			seen["in"] = clock.call()
		if is_low and seen["out"] > 0.0 and seen["he_out"] < 0.0:
			seen["out"] = -1.0
		if not is_low and seen["in"] > 0.0 and seen["out"] < 0.0:
			seen["out"] = clock.call()
			seen["gap"] = me.global_position.distance_to(farmer.global_position)
			out_at[0] = me.global_position
		if seen["out"] > 0.0 and seen["he_out"] < 0.0 and farmer.global_position.distance_to(out_at[0]) < 1.6:
			seen["he_out"] = clock.call()
		if seen["caught"] < 0.0 and (carry.is_on() or me.is_dead):
			seen["caught"] = clock.call()
		return seen["caught"] > 0.0
	if way_name == "clothes":
		await bot.go([DEN_WAYS["clothes"] + Vector3(-0.6, 0.0, -0.3)], 0.5, true, watch, 2.0)
		for spot: Node in bot.level().find_children("HideUgDenClothes*", "", true, false):
			(spot as HideSpot)._on_interacted(bot.player())
	elif way_name != "stay":
		await bot.go(Array(way).slice(1, 3), 0.25, true, watch, 8.0)
		if seen["caught"] < 0.0:
			await bot.go(Array(way).slice(3), 0.5, true, watch, 8.0)
	var limit: float = clock.call() + (9.0 if way_name in ["truck", "yard", "barn"] else 40.0)
	if way_name in ["west", "bunk"]:
		for spot: Node in bot.level().find_children("HideUgNicheWest*" if way_name == "west" else "HideUgShelterBunk*", "", true, false):
			(spot as HideSpot)._on_interacted(bot.player())
		bot.log_("DEN hides at %.1f s" % clock.call())
	while clock.call() < limit and not watch.call():
		await bot.get_tree().physics_frame
	bot.release_all()
	var end: String = "CAUGHT at %.1f s, %s" % [seen["caught"], "in the crawl" if seen["out"] < 0.0 else "%.1f s after he was out" % (seen["caught"] - seen["out"])] if seen["caught"] > 0.0 else "FREE after %.1f s" % clock.call()
	bot.log_("DEN RESULT %-8s late %.1f: %s | in %.1f out %.1f gap then %.1f | he comes %.1f, is out %.1f | me %s hidden %s, he %s %s" % [way_name, late, end, seen["in"], seen["out"], seen["gap"], seen["he_comes"], seen["he_out"],
		bot._where(), bot.player().hiding.is_hidden(), farmer.global_position.snapped(Vector3.ONE * 0.1), Zorka.State.keys()[farmer.state]])
	# Everybody is free again for the next one.
	if carry.is_on():
		farmer._enter(Zorka.State.PATROL, 0.0)
	await bot.wait(0.5)
	cages.reset()
	farmer.quarry = null
	if bot.player().hiding.is_in_spot():
		bot.player().hiding.spot._apply_leave.rpc(1)
	await bot.wait(3.0)
	bot.player().inventory.drop_all()
	await bot.wait(0.5)


## The first press of the light key in a game: the lamp of the phone, the phone to read, the flashlight. Each comes alone, so that the list of
## the slow frames says which of them the graphics card has not met. Run it with the folders `shader_cache` and `vulkan` of the test's own user
## folder removed: that is a machine which has never run the game.
func first_light() -> void:
	await menu_solo()
	await bot.wait(5.0)
	(bot.story() as RiversideStory).intro.end()
	await bot.wait(2.0)
	var player: Player = bot.player()
	for named: String in ["lamp", "off", "read", "away", "torch", "dark"]:
		bot.log_("FIRST %s" % named)
		match named:
			"lamp", "off":
				player.pocket_light.toggle(PocketLight.Kind.PHONE)
			"read", "away":
				player.pocket_light.read(named == "read")
			_:
				if named == "torch":
					player.inventory.pick_up(await _give("flashlight"))
					await bot.wait(1.0)
					bot.log_("FIRST torch lit")
				player.flashlight.toggle()
		await bot.wait(1.5)


## The moments that used to stand still on a machine which had never run the game are their own file (`first_play.gd`).
func _first_play() -> RefCounted:
	var made: RefCounted = (load("res://tools/qa/first_play.gd") as GDScript).new() as RefCounted
	made.set(&"bot", bot)
	made.set(&"scenarios", self)
	return made


func first_tape() -> void:
	await _first_play().tape()


func first_fridge() -> void:
	await _first_play().fridge()


func first_storm() -> void:
	await _first_play().storm()


func first_ride() -> void:
	await _first_play().ride()
