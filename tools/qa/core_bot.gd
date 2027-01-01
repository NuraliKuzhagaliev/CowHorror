extends RefCounted
## What the QA bot does with the game's frame (not shipped): changes of place with two copies on a slow line
## (tools/qa/lag_proxy.py), dropping out and joining again, the checkpoint list. `Scenarios` hands over.

## How far from the start of the second map a team that has just arrived may be.
const ARRIVED: float = 90.0
const CUTS: int = 4

var bot: Node
var scenarios: RefCounted


func _check(what: String, is_ok: bool, detail: String = "") -> void:
	scenarios.call(&"_check", what, is_ok, detail)


func _players() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
		found.append(node as Player)
	return found


func _bikes() -> Array[Vehicle]:
	var found: Array[Vehicle] = []
	for node: Node in bot.get_tree().get_nodes_in_group(&"vehicles"):
		if (node as Vehicle).kind == Vehicle.Kind.BIKE and bot.level().is_ancestor_of(node):
			found.append(node as Vehicle)
	return found


func _riverside() -> void:
	await scenarios.call(&"_lobby")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 90.0, "riverside on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The time skip again and again with the team riding, the client facing anywhere: who arrives, on both screens?
func cuts() -> void:
	await _riverside()
	await bot.wait(5.0)
	var level: Node3D = bot.level() as Node3D
	var there: Vector3 = RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL)
	for number: int in CUTS:
		if bot.role == "host":
			var bikes: Array[Vehicle] = _bikes()
			var players: Array[Player] = _players()
			for index: int in players.size():
				bikes[index].rotation.y = 0.0
				bikes[index].return_to(Vector3(-20.0 + index, 1.0, 170.0))
				bikes[index].seat(players[index])
			await bot.wait(2.5)
			level.call(&"cut_to_far")
		else:
			await bot.wait(1.2)
			var ride: Vehicle = bot.player().vehicle
			if ride != null:
				# Waiting for the others, turned any way.
				ride.rotation.y = 0.8 * (number + 1)
			await bot.wait(1.3)
		await bot.wait(6.5)
		for player: Player in _players():
			var off: float = player.global_position.distance_to(there)
			var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), bot.get_tree())
			_check("cut %d: P%d arrived" % [number, player.get_multiplayer_authority()], off < ARRIVED and bike != null, "%s, %.0f m off, %s" % [
				player.global_position.snapped(Vector3.ONE * 0.1), off, bike.name if bike != null else "on foot"])
		await bot.wait(1.0)


## S1 with the guest as the one it is about: they carry the tape to the door, look into the glass and turn round. Each side says what it
## shows and when; the guest's own machine must have the face before the host does.
func cashier() -> void:
	await _riverside()
	await bot.wait(5.0)
	var story: RiversideStory = bot.story() as RiversideStory
	var is_guest: bool = bot.role == "join"
	bot.teleport(RiversideKit.to_world(Vector3(1577.4 if is_guest else 1577.8, 9.3, -102.8 if is_guest else -103.6)))
	story.intro.end()
	bot.level().call(&"set_night", true)
	bot.level().call(&"cover", false, 0.0)
	if not is_guest:
		story.friend.dismount(Transform3D(Basis.IDENTITY, RiversideKit.to_world(Vector3(1565.5, 9.2, -97.3))))
		story.friend.place(RiversideKit.to_world(Vector3(1578.6, 9.2, -104.2)), 0.0)
		story._shop_step = 3
		story._enter(RiversideStory.Phase.SHOPPING)
		await bot.wait(1.0)
		for player: Player in _players():
			if not player.is_multiplayer_authority():
				story.shop.take(player, ShopGoods.Good.TAPE)
	await bot.wait(3.0)
	if is_guest:
		bot.teleport(RiversideKit.to_world(Vector3(1576.75, 9.3, -99.25)))
	var states: Dictionary[int, float] = {}
	var clock: float = 0.0
	var shown: float = 0.0
	while clock < 36.0 and not states.has(CashierScare.State.AT_COUNTER):
		await bot.get_tree().process_frame
		clock += bot.get_process_delta_time()
		var scare: CashierScare = story.scare
		if not states.has(scare.state):
			states[scare.state] = clock
			bot.log_("CASHIER %s at %d ms, lamps %s, mouth %.1f, mine %s, heard %s" % [
				CashierScare.State.find_key(scare.state), Time.get_ticks_msec(), scare.power.is_on, scare._cashier.face.open, scare.is_mine(), story.narrator.heard.back()])
			shown = 0.0
		shown += bot.get_process_delta_time()
		if shown > 0.3 and shown < 0.32 + bot.get_process_delta_time():
			bot.shot("cashier_%s" % str(CashierScare.State.find_key(scare.state)).to_lower())
			shown = 1000.0
		var look: Vector3 = RiversideKit.to_world(CashierScare.DOOR_AT) + Vector3.UP * 1.5
		if is_guest and scare.state == CashierScare.State.BEHIND and scare.clock > 0.8 or scare.state >= CashierScare.State.STANDING:
			look = scare._cashier.figure.global_position + Vector3.UP * 1.6
		if scare.state != CashierScare.State.HIT:
			bot.look_at_point(look)
	for state: CashierScare.State in [CashierScare.State.BEHIND, CashierScare.State.HIT, CashierScare.State.STANDING, CashierScare.State.COUNTING, CashierScare.State.AT_COUNTER]:
		_check("cashier: %s was shown" % CashierScare.State.find_key(state), states.has(state))
	_check("cashier: he speaks", story.narrator.heard.has("S4_HEY") or is_guest, str(story.narrator.heard))
	_check("cashier: free to walk", not bot.player().feet_locked)
	await bot.wait(2.0)


## The till with two at it: each lays down their own, and the guest cannot do more than the host lets them.
func counter() -> void:
	await _riverside()
	await bot.wait(5.0)
	var story: RiversideStory = bot.story() as RiversideStory
	var shop: AzsShop = story.shop
	var is_guest: bool = bot.role == "join"
	bot.teleport(RiversideKit.to_world(Vector3(1577.4 if is_guest else 1577.8, 9.3, -102.8 if is_guest else -103.6)))
	if not is_guest:
		story.intro.end()
	bot.level().call(&"set_night", true)
	bot.level().call(&"cover", false, 0.0)
	if not is_guest:
		story.friend.dismount(Transform3D(Basis.IDENTITY, RiversideKit.to_world(Vector3(1565.5, 9.2, -97.3))))
		story.friend.place(RiversideKit.to_world(Vector3(1578.6, 9.2, -104.2)), 0.0)
		await bot.wait(1.0)
		for player: Player in _players():
			for good: int in ([ShopGoods.Good.WATER, ShopGoods.Good.KURT] if player.is_multiplayer_authority() else [ShopGoods.Good.TAPE, ShopGoods.Good.DOG_FOOD]):
				shop.take(player, good)
				await bot.wait(0.4)
		story.scare.skip()
		story._on_cashier_at_counter()
	await bot.wait_for(func() -> bool: return shop.is_till_open and shop.ledger.bill() == 500, 30.0, "the till is open")
	await bot.wait(1.0)
	if is_guest:
		shop.request_lay.rpc_id(1)
		shop.request_pay.rpc_id(1)
		await bot.wait(0.8)
		_check("counter: nothing from the other end of the hall", shop.laid.is_empty() and shop.ledger.bill() == 500)
	else:
		await bot.wait(1.0)
	bot.teleport(RiversideKit.to_world(AzsShop.COUNTER_SPOT + (Vector3(0.0, 0.1, 0.35) if is_guest else Vector3(0.05, 0.1, -0.4))))
	bot.look_at_point(shop.to_global(CounterShow.FIRST + Vector3.UP * 0.05))
	await bot.wait(1.0)
	bot.shot("counter_before")
	if is_guest:
		# Ten at once are one, and never the other one's.
		for time: int in 10:
			shop.request_lay.rpc_id(1)
		await bot.wait(0.5)
		_check("counter: a flood lays down one thing", shop.laid.size() <= 2, str(shop.laid))
	await scenarios.call(&"_lay_down_everything", shop)
	_check("counter: nothing of mine is left in the hands", shop.to_lay(bot.player()).is_empty())
	await bot.wait_for(func() -> bool: return shop.laid.size() == 4 or shop.ledger.bill() == 0, 15.0, "all four lie there")
	await bot.wait(0.2)
	bot.shot("counter_all")
	await bot.wait(1.2)
	bot.shot("counter_menu")
	if is_guest:
		_check("counter: the menu", is_instance_valid(shop.menu))
		shop.request_pay.rpc_id(1)
	for index: int in 7:
		await bot.wait(0.45)
		bot.shot("counter_rung_%d" % index)
	_check("counter: paid", shop.ledger.bill() == 0 and shop.laid.is_empty(), "purse %d" % shop.ledger.purse)
	_check("counter: and they have it back", bot.player().inventory.backpack_items().size() + (1 if bot.player().inventory.held_item() != null else 0) >= 2)
	bot.log_("COUNTER heard %s" % [story.narrator.heard])
	await bot.wait(6.0)
	bot.shot("window_after")


# ---- coming into the running game ------------------------------------------------------------------------------------

const TOGETHER: float = 20.0
const NOT_SAME: float = 0.6
const MOST_SHOWN: int = 40


func _note(name: String) -> void:
	FileAccess.open(bot.out + "/" + name, FileAccess.WRITE).store_string("1")


func _noted(name: String, seconds: float = 500.0) -> bool:
	return await bot.wait_for(func() -> bool: return FileAccess.file_exists(bot.out + "/" + name), seconds, "file " + name)


func _body_of(peer: int) -> Player:
	for player: Player in _players():
		if player.get_multiplayer_authority() == peer:
			return player
	return null


func late(chapter: int) -> void:
	if bot.role == "host":
		await _late_host(chapter)
	else:
		await _late_join(chapter)


func _late_host(chapter: int) -> void:
	Net.start_game()
	for menu: Node in bot.main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	if chapter > 1:
		await bot.wait(1.0)
		bot.main.call(&"_start_chapter", chapter)
	await bot.wait_for(func() -> bool: return bot.level() != null and bot.level().scene_file_path.contains("farmstead" if chapter == 2 else "riverside") and bot.player() != null, 120.0, "the level")
	await bot.wait(4.0)
	_change_things()
	await bot.wait(1.0)
	_note("host_ready")
	await _meet("first")
	_checkpoint(chapter, 1)
	await bot.wait(8.0)
	_check_alive("after the checkpoint")
	_note("checkpoint_1")
	await bot.wait_for(func() -> bool: return _players().size() == 1, 60.0, "they left")
	await bot.wait(1.0)
	_note("host_ready_2")
	await _meet("again")
	# The only living player dies: everybody goes back together.
	DeathDirector.current.kill(1)
	await bot.wait(4.0)
	await bot.wait_for(func() -> bool: return not DeathDirector.current.is_going_back(), 60.0, "back at the checkpoint")
	await bot.wait(9.0 if chapter == 1 else 4.0)
	_check_alive("after all were dead")
	_note("restarted")
	await bot.wait(6.0)


## Things that are not as the level builds them, for the newcomer to be told of.
func _change_things() -> void:
	# The first scene holds everybody's feet; whoever comes in after it must not be held by it.
	if bot.story() is RiversideStory:
		(bot.story() as RiversideStory).intro.end()
	var bikes: Array[Vehicle] = _bikes()
	if bikes.size() > 1:
		bikes[1].rotation.y = 1.0
		bikes[1].return_to(bikes[1].global_position + Vector3(3.0, 0.3, -6.0))
	var doors: Array[Node] = bot.level().find_children("*", "Door", true, false)
	for index: int in mini(doors.size(), 3):
		(doors[index] as Door).set_state({"open": true})
	for node: Node in bot.level().find_children("*", "WorldItem", true, false):
		if (node as WorldItem).state == WorldItem.State.IN_WORLD and not (node as WorldItem).dormant and not (node as WorldItem).data.is_heavy:
			bot.player().inventory.pick_up(node as WorldItem)
			break
	Notebook.current.set_objective("N1_OBJ_RIDE")


func _meet(which: String) -> void:
	var here: bool = await bot.wait_for(func() -> bool: return _players().size() == 2, 520.0, "they came in")
	_check("%s: the host has a second body" % which, here)
	await _noted("dump_" + which)
	await bot.wait(0.5)
	_compare(which)
	var peer: int = Net.registry.entries.keys().filter(func(id: int) -> bool: return id != 1)[0] if Net.registry.entries.size() > 1 else 0
	var body: Player = _body_of(peer)
	_check("%s: they look on" % which, body != null and body.is_dead, "character %d" % (body.character if body != null else -1))


func _checkpoint(chapter: int, parts: int) -> void:
	if chapter == 1:
		(bot.level() as Node3D).call(&"cut_to_far")
	else:
		# The farm raises people by the truck: the host is there, as whoever brings a part is.
		Arrivals.send(bot.player(), FarmsteadStory.SPAWN_BY_TRUCK)
		CheckpointService.current.reach(bot.level(), "cp2_%d" % parts, FarmsteadStory.SPAWN_BY_TRUCK, FarmsteadStory.LEVEL_INDEX)


func _check_alive(when: String) -> void:
	var team: Array[Player] = _players()
	_check("%s: two bodies, all alive" % when, team.size() == 2 and team.all(func(one: Player) -> bool: return not one.is_dead))
	_check("%s: my feet are free" % when, not bot.player().feet_locked)
	if team.size() == 2:
		var apart: float = team[0].global_position.distance_to(team[1].global_position)
		_check("%s: together" % when, apart < TOGETHER, "%.1f m apart, %s" % [apart, team[0].global_position.snapped(Vector3.ONE * 0.1)])


func _late_join(chapter: int) -> void:
	await _noted("host_ready")
	for menu: Node in bot.main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	await _come_in("first", chapter)
	var character: int = bot.player().character if bot.player() != null else -1
	await _noted("checkpoint_1")
	_check_alive("client, after the checkpoint")
	bot.shot("alive")
	bot.main.call(&"_leave_to_main_menu")
	await _noted("host_ready_2")
	await _come_in("again", chapter)
	_check("the same character again", bot.player() != null and bot.player().character == character, str(character))
	await _noted("restarted")
	_check_alive("client, after all were dead")
	bot.shot("restarted")
	await bot.wait(3.0)


func _come_in(which: String, _chapter: int) -> void:
	bot.call(&"_connect")
	var inside: bool = await bot.wait_for(func() -> bool: return bot.player() != null and not (bot.main.get_node(^"UI/Loading") as Control).visible, 120.0, "in the game")
	_check("%s: in the game" % which, inside, bot.level().scene_file_path.get_file())
	await bot.wait(4.0)
	bot.shot("came_in_" + which)
	var me: Player = bot.player()
	_check("%s: a spectator" % which, me != null and me.is_dead)
	_write_dump()
	_note("dump_" + which)


func _dump() -> Dictionary:
	var level: Node = bot.level()
	var found: Dictionary = {"nodes": {}, "states": {}, "notes": Notebook.current.objective_key, "chapter": ChapterDirector.current.chapter}
	for node: Node in level.find_children("*", "Node3D", true, false):
		if str(level.get_path_to(node)).contains("@"):
			# Named by the engine: another number on every peer.
			continue
		var place: Vector3 = (node as Node3D).global_position
		found["nodes"][str(level.get_path_to(node))] = [(node as Node3D).is_visible_in_tree(), place.x, place.y, place.z]
	for node: Node in bot.get_tree().get_nodes_in_group(&"stateful"):
		if level.is_ancestor_of(node):
			found["states"][str(level.get_path_to(node))] = JSON.stringify(node.call(&"get_state"))
	return found


func _write_dump() -> void:
	FileAccess.open(bot.out + "/dump.json", FileAccess.WRITE).store_string(JSON.stringify(_dump()))


## The newcomer's level against the host's: what stands elsewhere, is shown or not, or is in another state.
func _compare(which: String) -> void:
	var theirs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(bot.out + "/dump.json"))
	var mine: Dictionary = JSON.parse_string(JSON.stringify(_dump()))
	var different: PackedStringArray = []
	for path: String in mine["nodes"]:
		var a: Array = mine["nodes"][path]
		if not theirs["nodes"].has(path):
			different.append("MISSING there: " + path)
			continue
		var b: Array = theirs["nodes"][path]
		var parent: String = path.get_base_dir()
		var off: float = Vector3(a[1], a[2], a[3]).distance_to(Vector3(b[1], b[2], b[3]))
		var was_parent: bool = parent != "" and different.size() > 0 and Array(different).any(func(line: String) -> bool: return line.contains(" " + parent + " "))
		if (a[0] != b[0] or (off > NOT_SAME and a[0])) and not was_parent:
			different.append("DIFF %s host %s there %s (%.1f m)" % [path + " ", a, b, off])
	for path: String in mine["states"]:
		if mine["states"][path] != theirs["states"].get(path):
			different.append("STATE %s host %s there %s" % [path, str(mine["states"][path]).left(160), str(theirs["states"].get(path)).left(160)])
	bot.log_("%s: %d differences, objective %s / %s" % [which, different.size(), mine["notes"], theirs["notes"]])
	for line: String in different.slice(0, MOST_SHOWN):
		bot.log_("  " + line)


# ---- the developer panel's jumps -------------------------------------------------------------------------------------

func jumps() -> void:
	bot.main.call(&"_start_story")
	for menu: Node in bot.main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	await bot.wait(8.0)
	for save: Dictionary in DevJumps.all():
		var id: String = str(save["checkpoint_id"])
		bot.main.call(&"_dev_checkpoint", save)
		await bot.wait(1.0)
		await bot.wait_for(func() -> bool: return not (bot.main.get_node(^"UI/Loading") as Control).visible, 90.0, id)
		await bot.wait(3.0)
		var me: Player = bot.player()
		var off: float = me.global_position.distance_to(CheckpointService.spawn_of(save)) if me != null else -1.0
		_check("jump %s" % id, me != null and not me.is_dead and off < 60.0, "%.0f m from its place, phase %s" % [off, bot.story().get(&"phase")])
		bot.shot("jump_" + id)


# ---- pictures of the new screens -------------------------------------------------------------------------------------

const LANGUAGES: Array[String] = ["en", "ru"]


## The main menu with a saved run, its checkpoint list, the pause menu, the list for the host and for a guest, the
## developer panel. Start with `-- --dev` too for the line with the keys.
func pictures() -> void:
	_save_a_run()
	for old: Node in bot.main.find_children("*", "MainMenu", true, false):
		(old as MainMenu).dismiss()
	await bot.wait(1.0)
	bot.main.call(&"_leave_to_main_menu")
	await bot.wait(3.0)
	var menu: MainMenu = bot.main.find_children("*", "MainMenu", true, false)[0] as MainMenu
	await _both("main_menu")
	menu.call(&"_open_checkpoints")
	await _both("main_menu_list")
	menu.call(&"_close_checkpoints")
	bot.click("MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside")
	await bot.wait(5.0)
	await _both("in_game")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await bot.wait(0.3)
	var pause: PauseMenu = bot.main.get_node(^"%PauseMenu") as PauseMenu
	await _both("pause")
	CheckpointService.current.history.began = 1
	for save: Dictionary in DevJumps.all().slice(0, 9):
		CheckpointService.current.history.add(save)
	pause.call(&"_open_checkpoints")
	await _both("pause_list_host")
	var list: CheckpointList = pause.get(&"_checkpoints") as CheckpointList
	list.open(CheckpointService.current.history, false)
	await _both("pause_list_guest")
	pause.call(&"_close_checkpoints")
	for character: int in range(1, PlayerRegistry.MAX_PLAYERS):
		Net.registry.entries[100 + character] = {"character": character, "ready": true}
	Net.registry_changed.emit()
	await _both("pause_with_players")
	pause.call(&"_open_players")
	(pause.get(&"_players") as PlayerList).open(Net.registry, {101: "A long account name of a friend", 102: "UI_QUIT"} as Dictionary[int, String])
	await _both("pause_players")
	for character: int in range(1, PlayerRegistry.MAX_PLAYERS):
		Net.registry.entries.erase(100 + character)
	Net.registry_changed.emit()
	pause.call(&"_resume")
	await bot.wait(0.3)
	(bot.main.get_node(^"DevPanel") as DevPanel).show_panel(true)
	await _both("dev_panel")
	(bot.main.get_node(^"DevPanel") as DevPanel).show_panel(false)
	await bot.wait(0.3)
	await bot.tap_key(KEY_F4)
	await _both("dev_fly")
	await bot.tap_key(KEY_F4)


func _both(name: String) -> void:
	for code: String in LANGUAGES:
		Settings.choose_language(code)
		await bot.wait(0.3)
		bot.shot("%s_%s" % [name, code])
		await bot.wait(0.2)


## A run that has come as far as the farm.
func _save_a_run() -> void:
	var history: CheckpointHistory = CheckpointHistory.new()
	history.began = 1
	for save: Dictionary in DevJumps.all():
		history.add(save)
		if save["checkpoint_id"] == "cp2_3":
			SaveData.write(save)
			break
	history.write()
