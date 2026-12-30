extends RefCounted
## The pause of whoever plays alone, in the real game and at its worst moments: the menu is opened with Esc, left open for
## ten seconds and shut with Esc. `until=bridge`, `until=corn`, `until=farmer`. What it says is in the log: what changed in
## the world behind the menu (nothing should), the longest way of anything in one tick before and after it, every line that
## was said. `until=bridge_plain` is the same way without the menu, to compare the lines.

const WorldPrint := preload("res://tests/world_print.gd")
const OPEN_FOR: float = 10.0
const TICKS_BEFORE: int = 10
const TICKS_AFTER: int = 60

var bot: Node
var scenarios: RefCounted

var _said: PackedStringArray = []


func run() -> void:
	match str(bot.until):
		"corn":
			await _corn()
		"farmer":
			await _farmer()
		_:
			await _bridge()
	bot.log_("PAUSE lines, in order: %s" % ", ".join(_said))


func _bridge() -> void:
	await scenarios.menu_solo()
	await bot.wait(5.0)
	_listen()
	var ride: RiversideStory = bot.story() as RiversideStory
	ride.intro.end()
	bot.level().call(&"cut_to_far")
	await bot.wait(5.0)
	var start: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_BACK[2]) + Vector3.UP * 0.3
	var bike: Vehicle = bot.level().get_node(^"Bike0") as Vehicle
	bike.release_rider(1)
	bike.return_to(start)
	bike.rotation.y = PI
	bike.seat(bot.player())
	ride.friend.mount()
	ride._go(RiversideStory.ROUTE_BACK.slice(3), RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_BRIDGE)
	var bridge: BridgeCollapse = bot.level().get(&"collapse") as BridgeCollapse
	if bot.until == "bridge":
		_pause_when(func() -> bool: return bridge.state == BridgeCollapse.State.FALLING, BridgeCollapse.DREAD + 0.4, "bridge")
	await scenarios._over_the_bridge(ride, 3)
	bot.log_("PAUSE bridge: down %s, phase %s, he at %s, I at %s" % [bridge.is_down(), RiversideStory.Phase.keys()[ride.phase], ride.friend.global_position.snapped(Vector3.ONE), bot._where()])


func _pause_when(test: Callable, later: float, what: String) -> void:
	while not test.call():
		await bot.get_tree().physics_frame
	await bot.wait(later)
	await _pause(what)


func _corn() -> void:
	var steppe: RefCounted = scenarios._steppe()
	var story: SteppeStory = await steppe.jump()
	_listen()
	await bot.wait(3.0)
	story.set_state({"phase": int(SteppeStory.Phase.FIELD)})
	await bot.wait_for(func() -> bool: return story.field.is_on, 20.0, "the hunt")
	var paused: Array[String] = []
	var began: int = GameClock.msec()
	while GameClock.msec() - began < 150000 and paused.size() < 2:
		await bot.get_tree().physics_frame
		var ride: FieldRide = bot.level().get_node_or_null(NodePath(FieldRide.NODE_NAME)) as FieldRide
		if ride == null or bot.player() == null or bot.player().vehicle == null or bot.player().is_dead:
			continue
		steppe._ride_the_field(ride, bot.player())
		var act: String = FieldHunt.Act.keys()[ride.act]
		if ride.act in [FieldHunt.Act.LISTEN, FieldHunt.Act.CHASE] and not paused.has(act):
			paused.append(act)
			await _pause("corn_%s" % act.to_lower())
			for tick: int in 180:
				await bot.get_tree().physics_frame
				if bot.player().vehicle != null:
					steppe._ride_the_field(ride, bot.player())
			bot.log_("PAUSE corn: 3 s later act %s, dead %s, in the saddle %s, at %s" % [FieldHunt.Act.keys()[ride.act], bot.player().is_dead, bot.player().vehicle != null, bot._where()])
	bot.release_all()


func _farmer() -> void:
	await scenarios._farm_begin()
	_listen()
	var farmer: FarmsteadFarmer = (bot.level().get(&"hunters") as FarmHunters).farmer
	(bot.story() as FarmsteadStory)._begin_search(Vector3(60.0, 0.1, -20.0))
	await bot.wait(1.0)
	bot.teleport(farmer.global_position - farmer.global_basis.z * 14.0 + Vector3.UP * 0.3)
	bot.look_at_point(farmer.global_position + Vector3.UP * 1.5)
	if not await bot.wait_for(func() -> bool: return farmer.state == Zorka.State.CHASE, 12.0, "he runs after me"):
		farmer.selector.current = 1
		farmer._enter(Zorka.State.CHASE, 0.0)
	bot.log_("PAUSE farmer: %s, %.1f m off" % [Zorka.State.keys()[farmer.state], farmer.global_position.distance_to(bot.player().global_position)])
	await _pause("farmer")
	bot.log_("PAUSE farmer: %s, %.1f m off" % [Zorka.State.keys()[farmer.state], farmer.global_position.distance_to(bot.player().global_position)])
	await bot.wait(4.0)
	bot.shot("farmer_later")
	var carry: FarmCarry = bot.level().get(&"carry") as FarmCarry
	bot.log_("PAUSE farmer, 4 s later: %s, he has me %s" % [Zorka.State.keys()[farmer.state], carry.holds(1)])
	if await bot.wait_for(func() -> bool: return carry.holds(1), 20.0, "he has me"):
		await bot.wait(1.0)
		await _pause("carried")


# ---- the menu --------------------------------------------------------------------------------------------------------

func _listen() -> void:
	DialogueDirector.current.line_began.connect(func(speaker: String, line: String, _seconds: float) -> void:
		_said.append(line)
		bot.log_("PAUSE says %s %s at %.2f s of the game" % [speaker, line, GameClock.msec() / 1000.0]))


func _pause(what: String) -> void:
	var world: Node = bot.main.get_node(^"Screen/SubViewport")
	var before: Array[String] = await _longest_ways(world, TICKS_BEFORE)
	var asked: int = Time.get_ticks_msec()
	await _press_esc()
	while not GameClock.is_stopped() and Time.get_ticks_msec() - asked < 2000:
		await bot.get_tree().process_frame
	bot.log_("PAUSE %s: stopped %s after %d ms, mouse free %s" % [what, GameClock.is_stopped(), Time.get_ticks_msec() - asked, Input.mouse_mode == Input.MOUSE_MODE_VISIBLE])
	var stood: Dictionary[String, Variant] = WorldPrint.of(world)
	var clock: int = GameClock.msec()
	var lines: int = _said.size()
	var text: Array = _on_the_screen()
	bot.shot("pause_%s_open" % what)
	await bot.get_tree().create_timer(OPEN_FOR, true, false, true).timeout
	var moved: Array[String] = WorldPrint.differences(stood, WorldPrint.of(world))
	bot.log_("PAUSE %s: %d of %d numbers changed behind the menu in %.0f s, clock +%d ms, lines +%d, text %s -> %s" % [what, moved.size(), stood.size(), OPEN_FOR,
		GameClock.msec() - clock, _said.size() - lines, text, _on_the_screen()])
	for one: String in moved.slice(0, 12):
		bot.log_("PAUSE   " + one)
	bot.shot("pause_%s_after_10_s" % what)
	await _press_esc()
	var after: Array[String] = await _longest_ways(world, TICKS_AFTER)
	bot.log_("PAUSE %s: goes on %s, mouse captured %s, text %s" % [what, not GameClock.is_stopped() and not bot.get_tree().paused, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, _on_the_screen()])
	bot.log_("PAUSE %s: longest ways in a tick, before: %s" % [what, ", ".join(before)])
	bot.log_("PAUSE %s: longest ways in a tick, after:  %s" % [what, ", ".join(after)])
	bot.shot("pause_%s_goes_on" % what)


## No physics frame comes in a stopped game: by pictures.
func _press_esc() -> void:
	for down: bool in [true, false]:
		bot.raw_key(KEY_ESCAPE, down)
		for picture: int in 2:
			await bot.get_tree().process_frame


func _on_the_screen() -> Array:
	var hud: Hud = bot.main.find_children("*", "Hud", true, false)[0] as Hud
	return [hud._subtitle.typer.line.get("text", ""), hud._subtitle.typer.shown]


## The three bodies or eyes that went furthest within one tick, in the next ticks.
func _longest_ways(world: Node, ticks: int) -> Array[String]:
	var all: Array[Node] = world.find_children("*", "PhysicsBody3D", true, false)
	all.append_array(world.find_children("*", "Camera3D", true, false))
	var at: Array[Vector3] = []
	var most: Dictionary[String, float] = {}
	for node: Node in all:
		at.append((node as Node3D).global_position)
	for tick: int in ticks:
		await bot.get_tree().physics_frame
		for index: int in all.size():
			if not is_instance_valid(all[index]) or not all[index].is_inside_tree():
				continue
			var now: Vector3 = (all[index] as Node3D).global_position
			var way: float = now.distance_to(at[index])
			at[index] = now
			var name_: String = "%s/%s" % [all[index].get_parent().name, all[index].name]
			if way > most.get(name_, 0.0):
				most[name_] = way
	var names: Array[String] = most.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return most[a] > most[b])
	var out: Array[String] = []
	for name_: String in names.slice(0, 3):
		out.append("%s %.2f m" % [name_, most[name_]])
	return out
