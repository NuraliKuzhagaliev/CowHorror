extends VehTestBase
## Canister litres, the siphon, repair points with real holds (M11, M13).

const HOSE: ItemData = preload("res://game/items/data/hose.tres")
const EMPTY: ItemData = preload("res://game/items/data/canister_empty.tres")
const JACK: ItemData = preload("res://game/items/data/jack.tres")


func test_a_fuel_can_keeps_its_litres_and_saves_them() -> void:
	var item: WorldItem = autofree(Graybox.item(self, "Can", load("res://game/items/data/canister.tres") as ItemData, Vector3.ZERO))
	var can: FuelCan = FuelCan.attach(item, 10.0)
	assert_eq(FuelCan.litres_of(item), 10.0)
	assert_eq(can.draw(3.5), 3.5)
	assert_almost_eq(can.litres, 6.5, 0.0001)
	assert_eq(can.draw(100.0), 6.5, "never more than there is")
	assert_eq(can.litres, 0.0)
	can.set_state({"litres": 6.0})
	assert_eq(can.litres, 6.0)
	can.set_state({"litres": "junk"})
	assert_eq(can.litres, 6.0)
	assert_true(can.is_in_group(&"stateful"))
	assert_eq(FuelCan.attach(item, 2.0), can, "attaching twice only sets the litres")
	assert_eq(can.litres, 2.0)
	assert_eq(FuelCan.litres_of(null), 0.0)


func _siphon_setup() -> Array:
	var player: Player = make_player()
	player.global_position = Vector3(0, 0, 0)
	var point: SiphonPoint = SiphonPoint.build(self, "Siphon", Vector3(0, 0.5, -1.5), Vector3(1, 0.3, -2))
	autofree(point)
	point.seconds = 0.4
	return [player, point]


func test_the_siphon_needs_the_hose_and_an_empty_canister() -> void:
	var made: Array = _siphon_setup()
	var player: Player = made[0] as Player
	var point: SiphonPoint = made[1] as SiphonPoint
	await wait_physics_frames(2)
	watch_signals(point)
	assert_false(point.check(player), "nothing in the hands")
	autofree(Graybox.item(self, "Hose", HOSE, Vector3.ZERO)).take(player)
	assert_false(point.check(player), "a hose but no canister")
	autofree(Graybox.item(self, "Empty", EMPTY, Vector3.ZERO)).take(player)
	assert_true(point.check(player))


func test_a_complete_siphon_uses_the_empty_and_leaves_6_litres_once() -> void:
	var made: Array = _siphon_setup()
	var player: Player = made[0] as Player
	var point: SiphonPoint = made[1] as SiphonPoint
	var hose: WorldItem = autofree(Graybox.item(self, "Hose", HOSE, Vector3.ZERO))
	hose.take(player)
	var empty: WorldItem = autofree(Graybox.item(self, "Empty", EMPTY, Vector3.ZERO))
	empty.take(player)
	await wait_physics_frames(2)
	watch_signals(point)
	point.interactable().set_holding(player, true)
	await wait_seconds(0.9)
	assert_signal_emitted(point, "siphoned")
	assert_eq(empty.state, WorldItem.State.CONSUMED)
	assert_ne(hose.state, WorldItem.State.CONSUMED, "the hose stays")
	var got: WorldItem = get_node_or_null("SiphonedCanister") as WorldItem
	assert_not_null(got)
	assert_almost_eq(FuelCan.litres_of(got), 6.0, 0.001)
	assert_true(point.is_dry)
	assert_false(point.check(player), "once only")
	assert_true(point.get_state()["dry"])
	point.is_dry = false
	point.set_state({"dry": true})
	assert_true(point.is_dry)


func test_a_drained_canister_in_the_hands_counts_as_empty() -> void:
	var made: Array = _siphon_setup()
	var player: Player = made[0] as Player
	var point: SiphonPoint = made[1] as SiphonPoint
	autofree(Graybox.item(self, "Hose", HOSE, Vector3.ZERO)).take(player)
	var can: WorldItem = autofree(Graybox.item(self, "Big", load("res://game/items/data/canister.tres") as ItemData, Vector3.ZERO))
	FuelCan.attach(can, 0.0)
	can.take(player)
	assert_true(point.check(player))
	FuelCan.litres_of(can)
	FuelCan.of(can).set_litres(3.0)
	assert_false(point.check(player), "a can with petrol is not empty")


func _point(seconds: float, assisted: bool) -> RepairPoint:
	var point: RepairPoint = RepairPoint.new()
	point.prompt_key = "VEH_PROMPT_START"
	point.seconds = seconds
	point.assisted = assisted
	point.position = Vector3(0, 0.5, -1.5)
	add_child_autofree(point)
	return point


func test_a_hold_completes_with_the_right_item_in_the_slots() -> void:
	var player: Player = make_player()
	var point: RepairPoint = _point(0.5, false)
	point.needs_in_slots = JACK
	var ticks: Array[int] = [0]
	point.completed.connect(func(_p: Player) -> void: ticks[0] += 1)
	await wait_physics_frames(2)
	point.interactable().set_holding(player, true)
	await wait_seconds(0.9)
	assert_eq(ticks[0], 0, "no jack: the hold is let go at once")
	autofree(Graybox.item(self, "Jack", JACK, Vector3.ZERO)).take(player)
	point.interactable().set_holding(player, true)
	await wait_seconds(0.9)
	assert_eq(ticks[0], 1)


func test_the_hand_need_is_not_met_by_a_pocketed_item() -> void:
	var player: Player = make_player()
	var point: RepairPoint = _point(0.3, false)
	point.needs_in_hands = JACK
	var other: WorldItem = autofree(Graybox.item(self, "Bottle", load("res://game/items/data/bottle.tres") as ItemData, Vector3.ZERO))
	other.take(player)
	autofree(Graybox.item(self, "Jack", JACK, Vector3.ZERO)).take(player)
	assert_false(point.check(player), "the bottle is in the hand, the jack in the backpack")
	assert_true(player.inventory.model.take_out(player.inventory.model.backpack[0]))
	assert_true(point.check(player))


func test_the_order_hook_blocks_a_step() -> void:
	var player: Player = make_player()
	var point: RepairPoint = _point(0.3, false)
	var open: Array[bool] = [false]
	point.may_start = func(_p: Player) -> bool: return open[0]
	var done: Array[int] = [0]
	point.completed.connect(func(_p: Player) -> void: done[0] += 1)
	await wait_physics_frames(2)
	point.interactable().set_holding(player, true)
	await wait_seconds(0.6)
	assert_eq(done[0], 0)
	open[0] = true
	point.interactable().set_holding(player, true)
	await wait_seconds(0.6)
	assert_eq(done[0], 1)


func test_an_assisted_hold_with_two_players_takes_half_the_time() -> void:
	var one: Player = make_player(1)
	var two: Player = make_player(2)
	one.global_position = Vector3(-0.4, 0, 0)
	two.global_position = Vector3(0.4, 0, 0)
	var point: RepairPoint = _point(2.0, true)
	var done: Array[int] = [0]
	point.completed.connect(func(_p: Player) -> void: done[0] += 1)
	await wait_physics_frames(2)
	point.interactable().set_holding(one, true)
	await wait_seconds(1.3)
	assert_eq(done[0], 0, "alone it takes 2 s")
	point.interactable().set_holding(two, true)
	await wait_seconds(0.6)
	assert_eq(done[0], 1, "the second pair of hands halves what is left")


func test_an_unassisted_point_ignores_the_second_player() -> void:
	var one: Player = make_player(1)
	var two: Player = make_player(2)
	var point: RepairPoint = _point(1.5, false)
	var done: Array[int] = [0]
	point.completed.connect(func(_p: Player) -> void: done[0] += 1)
	await wait_physics_frames(2)
	point.interactable().set_holding(one, true)
	point.interactable().set_holding(two, true)
	await wait_seconds(1.0)
	assert_eq(done[0], 0)


func test_walking_away_breaks_the_hold() -> void:
	var player: Player = make_player()
	var point: RepairPoint = _point(1.0, false)
	var done: Array[int] = [0]
	point.completed.connect(func(_p: Player) -> void: done[0] += 1)
	await wait_physics_frames(2)
	point.interactable().set_holding(player, true)
	await wait_seconds(0.3)
	player.global_position = Vector3(0, 0, 8)
	await wait_seconds(1.5)
	assert_eq(done[0], 0)


func test_items_get_their_state_node_by_themselves_on_every_peer() -> void:
	VehItems.ensure_hook(get_tree())
	var gun: WorldItem = autofree(Graybox.item(self, "KitGun", load("res://game/items/data/shotgun.tres") as ItemData, Vector3.ZERO))
	var big: WorldItem = autofree(Graybox.item(self, "KitCan", load("res://game/items/data/canister.tres") as ItemData, Vector3.ZERO))
	var small: WorldItem = autofree(Graybox.item(self, "KitSmall", load("res://game/items/data/petrol_can_small.tres") as ItemData, Vector3.ZERO))
	var placed: WorldItem = autofree(ShotgunState.place(self, "PlacedGun", Vector3.ZERO, 1))
	await wait_process_frames(2)
	assert_eq(ShotgunState.of(gun).loaded, 2, "the StartKit shotgun is usable, loaded with 2")
	assert_eq(FuelCan.litres_of(big), 10.0)
	assert_almost_eq(FuelCan.litres_of(small), 0.55, 0.0001)
	assert_eq(ShotgunState.of(placed).loaded, 1, "an explicit setup is not overwritten")
