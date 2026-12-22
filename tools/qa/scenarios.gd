extends RefCounted
## What the QA bot does (not shipped): every public function is a scenario for `run=<name>`.

const R: Dictionary = {}
var bot: Node


# ---- whole chapter --------------------------------------------------------------------------------------

func menu_solo() -> void:
	bot.shot("main_menu")
	await bot.click("MENU_SOLO")


## The chapter from the menu to the farm the way a normal player does it.
func story() -> void:
	await menu_solo()
	await riverside()
	await steppe()


func riverside() -> void:
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory, 60.0, "riverside level")
	await bot.wait(2.0)
	bot.shot("chapter_card")
	await bot.wait(4.5)
	bot.shot("start")
	await bot.mount()
	var ride: RiversideStory = bot.story() as RiversideStory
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
	var inside: Array = _world(RiversideStory.WAY_IN.slice(0, 3))
	await bot.go(inside, 0.9)
	await bot.go(_world([RiversideStory.COUNTER]), 1.6)
	bot.look_at_point(RiversideKit.to_world(RiversideStory.CASHIER_AT) + Vector3.UP * 1.5)
	await bot.wait(0.5)
	bot.shot("counter")
	bot.log_("counter prompt: %s" % bot._prompt())
	await bot.tap(&"interact")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.INSIDE, 60.0, "INSIDE (he is in the toilet)")
	bot.look_at_point(ride.friend.global_position + Vector3.UP * 1.2)
	await bot.wait(1.0)
	bot.shot("hall_wait")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CHECK, 60.0, "CHECK (he ran out)")
	await bot.go(_world(RiversideStory.WAY_IN.slice(3)), 0.6)
	bot.look_at_point(RiversideKit.to_world(Vector3(1571.2, 11.0, -107.4)))
	await bot.wait(0.6)
	bot.shot("toilet")
	await bot.wait_for(func() -> bool: return ride.phase >= RiversideStory.Phase.LEAVE, 45.0, "LEAVE")
	await _back_out()
	await bot.mount()
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TO_BRIDGE, 20.0, "TO_BRIDGE")
	await _over_the_bridge(ride)
	_shots_while(ride, RiversideStory.Phase.TO_SKIP, 8.0, "to_skip")
	await bot.go(_world(RiversideStory.ROUTE_ROAD.slice(1)), 2.5, false, func() -> bool: return ride.phase == RiversideStory.Phase.SKIP)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 30.0, "steppe level")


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
func _over_the_bridge(ride: RiversideStory) -> void:
	await bot.go(_world(RiversideStory.ROUTE_BACK), 2.5, false, func() -> bool: return bot.player().vehicle == null)
	bot.log_("at the bridge, pushing: %s" % bot.player().is_pushing())
	await bot.go(_world(RiversideStory.ROUTE_BACK.slice(4)), 2.0)
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.CROSSING, 40.0, "CROSSING")
	bot.look_at_point(ride.friend.global_position + Vector3.UP)
	await bot.wait(0.3)
	bot.shot("bridge_start")
	_shots_while(ride, RiversideStory.Phase.CROSSING, 12.0, "bridge")
	# With a bike in hand he has to come at the gap between the blocks straight.
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(0, 1)), 0.3)
	bot.log_("at the gap, pushing: %s" % bot.player().is_pushing())
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(1, 2)), 0.6)
	await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2)), 1.5)
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	var collapse: BridgeCollapse = bot.level().get(&"collapse")
	await bot.wait_for(func() -> bool: return collapse.is_way_back_gone, 40.0, "the way back falls")
	for i: int in 5:
		await bot.wait(0.6)
		bot.shot("bridge_falls")
	await bot.wait_for(func() -> bool: return ride.phase == RiversideStory.Phase.TO_SKIP, 60.0, "TO_SKIP")
	bot.log_("pushing after the bridge: %s" % bot.player().is_pushing())
	if bot.player().is_pushing():
		await bot.tap_key(_key_of(&"push_bike"))
	await bot.mount()


## Only the bridge: the station is skipped.
func bridge() -> void:
	await menu_solo()
	await bot.wait(5.0)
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
	await _over_the_bridge(ride)
	bot.log_("bike under him: %s, phase %s" % [bot.player().vehicle != null, RiversideStory.Phase.keys()[ride.phase]])


## The gap between the blocks on the bridge from several sides, on foot and with the bike in hand: what stops him?
func gap() -> void:
	await menu_solo()
	await bot.wait(4.0)
	bot.level().call(&"cut_to_far")
	await bot.wait(4.0)
	bot.story().set_physics_process(false)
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


## The steppe up to the end of Arman's tape, with his camcorder in view and every frame of the tape saved.
func arman_tape() -> void:
	_stop_after_tape = true
	await steppe_only()


var _stop_after_tape: bool = false


func _shoot_friend(s: SteppeStory, name_: String) -> void:
	bot.look_at_point(s.friend.global_position + Vector3.UP * 1.3)
	await bot.wait(0.25)
	bot.shot(name_)


## Every frame of his tape as a PNG in the output folder.
func _save_footage(s: SteppeStory) -> void:
	for part: int in ArmanFootage.Part.size():
		for index: int in s.footage.counts()[part]:
			var picture: Image = s.footage.image(part, index)
			if picture != null:
				picture.save_png("%s/footage_%d_%02d.png" % [bot.out, part, index])
	bot.log_("footage counts %s" % [s.footage.counts()])


func steppe() -> void:
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	var s: SteppeStory = bot.story() as SteppeStory
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	await bot.wait(1.0)
	bot.log_("seated: %s" % [bot.player().vehicle != null])
	bot.shot("steppe_start")
	_shots_while(s, SteppeStory.Phase.RIDE, 8.0, "steppe_ride")
	await bot.go([Vector3(40, 7, -2.3), Vector3(80, 7, -2.3)], 2.5)
	await _shoot_friend(s, "arman_rides_filming")
	await bot.go([Vector3(120, 7, -2.3), Vector3(144, 7, -2.3)], 2.5)
	await bot.wait_for(func() -> bool: return s.phase >= SteppeStory.Phase.STOP, 60.0, "STOP")
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.LEAVES, 30.0, "LEAVES")
	bot.log_("after the stop: riding=%s pushing=%s" % [bot.player().vehicle != null, bot.player().is_pushing()])
	for i: int in 4:
		bot.look_at_point(s.friend.global_position + Vector3.UP)
		await bot.wait(0.2)
		bot.shot("he_leaves")
		await bot.wait(6.0)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.WAIT, 120.0, "WAIT")
	# He calls: down to him, until it comes.
	await bot.go(_m(["marker_slide_down_04", "marker_slide_bottom_04", "marker_friend_path_01", "marker_friend_path_02", "marker_friend_path_03"]),
		1.5, true, func() -> bool: return s.phase == SteppeStory.Phase.SCREAM)
	await _shoot_friend(s, "arman_at_tree_filming")
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.SCREAM, 60.0, "SCREAM")
	while s.taking.is_running:
		bot.look_at_point(s.friend.global_position + Vector3.UP * 0.6)
		bot.shot("taking_%04.1f" % s.taking.clock)
		await bot.wait(0.9)
	bot.look_at_point(s.clues.camera_at)
	await bot.wait(0.3)
	bot.shot("camcorder_in_grass")
	bot.look_at_point(bot.marker("marker_bikes_parked") + Vector3.UP)
	await bot.wait(3.6)
	bot.shot("bikes_after")
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.SEARCH, 30.0, "SEARCH")
	await to_the_tree(s)
	await from_the_tape(s)


func to_the_tree(s: SteppeStory) -> void:
	await bot.go(_m(["marker_friend_path_03", "trigger_camlock_01"]), 1.5, true)
	bot.look_at_point(bot.marker("event_tree_camcorder"))
	await bot.wait(0.3)
	bot.shot("tree")
	await take_camera(s)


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


func from_the_tape(s: SteppeStory) -> void:
	_save_footage(s)
	for i: int in 9:
		if _stop_after_tape and StressDirector.current != null:
			# The lab looks at the tape, not at the fear of it (a heart attack would restart the level).
			bot.log_("stress %.0f" % StressDirector.current.value_of(1))
			StressDirector.current.relieve(1, 100.0)
		await bot.wait(3.0)
		bot.shot("tape_%d" % i)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.AFTER, 60.0, "AFTER (tape over)")
	if _stop_after_tape:
		bot.look_at_point(s.clues.camera_at)
		await bot.wait(0.5)
		bot.shot("camcorder_item")
		bot.log_("camcorder item dormant=%s" % [s.clues.item.dormant])
		return
	await bot.wait(0.8)
	bot.look_at_point(s.cow.global_position + Vector3.UP * 1.5)
	await bot.wait(1.0)
	bot.shot("watch_01")
	await bot.wait(1.5)
	bot.player().rotate_y(PI)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.WALK, 20.0, "WALK")
	await bot.go(_m(["trigger_camlock_01", "marker_friend_path_03", "marker_friend_path_02", "marker_friend_path_01", "marker_slide_bottom_04", "marker_climb_up_04"]), 1.5, true)
	await bot.go([Vector3(153, 7, -2.6)], 2.0, true)
	bot.look_at_point(bot.marker("marker_bikes_parked"))
	await bot.wait(0.3)
	bot.shot("bikes_whole")
	bot.look_at_point(bot.marker("marker_cow_silhouette") + Vector3.UP * 1.5)
	await bot.wait(0.3)
	bot.shot("silhouette")
	await onwards(s)


func onwards(s: SteppeStory) -> void:
	await bot.go([Vector3(185, 7, -3), Vector3(220, 7.1, -4)], 2.0, true)
	bot.look_at_point((s.cow.global_position if s.cow.visible else bot.marker("marker_cow_watch_02")) + Vector3.UP * 1.5)
	await bot.wait(1.2)
	bot.shot("watch_02")
	bot.player().rotate_y(PI)
	await bot.wait(1.0)
	await bot.go([Vector3(255, 7, -4), Vector3(286, 6.7, -4)], 2.0, true)
	bot.look_at_point((s.cow.global_position if s.cow.visible else bot.marker("marker_cow_watch_03")) + Vector3.UP * 1.5)
	await bot.wait(1.2)
	bot.shot("watch_03")
	bot.look_at_point(bot.marker("marker_herd_transform") + Vector3.UP)
	await bot.wait(1.0)
	bot.shot("herd")
	await bot.go([Vector3(295.5, 6.7, -3.0)] + _m(["path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04", "trigger_field_enter"]), 1.5, true)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.FIELD, 10.0, "FIELD")
	bot.shot("field_enter")
	await bot.go(_m(["path_field_guide_01", "path_field_guide_02", "path_field_guide_03", "path_field_guide_04"]), 1.5, true)
	bot.shot("in_corn")
	await bot.go(_m(["path_field_guide_05", "path_field_guide_06", "marker_field_to_farm"]), 1.5, true)
	bot.shot("farm_edge")
	await bot.wait_for(func() -> bool: return bot.story() != s, 40.0, "the farm level")
	await bot.wait(8.0)
	bot.shot("farm")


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


# ---- the careless player ----------------------------------------------------------------------------------

## Continue from a saved checkpoint (save=<file>) and see whether the story goes on from there.
func continue_from() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	DirAccess.copy_absolute(bot.save_from, ProjectSettings.globalize_path(SaveData.PATH))
	await bot.click("MENU_CONTINUE")
	for i: int in 12:
		await bot.wait(1.5 if i < 6 else 5.0)
		var s: SteppeStory = bot.story() as SteppeStory
		var wrecked: int = s._bikes().filter(func(b: Vehicle) -> bool: return b.is_wrecked).size()
		bot.log_("phase %s player %s riding=%s friend %s visible=%s moving=%s wrecked bikes=%d clues=%s" % [
			SteppeStory.Phase.keys()[s.phase], bot._where(), bot.player().vehicle != null, s.friend.global_position.snapped(Vector3.ONE),
			s.friend.visible, s.friend.is_moving, wrecked, s.clues.shown])
		if i in [3, 11]:
			bot.shot("continued")


func _jump_to_steppe() -> SteppeStory:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	return bot.story() as SteppeStory


## Does not stop with the friend: rides on past him, over the herd and into the corn, before anything has happened.
func ride_past() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	await bot.go([Vector3(80, 7, -2.3), Vector3(150, 7, -4.5), Vector3(220, 7, -4), Vector3(290, 6.7, -4)], 2.5)
	bot.log_("rode ahead to %s: phase %s, friend %s" % [bot._where(), SteppeStory.Phase.keys()[s.phase], s.friend.global_position])
	await bot.go([Vector3(312, 6.2, -4.3), Vector3(322, 6.0, -4.6)], 2.0)
	bot.log_("among the herd in phase %s at %s" % [SteppeStory.Phase.keys()[s.phase], bot._where()])
	bot.look_at_point(bot.marker("marker_herd_transform") + Vector3.UP)
	await bot.wait(0.4)
	bot.shot("in_the_herd_early")
	for i: int in 3:
		await bot.wait(10.0)
		bot.log_("waiting: phase %s, friend %s moving=%s heard=%s" % [SteppeStory.Phase.keys()[s.phase], s.friend.global_position.snapped(Vector3.ONE), s.friend.is_moving, s.narrator.heard])


## Runs to the tree while he is still walking, and looks for the camera before the scream.
func run_ahead() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	await bot.go([Vector3(80, 7, -2.3), Vector3(144, 7, -2.3)], 2.5)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.STOP, 30.0, "STOP")
	await bot.tap(&"interact")
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.LEAVES, 30.0, "LEAVES")
	bot.log_("got off by hand: pushing=%s" % bot.player().is_pushing())
	await bot.go(_m(["marker_slide_down_04", "marker_slide_bottom_04", "marker_friend_path_01", "marker_friend_path_02", "marker_friend_path_03", "marker_tree_evidence"]), 1.5, true)
	bot.log_("at the tree in phase %s" % SteppeStory.Phase.keys()[s.phase])
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.SCREAM, 90.0, "SCREAM")
	var at: Vector3 = s.clues.camera_at
	await bot.go([at], 1.2)
	bot.look_at_point(at)
	await bot.wait(0.4)
	bot.log_("in SCREAM the prompt is %s; pressing E" % bot._prompt())
	await bot.tap(&"interact")
	await bot.wait(0.3)
	bot.log_("after E: phase %s" % SteppeStory.Phase.keys()[s.phase])
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.SEARCH, 30.0, "SEARCH")
	bot.log_("took the camera: %s" % await take_camera(s))


## Gets caught by the cow behind, then by the herd, then goes on to the farm.
func deaths() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.5)
	s.set(&"_retry_at", bot.marker("marker_bikes_parked"))
	bot.teleport(bot.marker("marker_bikes_parked") + Vector3.UP * 0.5)
	s.enter_walk_for_test()
	await bot.wait(1.0)
	await _die(s, [Vector3(110, 7, -4), Vector3(84, 7.2, -4.6)], "behind")
	await _die(s, [Vector3(220, 7, -4), Vector3(290, 6.7, -4), Vector3(311, 6.2, -4.3), Vector3(318, 6.1, -4.4)], "herd")
	await onwards(s)


func _die(s: SteppeStory, way: Array, name_: String) -> void:
	await bot.go(way, 2.0, true, func() -> bool: return bool(s.get(&"_charging")))
	bot.log_("%s: charging=%s at %s cow %s" % [name_, s.get(&"_charging"), bot._where(), s.cow.global_position.snapped(Vector3.ONE * 0.1)])
	for i: int in 8:
		bot.shot("death_" + name_)
		await bot.wait(1.3)
	await bot.wait_for(func() -> bool: return not bot.player().is_dead and bot.player().global_position.distance_to(bot.marker("marker_bikes_parked")) < 6.0, 30.0, "back on the feet")
	await bot.wait(3.0)
	var hidden: int = s.herd.filter(func(c: HerdCow) -> bool: return not c.visible).size()
	bot.log_("%s: retry at %s dead=%s locked=%s cow visible=%s at %s, hidden herd cows %d, phase %s, team deaths %d, nodes %d" % [
		name_, bot._where(), bot.player().is_dead, bot.player().input_locked, s.cow.visible, s.cow.global_position.snapped(Vector3.ONE), hidden,
		SteppeStory.Phase.keys()[s.phase], ChapterDirector.current.deaths, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	bot.shot("retry_" + name_)


## Can the cow of the watch points be seen at all? One picture with her, one without, from where the team stands.
func cow_seen() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.3)
	s.set_physics_process(false)
	for item: Array in [["marker_cow_watch_01", "marker_tree_evidence"], ["marker_cow_watch_02", "trigger_camlock_02"], ["marker_cow_watch_03", "trigger_camlock_03"], ["marker_cow_watch_04", "trigger_camlock_04"], ["marker_cow_silhouette", "marker_bikes_parked"]]:
		var from: Vector3 = bot.marker(item[1])
		var at: Vector3 = bot.marker(item[0])
		bot.teleport(from + Vector3.UP * 0.5)
		await bot.wait(0.8)
		s._show_cow(at, from)
		bot.look_at_point(at + Vector3.UP * 1.2)
		await bot.wait(0.5)
		var with: Image = _world_image()
		bot.shot("with_" + item[0])
		s._hide_cow()
		await bot.frames_(4)
		var without: Image = _world_image()
		await bot.frames_(4)
		var control: Array = _difference(without, _world_image())
		bot.log_("control, nothing changed: %d px, strongest %.3f" % control)
		var changed: int = 0
		var strongest: float = 0.0
		for y: int in range(120, 240):
			for x: int in range(240, 400):
				var d: float = absf(with.get_pixel(x, y).get_luminance() - without.get_pixel(x, y).get_luminance())
				strongest = maxf(strongest, d)
				if d > 0.02:
					changed += 1
		var eye: Vector3 = (bot.player().get_node(^"%Camera") as Camera3D).global_position
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, at + Vector3.UP * 1.4, 1)
		var hit: Dictionary = (bot.level() as Node3D).get_world_3d().direct_space_state.intersect_ray(query)
		bot.log_("%s from %s: %.0f m; pixels that change by >2%%: %d, strongest %.3f; view blocked by %s" % [
			item[0], item[1], from.distance_to(at), changed, strongest, (hit["collider"] as Node).get_parent().name if not hit.is_empty() else "nothing"])


func _world_image() -> Image:
	return (bot.main.get_node(^"Screen/SubViewport") as SubViewport).get_texture().get_image()


func _difference(a: Image, b: Image) -> Array:
	var changed: int = 0
	var strongest: float = 0.0
	for y: int in range(120, 240):
		for x: int in range(240, 400):
			var d: float = absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance())
			strongest = maxf(strongest, d)
			if d > 0.02:
				changed += 1
	return [changed, strongest]


## After a death and the retry: what hangs in front of the camera, the stale line, the torch; then the herd: does she
## reach a player who stands still among them, and does the corn still end the walk while she is charging?
func after_death() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.5)
	bot.log_("torch before: %s" % (bot.player().get_node(^"%Flashlight") as Light3D).visible)
	s.set(&"_retry_at", bot.marker("marker_bikes_parked"))
	bot.teleport(Vector3(95, 7.2, -4.0))
	s.enter_walk_for_test()
	await bot.go([Vector3(84, 7.2, -4.6)], 2.0, true, func() -> bool: return bool(s.get(&"_charging")))
	await bot.wait_for(func() -> bool: return bot.player().is_dead, 30.0, "dead")
	await bot.wait_for(func() -> bool: return not bot.player().is_dead, 30.0, "alive")
	for i: int in 5:
		await bot.wait(1.0)
		bot.shot("after_retry_%d" % i)
		_near_the_eyes()
	var label: Label = (bot.main.get_node(^"%Hud") as Node).get(&"_prompt") as Label
	bot.log_("torch after: %s; prompt label: '%s' visible=%s" % [(bot.player().get_node(^"%Flashlight") as Light3D).visible, label.text, label.is_visible_in_tree()])
	bot.teleport(Vector3(300, 6.8, -4.3))
	await bot.go([Vector3(311, 6.2, -4.3)], 1.0, false, func() -> bool: return bool(s.get(&"_charging")))
	for i: int in 10:
		await bot.wait(2.0)
		var touching: PackedStringArray = []
		for c: int in s.cow.get_slide_collision_count():
			touching.append(str((s.cow.get_slide_collision(c).get_collider() as Node).name))
		bot.log_("she touches: %s" % [touching])
		bot.log_("herd: charging=%s cow %s player %s apart %.1f" % [s.get(&"_charging"), s.cow.global_position.snapped(Vector3.ONE * 0.1), bot._where(), s.cow.global_position.distance_to(bot.player().global_position)])
	bot.shot("herd_stand_still")
	if bool(s.get(&"_charging")):
		bot.log_("walks off to the corn while she is charging")
		await bot.go([Vector3(296, 6.7, -3.0)] + _m(["path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04", "trigger_field_enter"]), 1.5, true)
		await bot.wait(3.0)
		bot.log_("at the corn: phase %s charging=%s cow %s player %s dead=%s" % [SteppeStory.Phase.keys()[s.phase], s.get(&"_charging"), s.cow.global_position.snapped(Vector3.ONE * 0.1), bot._where(), bot.player().is_dead])


func _near_the_eyes() -> void:
	var camera: Camera3D = bot.player().get_node(^"%Camera") as Camera3D
	var found: PackedStringArray = []
	for node: Node in bot.main.find_children("*", "VisualInstance3D", true, false):
		var mesh: GeometryInstance3D = node as GeometryInstance3D
		if mesh == null or not mesh.is_visible_in_tree():
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		if box.size.length() < 3.0 and box.get_center().distance_to(camera.global_position) < 1.6:
			found.append("%s (%.2f m, size %.2f)" % [bot.main.get_path_to(mesh), box.get_center().distance_to(camera.global_position), box.size.length()])
	bot.log_("near the eyes: " + "; ".join(found))


# ---- two processes (host and client) ---------------------------------------------------------------------

const BOARD: String = "/../net_board.json"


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
			_post({"phase": bot._phase_seen, "done": false})
		await bot.wait(2.0 - fmod(Time.get_unix_time_from_system(), 2.0) + 0.01)


func _phase_now() -> String:
	return str(_read_board().get("phase", "")) if bot.role == "join" else str(bot._phase_seen)


func _until(phase: String, seconds: float) -> bool:
	return await bot.wait_for(func() -> bool: return _phase_now() == phase, seconds, "shared phase " + phase)


func _lobby() -> void:
	if bot.role == "host":
		_write_pack_board({})
		await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2 and Net.registry.can_start(), 60.0, "client ready")
		bot.shot("lobby")
		bot.log_("start: %s" % Net.start_game())
	else:
		await bot.wait_for(func() -> bool: return Net.registry.entries.has(bot.multiplayer.get_unique_id()), 40.0, "listed")
		bot.shot("lobby")
		Net.set_ready(true)
	for menu: Node in bot.main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	_report_states()


## Two players: the start, the vote, the cut to the night, then the steppe to the farm. arg role=host|join.
func net() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await bot.wait(7.0 if bot.role == "host" else 9.0)
	bot.shot("start")
	await bot.mount()
	await _until("R:RIDE", 60.0)
	var aside: Vector3 = Vector3(0.9 if bot.role == "join" else -0.6, 0.0, 0.0)
	var way: Array = Array(RiversideKit.ROUTE).map(func(p: Vector3) -> Vector3: return p + aside)
	var l: Node = bot.level()
	await bot.go(way, 3.0, false, func() -> bool: return (l.get(&"vote") as TeamVote).is_open or bool(l.get(&"is_night")))
	await bot.wait(0.6)
	bot.shot("vote")
	bot.log_("vote open=%s" % (l.get(&"vote") as TeamVote).is_open)
	await bot.tap_key(KEY_Y)
	await bot.wait_for(func() -> bool: return bool(l.get(&"is_night")), 20.0, "night")
	await bot.wait(6.0)
	bot.shot("far_start")
	if bot.role == "host":
		bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe on both")
	await net_steppe()


func net_steppe() -> void:
	var side: float = -3.4 if bot.role == "host" else -1.3
	var s: SteppeStory = bot.story() as SteppeStory
	await _until("S:RIDE", 30.0)
	await bot.wait(1.5)
	bot.log_("seated=%s" % (bot.player().vehicle != null))
	bot.shot("steppe_start")
	await bot.go([Vector3(40, 7, side), Vector3(80, 7, side), Vector3(120, 7, side), Vector3(143 if bot.role == "host" else 139, 7, side)], 2.5)
	await _until("S:LEAVES", 60.0)
	await bot.wait(5.0)
	bot.look_at_point(s.friend.global_position + Vector3.UP)
	await bot.wait(0.3)
	bot.shot("he_leaves")
	await _until("S:WAIT", 120.0)
	await bot.wait(1.0)
	bot.log_("friend visible=%s" % s.friend.visible)
	await _until("S:SCREAM", 60.0)
	await bot.wait(4.5)
	bot.look_at_point(bot.marker("marker_bikes_cow_attack") + Vector3.UP)
	await bot.wait(0.2)
	bot.shot("cow_at_bikes")
	await _until("S:SEARCH", 30.0)
	if bot.player().is_pushing():
		bot.log_("still holds a bike after the attack; lets go")
		await bot.tap_key(_key_of(&"push_bike"))
	await bot.go(_m(["marker_slide_down_04" if bot.role == "host" else "marker_slide_down_02", "marker_slide_bottom_04", "marker_friend_path_01", "marker_friend_path_02", "marker_friend_path_03", "trigger_camlock_01"]), 2.0, true)
	# The client takes the camera.
	if bot.role == "join":
		var at: Vector3 = s.clues.camera_at
		await bot.go([at], 1.2)
		for attempt: int in 8:
			bot.look_at_point(at)
			await bot.wait(0.2)
			if bot._prompt() == RoadClues.PROMPT:
				await bot.tap(&"interact")
				break
	await _until("S:TAPE", 40.0)
	await bot.wait(4.0)
	bot.shot("tape")
	await _until("S:AFTER", 40.0)
	bot.look_at_point(bot.marker("marker_cow_watch_01") + Vector3.UP)
	await bot.wait(2.5)
	bot.player().rotate_y(PI)
	await _until("S:WALK", 40.0)
	await bot.go(_m(["trigger_camlock_01", "marker_friend_path_03", "marker_friend_path_02", "marker_friend_path_01", "marker_slide_bottom_04", "marker_climb_up_04"]), 1.8, true)
	await bot.go([Vector3(153, 7, side)], 2.0, true)
	if bot.until == "death":
		await net_death(s)
		return
	await bot.go([Vector3(220, 7.1, side - 1.0), Vector3(286, 6.7, side - 1.0), Vector3(295.5, 6.7, -3.0)] + _m(["path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04", "path_field_guide_01", "path_field_guide_02", "path_field_guide_03", "path_field_guide_04", "path_field_guide_05", "path_field_guide_06", "marker_field_to_farm"]), 2.0, true)
	await bot.wait_for(func() -> bool: return bot.level() != null and bot.level().scene_file_path.contains("farmstead"), 60.0, "farm on both")
	await bot.wait(6.0)
	bot.shot("farm")


## The client walks to the cow behind; the host looks on. Then both go there together.
func net_death(s: SteppeStory) -> void:
	if bot.role == "join":
		await bot.go([Vector3(110, 7, -3), Vector3(84, 7, -4.6)], 1.5, true)
	for i: int in 12:
		await bot.wait(1.3)
		bot.shot("net_death")
	bot.log_("after the first death: me dead=%s at %s" % [bot.player().is_dead, bot._where()])
	await bot.go([Vector3(112, 7, -3.4 if bot.role == "host" else -1.6)], 1.5, true)
	await bot.wait(4.0)
	await bot.go([Vector3(82, 7, -4.4 if bot.role == "host" else -2.6)], 1.5, true)
	for i: int in 24:
		await bot.wait(1.0)
	bot.shot("net_death_both")
	bot.log_("after the second death: me dead=%s at %s" % [bot.player().is_dead, bot._where()])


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
const VIEWS_STEPPE: Array = [["start", Vector3(2, 6.9, -2.3), Vector3(60, 7, -2.3)], ["bikes", Vector3(149, 6.9, -3), Vector3(179, 10, 84)], ["tree to road", Vector3(179, 9.8, 82), Vector3(150, 7, -2)], ["road to herd", Vector3(290, 6.9, -4), Vector3(322, 7, -4)], ["corn in", Vector3(293, 0.9, 38), Vector3(298, 1.5, 62)], ["in the corn", Vector3(305.7, 0.2, 96), Vector3(308, 2, 130)], ["corn back", Vector3(307, 3.8, 160), Vector3(293, 2, 40)]]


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
	await bot.tap(&"flashlight")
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
	await bot.tap(&"flashlight")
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
	await bot.go([Vector3(40, 7, -2.3), Vector3(80, 7, -2.3), Vector3(120, 7, -2.3), Vector3(144, 7, -2.3)], 2.5)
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
		bot.level().call(&"cut_to_far")
	await bot.wait_for(func() -> bool: return bool(bot.level().get(&"is_night")), 20.0, "night")
	await bot.wait(5.0)
	var ride: RiversideStory = bot.story() as RiversideStory
	if bot.role == "host":
		for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			for peer: int in (node as Vehicle).occupants:
				if peer != 0:
					(node as Vehicle).release_rider(peer)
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
		bot.log_("waited on the edge: way back gone %s, at %s" % [collapse.is_way_back_gone, RiversideKit.to_model(bot.player().global_position)])
		await bot.go(_world(RiversideStory.ROUTE_OVER.slice(6, 10)), 1.5)
	else:
		await bot.go(_world(RiversideStory.ROUTE_OVER.slice(2, 10)), 1.5)
		bot.log_("host is over: way back gone %s" % collapse.is_way_back_gone)
	bot.look_at_point(RiversideKit.to_world(Vector3(1503.8, 9.5, -7.0)))
	await bot.wait_for(func() -> bool: return collapse.is_way_back_gone, 70.0, "the way back falls")
	await bot.wait(4.0)
	bot.shot("net_bridge")
	var shown: int = collapse.pieces().filter(func(piece: Node3D) -> bool: return piece.visible).size()
	var near: int = 0
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		near += 1 if RiversideKit.to_model((node as Node3D).global_position).z > 10.0 else 0
	bot.log_("BRIDGE %s: gone %s, pieces still shown %d of %d, bikes on this side %d" % [bot.role, collapse.is_way_back_gone, shown, collapse.pieces().size(), near])
	await bot.wait(4.0)


## Two players straight into the steppe: who may take the camera, and both killed by the cow behind.
func net_jump() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside")
	await bot.wait(2.0)
	if bot.role == "host":
		bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe")
	await _until("S:RIDE", 30.0)
	await bot.wait(2.0)
	var s: SteppeStory = bot.story() as SteppeStory
	if bot.role == "host":
		for v: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			for peer: int in (v as Vehicle).occupants:
				if peer != 0:
					(v as Vehicle).release_rider(peer)
	await bot.wait(1.0)
	bot.teleport(Vector3(112, 7, -3.4 if bot.role == "host" else -1.6))
	await bot.wait(1.0)
	if bot.role == "host":
		s.set(&"_retry_at", bot.marker("marker_bikes_parked"))
		s.enter_walk_for_test()
	await _until("S:WALK", 20.0)
	await bot.wait(1.0)
	if bot.role == "join":
		await bot.go([Vector3(84, 7, -4.6)], 1.5, true, func() -> bool: return bot.player().is_dead)
	for i: int in 16:
		await bot.wait(1.0)
		bot.shot("solo_death")
		_dead_line(s)
	# Both at once: the second arrives while the first is being killed.
	await bot.go([Vector3(95, 7, -3.4 if bot.role == "host" else -1.6)], 1.5, true)
	await bot.wait(3.0)
	if bot.role == "host":
		await bot.wait(2.2)
	await bot.go([Vector3(82, 7, -4.4 if bot.role == "host" else -2.6)], 1.5, true, func() -> bool: return bot.player().is_dead)
	for i: int in 22:
		await bot.wait(1.0)
		bot.shot("both_death")
		_dead_line(s)


func _dead_line(s: SteppeStory) -> void:
	bot.log_("DEATH me dead=%s locked=%s at %s charging=%s cow %s visible=%s" % [bot.player().is_dead, bot.player().input_locked, bot._where(), s.get(&"_charging"), s.cow.global_position.snapped(Vector3.ONE * 0.1), s.cow.visible])


## The natural way to the herd, along the road, then on into the corn and to the farm while she "charges".
func herd_lock() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.5)
	s.set(&"_retry_at", bot.marker("marker_bikes_parked"))
	bot.teleport(Vector3(290, 6.9, float(bot.until) if bot.until != "" else -4.3))
	s.enter_walk_for_test()
	await bot.go([Vector3(311, 6.2, -4.3)], 1.0, false, func() -> bool: return bool(s.get(&"_charging")))
	for i: int in 8:
		await bot.wait(2.0)
		var touching: PackedStringArray = []
		for c: int in s.cow.get_slide_collision_count():
			var hit: Node = s.cow.get_slide_collision(c).get_collider() as Node
			touching.append("%s of %s" % [hit.name, hit.get_parent().name])
		bot.log_("charging=%s cow %s player %s dead=%s; she touches %s" % [s.get(&"_charging"), s.cow.global_position.snapped(Vector3.ONE * 0.1), bot._where(), bot.player().is_dead, touching])
	await bot.go([Vector3(296, 6.7, -3.0)] + _m(["path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04", "path_field_guide_01", "path_field_guide_02", "path_field_guide_03", "path_field_guide_04", "path_field_guide_05", "path_field_guide_06", "marker_field_to_farm"]), 1.5, true)
	await bot.wait(6.0)
	bot.log_("walked to the farm mark: phase %s charging=%s cow %s player %s level %s" % [SteppeStory.Phase.keys()[s.phase] if is_instance_valid(s) else "-", s.get(&"_charging") if is_instance_valid(s) else "-", s.cow.global_position.snapped(Vector3.ONE * 0.1) if is_instance_valid(s) else "-", bot._where(), bot.level().scene_file_path.get_file()])
	bot.shot("herd_lock_farm")


## From where can the camera behind the tree be picked up?
func camera_angles() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	bot.player().vehicle.release_rider(1)
	await bot.wait(0.5)
	s.set_physics_process(false)
	s.clues.show_clues()
	var at: Vector3 = s.clues.camera_at
	var ray: RayCast3D = bot.player().get_node(^"%Interactor") as RayCast3D
	bot.log_("camera at %s" % at)
	for far: float in [0.8, 1.2, 1.6]:
		for i: int in 8:
			bot.teleport(at + Vector3(sin(TAU * i / 8.0), 0.0, cos(TAU * i / 8.0)) * far + Vector3.UP * 1.0)
			await bot.wait(1.0)
			bot.look_at_point(at)
			await bot.wait(0.3)
			var hit: Object = ray.get_collider() if ray != null else null
			bot.log_("ANGLE %.1f m dir %d: player %s prompt %s ray hits %s" % [far, i * 45, bot._where(), bot._prompt(), (hit as Node).name if hit != null else "-"])
			if far == 1.2 and i % 2 == 0:
				bot.shot("angle_%d" % (i * 45))


## The client picks the camera up (host standing beside it), then both watch; what does each side show?
func net_tape() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside")
	await bot.wait(2.0)
	if bot.role == "host":
		bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe")
	await _until("S:RIDE", 30.0)
	await bot.wait(2.0)
	var s: SteppeStory = bot.story() as SteppeStory
	if bot.role == "host":
		for v: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			for peer: int in (v as Vehicle).occupants:
				if peer != 0:
					(v as Vehicle).release_rider(peer)
	await bot.wait(1.0)
	var at: Vector3 = s.clues.camera_at
	bot.teleport(at + Vector3(1.4 if bot.role == "host" else -0.2, 1.0, 0.2 if bot.role == "host" else -0.8))
	await bot.wait(1.0)
	if bot.role == "host":
		s.clues.show_clues()
		s.call(&"_enter", SteppeStory.Phase.SEARCH)
	await _until("S:SEARCH", 10.0)
	await bot.wait(0.5)
	if bot.role == "join":
		for i: int in 6:
			bot.look_at_point(at)
			await bot.wait(0.4)
			bot.log_("client at %s prompt %s shared phase %s locked=%s" % [bot._where(), bot._prompt(), _phase_now(), bot.player().input_locked])
			if bot._prompt() == RoadClues.PROMPT:
				await bot.tap(&"interact")
			await bot.wait(0.6)
			if _phase_now() != "S:SEARCH":
				break
	await _until("S:TAPE", 15.0)
	for i: int in 12:
		await bot.wait(1.0)
		bot.log_("TAPE phase %s cutscene=%s fov camera %s" % [_phase_now(), CutscenePlayer.is_any_running(), bot.get_viewport().get_camera_3d()])
		if i % 3 == 0:
			bot.shot("net_tape")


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
	await bot.wait(5.0 if bot.role == "host" else 7.0)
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
	await bot.tap(&"flashlight")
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


## After the cow has wrecked the bikes: does a bike stay in the player's hands?
func wrecked_push() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	await bot.go([Vector3(40, 7, -2.3), Vector3(80, 7, -2.3), Vector3(120, 7, -2.3), Vector3(146, 7, -2.3)], 2.5)
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.SEARCH, 120.0, "SEARCH")
	await bot.wait(1.0)
	bot.log_("after the attack: pushing=%s" % bot.player().is_pushing())
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		bot.log_("bike %s wrecked=%s at %s" % [node.name, (node as Vehicle).is_wrecked, (node as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	bot.shot("wrecked_in_hands")
	await bot.go([Vector3(140, 7, -2.3)], 1.0)
	bot.log_("walked on: pushing=%s at %s" % [bot.player().is_pushing(), bot._where()])
	bot.shot("wrecked_pushed")


## Two players at the tree: both must see the same scene (TreeTaking), and what is left of it.
func net_take() -> void:
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside")
	await bot.wait(2.0)
	if bot.role == "host":
		bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe")
	await _until("S:RIDE", 30.0)
	await bot.wait(1.5)
	var s: SteppeStory = bot.story() as SteppeStory
	if bot.role == "host":
		for v: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
			for peer: int in (v as Vehicle).occupants:
				if peer != 0:
					(v as Vehicle).release_rider(peer)
		s.friend.halt()
		s.friend.dismount(Transform3D(Basis.IDENTITY, bot.marker("marker_bikes_parked")))
	await bot.wait(1.0)
	bot.teleport(Vector3(171.0 if bot.role == "host" else 173.0, 9.5, 66.0))
	if bot.role == "host":
		s.friend.place(s.taking.spot, 0.0)
		s.taking.set_lamp(true)
		s.call(&"_at_the_tree")
	await bot.wait_for(func() -> bool: return s.taking.is_running, 60.0, "the scene")
	while s.taking.is_running:
		bot.look_at_point(s.friend.global_position + Vector3.UP * 0.6)
		bot.log_("TAKE %.1f friend %s visible=%s clip=%s" % [s.taking.clock, s.friend.global_position.snapped(Vector3.ONE * 0.1), s.friend.visible, s.friend.body.current_clip()])
		bot.shot("take_%04.1f" % s.taking.clock)
		await bot.wait(1.5)
	await bot.wait(7.0)
	bot.log_("AFTER friend visible=%s arm=%s clues=%s cow=%s wrecked=%d objective=%s" % [s.friend.visible,
		(s.taking.stage.get_node(^"TornArm") as Node3D).visible, s.clues.shown, s.cow.visible,
		s._bikes().filter(func(b: Vehicle) -> bool: return b.is_wrecked).size(), Notebook.current.objective_key])
	bot.look_at_point(s.taking.spot)
	bot.shot("after")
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
	await bot.tap(&"flashlight")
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
			var ahead: Vector3 = ((to - at) * Vector3(1.0, 0.0, 1.0)).normalized()
			if ahead == Vector3.ZERO:
				break
			var aside: Vector3 = ahead.cross(Vector3.UP) * (1.5 if attempt % 2 == 0 else -1.5)
			await bot.go([at + aside - ahead * 0.8], 0.4, false, Callable(), 2.0)
	bot.log_("walk to %s: %s, now %s" % [to.snapped(Vector3.ONE * 0.1), there, bot._where()])
	return there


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
	await _farm_go(Vector3(at.x, 0.1, at.z) + side * 1.1, 0.5)
	await _farm_use("step %d (out %.1f)" % [step, out.length()], at, func() -> bool: return pickup.done.has(step), FarmsteadRules.HOLD_SECONDS[step as FarmsteadRules.Step] + 3.0)


## The chapter on foot with the keys a player has, in two halves that can run side by side: the meeting, the tarp and
## the wheel; then the keys, the belt, the battery and the way out. The farmer walks but sees nobody.
func farm() -> void:
	await _farm_begin()
	var level: Node3D = bot.level() as Node3D
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = level.get(&"pickup") as FarmPickup
	_blind_farmer()
	await bot.go([Vector3(76.0, 0.0, 2.0), Vector3(76.0, 0.0, -4.0)], 0.8)
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.MEETING, 5.0, "MEETING")
	for index: int in 3:
		bot.look_at_point((level.get(&"walk") as Node3D).global_position + Vector3.UP * 1.2)
		await bot.wait(0.3)
		bot.shot("meeting_%d" % index)
		await bot.wait(9.0)
	await bot.wait_for(func() -> bool: return story.phase == FarmsteadStory.Phase.SEARCH, 60.0, "SEARCH")
	await _farm_go(_stand_by(pickup.vehicle.to_global(Vector3(-1.9, 0.8, 0.0))), 0.6)
	await _farm_use("tarp", pickup.vehicle.global_position + Vector3.UP, func() -> bool: return not pickup.is_covered, 4.0)
	bot.shot("truck")
	await _farm_fetch("pickup_jack")
	await _farm_step(FarmsteadRules.Step.JACK_UP)
	await _farm_fetch("pickup_wheel")
	await _farm_step(FarmsteadRules.Step.WHEEL_ON)
	await _farm_step(FarmsteadRules.Step.JACK_DOWN)
	bot.log_("parts in: %d, checkpoint %s" % [pickup.parts(), CheckpointService.current.last.get("checkpoint_id", "")])


func farm_house() -> void:
	await _farm_begin()
	var story: FarmsteadStory = bot.story() as FarmsteadStory
	var pickup: FarmPickup = bot.level().get(&"pickup") as FarmPickup
	_blind_farmer()
	story._begin_search(FarmHunters.REST_AT)
	pickup._apply_uncovered()
	for step: FarmsteadRules.Step in FarmsteadRules.WHEEL_STEPS:
		pickup._apply_step(step)
	bot.teleport(Vector3(78.0, 0.3, -38.0))
	await _farm_fetch("pickup_keys")
	await _farm_fetch("pickup_battery")
	await _farm_step(FarmsteadRules.Step.KEYS)
	await _farm_step(FarmsteadRules.Step.BATTERY)
	await _farm_fetch("pickup_belt")
	await _farm_step(FarmsteadRules.Step.BELT)
	bot.log_("parts in: %d, checkpoint %s" % [pickup.parts(), CheckpointService.current.last.get("checkpoint_id", "")])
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
	await _farm_fetch("pickup_wheel")
	await _farm_step(FarmsteadRules.Step.WHEEL_ON)
	bot.teleport(Vector3(78.0, 0.3, -38.0))
	await _farm_fetch("pickup_keys")
	await _farm_fetch("pickup_battery")
	await _farm_step(FarmsteadRules.Step.KEYS)
	await _farm_step(FarmsteadRules.Step.BATTERY)
	await _farm_fetch("pickup_belt")
	await _farm_step(FarmsteadRules.Step.BELT)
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


## Every part is in: he takes the team; the dream is cut short by the host, the bolt, the grate and the tunnels are
## worked with real keys, the key is pulled off his belt from behind and turned in the lock.
func farm_under() -> void:
	await _farm_begin(true)
	_fill_truck(Vector3(91.0, 0.3, -67.0))
	await _be_taken()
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
	await _farm_go(sleeper.global_position + Vector3(0.0, 0.1, 1.5), 0.5)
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
	await bot.wait(3.0)
	bot.shot("cage")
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
	await bot.tap(&"interact")
	await bot.wait_for(func() -> bool: return under.belt.at == UndergroundRules.KeyAt.TAKEN, 3.0, "the key is mine")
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


## The garage gate in three runs, the padlock, the storm, the stalled engine, the cow, and away.
func _farm_way_out(truck: PickupTruck) -> void:
	var level: Node3D = bot.level() as Node3D
	var garage: GarageGate = level.get(&"garage_gate") as GarageGate
	var finale: FarmFinale = level.get(&"finale") as FarmFinale
	for ram: int in 8:
		if garage.is_broken:
			break
		bot.key(&"move_forward", true)
		var before: int = garage.hits
		await bot.wait_for(func() -> bool: return garage.hits > before, 4.0, "ram %d" % (before + 1))
		bot.key(&"move_forward", false)
		if not garage.is_broken:
			bot.key(&"move_back", true)
			await bot.wait(1.3)
			bot.key(&"move_back", false)
	bot.shot("garage_open")
	var farm: Node3D = level.get(&"farm") as Node3D
	await bot.go([Vector3(125.0, 0.0, -70.5), Vector3(139.0, 0.0, -70.5), Vector3(152.0, 0.0, -71.8)], 2.5)
	bot.log_("out: stage %s, truck at %s" % [FarmFinale.Stage.keys()[finale.stage], truck.global_position])
	bot.shot("storm")
	await bot.go([SteppeKit.marker(farm, "marker_exit_stall")], 2.5)
	await bot.wait_for(func() -> bool: return finale.stage >= FarmFinale.Stage.STALL, 6.0, "the engine dies")
	bot.player().set(&"_ride_look", 2.7)
	await bot.wait_for(func() -> bool: return finale.show != null and finale.show.clock > 2.4, 14.0, "the cow has him")
	bot.shot("look_back")
	await bot.wait_for(func() -> bool: return finale.stage == FarmFinale.Stage.GO, 6.0, "the engine catches")
	bot.shot("she_stands")
	bot.player().set(&"_ride_look", 0.0)
	var points: Array = []
	for mark: String in ["path_exit_after", "path_exit_02", "path_exit_03", "marker_exit_end"]:
		points.append(SteppeKit.marker(farm, mark))
	bot.log_("driven off: %s, stage %s" % [await bot.go(points, 5.0), FarmFinale.Stage.keys()[finale.stage]])


## On foot with the ring to the padlock of the yard gate, before the engine is started (as one player alone does it).
func _farm_padlock() -> void:
	var gate: YardGate = bot.level().get(&"gate") as YardGate
	var ring: WorldItem = bot.level().parts["pickup_keys"] as WorldItem
	if bot.player().inventory.find_item(ring.data) == null:
		ring._on_interacted(bot.player())
	await _farm_go(gate.lock_point.global_position + Vector3(-1.3, -1.0, 0.0), 0.5)
	await _farm_use("padlock", gate.lock_point.global_position, func() -> bool: return gate.is_open, YardGate.HOLD_SECONDS + 2.0)


func _farm_drive(pickup: FarmPickup, story: FarmsteadStory) -> void:
	var truck: PickupTruck = pickup.vehicle
	await _farm_padlock()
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
	await _farm_way_out(truck)
	await bot.wait_for(func() -> bool: return bot.story() is N3Story, 60.0, "chapter 3")
	await bot.wait(3.0)
	bot.shot("village")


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
	await _farm_use("pry", Vector3(12.6, 1.1, -69.75), func() -> bool: return not cages.is_held(1), FarmCages.PRY_SECONDS + 4.0)
	await bot.wait(1.0)
	var out: bool = await bot.go([Vector3(12.6, 0.0, -70.4), Vector3(12.6, 0.0, -68.6), Vector3(14.0, 0.0, -67.0)], 0.5, false, Callable(), 5.0)
	bot.shot("out_of_the_cage")
	bot.look_at_point(Vector3(11.2, 0.25, -65.4))
	await bot.go([Vector3(12.9, 0.0, -66.4)], 0.5, false, Callable(), 4.0)
	await _farm_use("sack", Vector3(11.2, 0.25, -65.4), func() -> bool: return story.body_found, 1.0)
	bot.log_("out %s, body found %s" % [out, story.body_found])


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
	if is_host:
		_blind_farmer()
		await bot.go([Vector3(76.0, 0.0, -4.0)], 0.8)
	await bot.wait_for(func() -> bool: return walk.is_playing, 20.0, "the sack walk")
	await bot.wait(4.0)
	bot.log_("walk at %s" % walk.global_position.snapped(Vector3.ONE * 0.1))
	if is_host:
		story._begin_search(Vector3(60.0, 0.1, -60.0))
		story._stop_walk.rpc()
	await bot.wait(1.0)
	bot.log_("farmer visible=%s at %s, walk=%s" % [hunters.farmer.visible, hunters.farmer.global_position.snapped(Vector3.ONE * 0.1), walk.visible])
	if not is_host:
		bot.teleport(FarmsteadStory.SPAWN_BY_TRUCK)
		await bot.wait(0.5)
		await _farm_use("tarp", pickup.vehicle.global_position + Vector3.UP, func() -> bool: return not pickup.is_covered, 5.0)
	await bot.wait_for(func() -> bool: return not pickup.is_covered, 20.0, "uncovered on this side")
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
		await bot.wait_for(func() -> bool: return truck.driver() == 1, 30.0, "the host drives")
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
		await bot.wait_for(func() -> bool: return bot.story() is N3Story, 60.0, "chapter 3")
		bot.log_("client in: %s" % bot.level().scene_file_path.get_file())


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


## Two players on the farm: the client is caught. Both see the body go down, the doom, the black screen, and both stand at
## the checkpoint again, alive, with the goal.
func net_caught() -> void:
	if not await bot.wait_for(func() -> bool: return Net.registry.entries.size() == 2, 20.0, "two players in the lobby"):
		return
	await _lobby()
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 30.0, "riverside on both")
	await bot.wait(1.0)
	var is_host: bool = bot.role == "host"
	if is_host:
		bot.main.call(&"_start_chapter", 2)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null, 30.0, "farm on both")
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
	await bot.wait(0.3)
	_check("doom", DeathDirector.current.is_doomed and (hud.get_node(^"%Message") as Label).text == bot.tr("MSG_DOOM"))
	if not is_host:
		var prompt: String = (hud.get_node(^"%Prompt") as Label).text
		_check("spectating", prompt == bot.tr("UI_SPECTATING") % bot.tr(PlayerRegistry.CHARACTERS[bot.player().spectator.target().character]), prompt)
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
	await bot.wait_for(func() -> bool: return them.inventory.model.backpack.size() == InventoryModel.CAPACITY + 1, 15.0, "the things in the client's hands")
	await bot.wait(1.0)
	var mine: InventoryModel = them.inventory.model
	_check("filled", mine.hand != "" and mine.room_used() == InventoryModel.CAPACITY and mine.backpack.size() == InventoryModel.CAPACITY + 1,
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
		_cell(panel, bot.tr("ITEM_CAMCORDER")).pressed.emit()
		await bot.wait(0.6)
		_check("camcorder_refused_full", them.inventory.hand_item() == things[2])
		await bot.tap_key(KEY_I)
		await bot.tap_key(KEY_G)
		await bot.wait(0.6)
		_check("dropped", them.inventory.hand_item() == null and things[2].state != WorldItem.State.HELD)
		await bot.tap_key(KEY_I)
		await bot.wait(0.3)
		_cell(panel, bot.tr("ITEM_CAMCORDER")).pressed.emit()
		await bot.wait(0.6)
		_check("camcorder_out", them.inventory.hand_item() == things[-1], mine.hand.get_file())
		bot.shot("backpack_camera")
		# Out of the backpack and into the hand, the camcorder shows its tape again on a click.
		await bot.tap_key(KEY_I)
		await bot.wait(0.3)
		await _left_click()
		await bot.wait(0.6)
		var gallery: TapeGallery = _gallery_of()
		_check("rewatch", gallery != null and gallery.is_open())
		bot.shot("camera_rewatch")
		if gallery != null:
			gallery.close()
		await bot.wait(0.4)
		await bot.tap_key(KEY_I)
		await bot.wait(0.3)
		(panel.find_child("Hand", true, false) as Button).pressed.emit()
		await bot.wait(0.6)
		_check("camcorder_back", them.inventory.hand_item() == null and mine.backpack.has(String(things[-1].get_path())))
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
	var dropped: int = things.filter(func(thing: WorldItem) -> bool: return is_instance_valid(thing) and thing.state != WorldItem.State.HELD and thing.global_position.distance_to(stood) < 3.0).size()
	_check("left_behind", dropped == things.size(), "%d of %d lie where the client stood" % [dropped, things.size()])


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
	await bot.tap(&"flashlight")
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
		await bot.tap(&"flashlight")
	await bot.shot("seat")
	bot.key(&"move_forward", true)
	var fastest: Vector2 = Vector2.ZERO
	for i: int in 12:
		await _keep_straight(bike, friend, 0.5, 1.0)
		fastest = fastest.max(Vector2(absf(bike.speed), friend.speed))
	bot.log_("two hands: bike %.2f, friend %.2f m/s, lean %.2f" % [fastest.x, fastest.y, bike.balance.lean])
	await bot.shot("two_hands")
	await bot.tap(&"flashlight")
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
	await bot.wait(3.0)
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
		await _farm_use("unbolt", door.global_position + Vector3(0.5, 1.1, 0.26), func() -> bool: return not cages.is_held(peer), 6.0)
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

## Back on a bike after the tape: she comes down the road behind, the lamps burst over her, near the herd she is gone and
## bursts out of its far end as stage 3.5, "turn right", and the bike goes down through the strip and the corn to the
## farm. `until=stop` stands still on the road for 4 s (she should get him), else he rides on (he should get away).
## `until=film` / `until=stop_film` add a camera that keeps both him and her in view.
func bike_chase() -> void:
	var s: SteppeStory = await _jump_to_steppe()
	await bot.wait_for(func() -> bool: return s.phase == SteppeStory.Phase.RIDE, 20.0, "RIDE")
	var bike: Vehicle = bot.player().vehicle
	if bike == null:
		bot.log_("no bike under the rider")
		return
	s.friend.halt()
	s.friend.visible = false
	bike.return_to(bot.marker("marker_bikes_parked") + Vector3(0.0, 0.4, 0.0))
	await bot.wait(0.6)
	# Moving the bike lets go of its rider: on again.
	bike.seat(bot.player())
	await bot.wait(0.3)
	s.set(&"_watched", {"02": true, "03": true} as Dictionary[String, bool])
	s.enter_walk_for_test()
	var film: Camera3D = null
	var herd_cam: Camera3D = null
	if bot.until in ["film", "stop_film"]:
		film = _film_camera(s)
		herd_cam = _herd_camera(s, film)
	await bot.wait_for(func() -> bool: return s.chase.is_on(), 5.0, "the chase")
	bot.log_("she comes: %s, cow at %s; riding %s, occupants %s, me %d, restarting %s calm %.1f" % [s.chase.is_on(),
		s.cow.global_position.snapped(Vector3.ONE * 0.1), SteppeChase.all_riding(Graybox.players(bot.get_tree()), bot.get_tree()),
		bike.occupants, bot.player().get_multiplayer_authority(), s.get(&"_restarting"), float(s.get(&"_calm"))])
	var report: Callable = func() -> void:
		var me: Vector3 = bot.player().global_position
		bot.log_("chase %s: me %s bike %.1f m/s, cow %.1f m back at %.1f m/s, lamps %d, thrown %d shied %d, legs %.1f" % [
			SteppeChase.Phase.keys()[s.chase.phase], me.snapped(Vector3.ONE * 0.1), s.chase.speed_of(bot.player()),
			s.cow.global_position.distance_to(me) if s.cow.visible else -1.0, s.cow.last_speed, s.chase.lamps_burst,
			s.scatter.thrown, s.scatter.shied, s.cow.leg_length])
		if bot.player().vehicle == null or s.chase.speed_of(bot.player()) < 2.0:
			bot.log_("SLOW: vehicle %s, wrecked %s, foot %.2f, combat %s, fear %s, keys %s" % [bot.player().vehicle,
				bike.is_wrecked, bike.balance.foot_left, s.cow.combat, bot.player().get(&"fear"), [Input.is_action_pressed(&"move_forward"), Input.is_action_pressed(&"move_back")]])
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(report)
	bot.add_child(timer)
	timer.start()
	var over: Callable = func() -> bool: return bool(s.get(&"_restarting")) or s.phase == SteppeStory.Phase.DONE
	await bot.go([Vector3(200.0, 7.0, -3.5)], 2.5, false, over, 15.0)
	bot.shot("road")
	if bot.until.begins_with("stop"):
		bot.release_all()
		for index: int in 8:
			await bot.wait(0.5)
			if over.call():
				break
		bot.shot("stopped")
	# The middle of the road: the lamp posts and the rail stand along its north edge.
	await bot.go([Vector3(225.0, 7.0, -4.2), Vector3(250.0, 7.0, -4.8), Vector3(272.0, 6.9, -4.8), Vector3(290.0, 6.8, -4.0)], 2.5, false, over, 15.0)
	bot.look_at_point(bot.marker("marker_herd_transform") + Vector3.UP * 2.0)
	bot.shot("herd")
	var way: Array = [Vector3(296.0, 6.7, -3.0)] + _m(["path_swath_01", "path_swath_02", "path_swath_03", "path_swath_04",
		"path_field_guide_01", "path_field_guide_02", "path_field_guide_03", "path_field_guide_04", "path_field_guide_05"])
	await bot.go(way, 2.5, false, over, 15.0)
	timer.queue_free()
	bot.shot("end")
	bot.log_("BIKE CHASE END: caught=%s phase %s chase %s lamps %d thrown %d shied %d run %.1f s, me %s" % [
		s.get(&"_restarting"), SteppeStory.Phase.keys()[s.phase], SteppeChase.Phase.keys()[s.chase.phase], s.chase.lamps_burst,
		s.scatter.thrown, s.scatter.shied, s.chase.run_time, bot._where()])
	await bot.wait(3.0)
	if film != null:
		film.queue_free()
	if herd_cam != null:
		herd_cam.queue_free()


## For the film: while she bursts out of the herd and runs through it, a camera on the road beside the herd looks at her.
func _herd_camera(s: SteppeStory, follow: Camera3D) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	camera.name = "HerdCamera"
	camera.fov = 60.0
	bot.level().add_child(camera)
	camera.global_position = Vector3(304.0, 10.5, 9.0)
	var watch: Callable = func() -> void:
		if not is_instance_valid(camera):
			return
		var on: bool = s.chase.phase == SteppeChase.Phase.BURST or s.chase.phase == SteppeChase.Phase.RUN and s.chase.run_time < 7.0
		if on and s.cow.visible:
			camera.look_at(s.cow.global_position + Vector3.UP * 2.0)
			camera.make_current()
		elif camera.current and is_instance_valid(follow):
			follow.make_current()
	bot.get_tree().process_frame.connect(watch)
	return camera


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
		var her: Vector3 = s.cow.global_position if s.cow.visible else bot.marker("marker_herd_transform")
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
