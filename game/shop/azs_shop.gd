class_name AzsShop
extends Node3D
## The shop of the petrol station on the riverside map (the owner's lists of 2026-12-21 and 2026-12-22). Coming up to the
## counter opens the till's menu (ShopMenu): the goods of ShopGoods, the team's one purse. Paid for, a good is taken
## from its own shelf, one press of E at a time, never more than was paid for. The host keeps the book (ShopLedger),
## checks every request and sends the book to everybody; the shelves show what is left. The goods themselves are
## ordinary WorldItems, built shut away (dormant) on every peer and let out one by one into the hands that paid.
## Built under the map's station node, in the model's own coordinates (as CashierNpc).

## Where the customer stands at the counter (model coordinates, flat), and how near opens the menu.
const COUNTER_SPOT: Vector3 = Vector3(1580.2, 9.2, -98.9)
const MENU_REACH: float = 1.5
## A request to pay counts only this near the counter (the host's check).
const PAY_REACH: float = 3.5
## Each good's place: the surface it lies on (model coordinates), the way its row runs, and the size of the box E aims at.
const SHELVES: Dictionary[int, Array] = {
	ShopGoods.Good.SODA: [Vector3(1575.99, 10.26, -106.26), Vector3.RIGHT, Vector3(0.42, 0.16, 0.22)],
	ShopGoods.Good.CHOCOLATE: [Vector3(1580.0, 10.19, -99.5), Vector3.RIGHT, Vector3(0.48, 0.08, 0.16)],
	ShopGoods.Good.ENERGY: [Vector3(1574.95, 10.26, -106.26), Vector3.RIGHT, Vector3(0.3, 0.2, 0.16)],
	ShopGoods.Good.BATTERY: [Vector3(1582.35, 10.19, -99.35), Vector3.RIGHT, Vector3(0.3, 0.16, 0.18)],
	# The side wing of the counter, facing the shop floor: seeds next to the chocolates, then firecrackers, then flares.
	ShopGoods.Good.SEEDS: [Vector3(1580.15, 10.19, -100.2), Vector3.RIGHT, Vector3(0.45, 0.14, 0.12)],
	ShopGoods.Good.FIRECRACKER: [Vector3(1580.15, 10.19, -100.8), Vector3.RIGHT, Vector3(0.32, 0.08, 0.2)],
	ShopGoods.Good.FLARE: [Vector3(1580.15, 10.19, -101.3), Vector3.RIGHT, Vector3(0.3, 0.06, 0.28)],
	# The dog food sacks on the low crate by the stacks of bottled water.
	ShopGoods.Good.DOG_FOOD: [Vector3(1581.8, 9.6, -105.07), Vector3.RIGHT, Vector3(0.5, 0.26, 0.12)],
	ShopGoods.Good.WATER: [Vector3(1575.47, 10.26, -106.26), Vector3.RIGHT, Vector3(0.44, 0.22, 0.16)],
	ShopGoods.Good.TAPE: [Vector3(1581.95, 10.19, -99.35), Vector3.RIGHT, Vector3(0.24, 0.12, 0.12)],
	ShopGoods.Good.FLASHLIGHT: [Vector3(1581.55, 10.19, -99.35), Vector3.RIGHT, Vector3(0.36, 0.08, 0.2)],
}
const POOL_DEPTH: float = 0.4

## Every peer: the till's book as the host last sent it.
var ledger: ShopLedger = ShopLedger.new()
var shelves: Dictionary[int, ShopShelf] = {}
var menu: ShopMenu
## Host: the senior man rings the till when a basket is paid (may be null in a test).
var cashier: CashierNpc

var _pools: Dictionary[int, Array] = {}
var _near_counter: bool = false
## A scene began while the menu was open: it noted the menu's lock as the player's own and gives it back at its end.
var _unlock_after_scene: bool = false


## The shop under the map's `station` node; `till_man` rings up the sales.
static func create(station: Node3D, till_man: CashierNpc) -> AzsShop:
	var shop: AzsShop = AzsShop.new()
	shop.name = "Shop"
	shop.cashier = till_man
	station.add_child(shop)
	return shop


func _exit_tree() -> void:
	if is_instance_valid(menu):
		menu.queue_free()


func _ready() -> void:
	add_to_group(&"stateful")
	for good: int in ShopGoods.ALL:
		_build_good(good)
	multiplayer.peer_connected.connect(_send_book)
	_shut_pools.call_deferred()


func _build_good(good: int) -> void:
	var spec: Array = SHELVES[good]
	var surface: Vector3 = spec[0]
	var size: Vector3 = spec[2]
	var shelf: ShopShelf = ShopShelf.build(self, good, surface + Vector3.UP * size.y / 2.0, spec[1] as Vector3, size, ShopGoods.STOCK[good as ShopGoods.Good])
	shelf.get_node(^"Interactable").set(&"prompt_key", "SHOP_TAKE_%d" % good)
	shelf.take_requested.connect(take.bind(good))
	shelves[good] = shelf
	var pool: Array[WorldItem] = []
	var data: ItemData = ShopGoods.data(good)
	for index: int in ShopGoods.STOCK[good as ShopGoods.Good]:
		pool.append(Graybox.item(self, "Stock%d_%d" % [good, index], data, surface + Vector3.UP * (data.size.y / 2.0 + 0.01)))
	_pools[good] = pool


## Every peer: goods not taken yet stay shut away (they show only as the shelf's row).
func _shut_pools() -> void:
	_apply_out(_out_counts())


func _process(_delta: float) -> void:
	var player: Player = _own_player()
	if is_instance_valid(menu) and CutscenePlayer.is_any_running():
		_unlock_after_scene = true
	elif _unlock_after_scene and not CutscenePlayer.is_any_running():
		_unlock_after_scene = false
		if player != null and player.vehicle == null and not is_instance_valid(menu):
			player.input_locked = false
	var near: bool = player != null and not player.is_dead and player.vehicle == null and is_at_counter(player.global_position)
	# Opens on stepping up to the counter; closed by the player, it opens again on the next coming up.
	if near and not _near_counter and not is_instance_valid(menu) and not player.input_locked and not CutscenePlayer.is_any_running():
		menu = ShopMenu.create(self, player)
	_near_counter = near


## Is a place in the world near enough the counter for the menu?
func is_at_counter(world: Vector3, reach: float = MENU_REACH) -> bool:
	var spot: Vector3 = to_global(COUNTER_SPOT)
	return Vector2(world.x - spot.x, world.z - spot.z).length() <= reach and absf(world.y - spot.y) < 2.0


## A peer pays for a basket (counts follow ShopGoods.ALL).
@rpc("any_peer", "call_local", "reliable")
func request_buy(counts: PackedInt32Array) -> void:
	if not multiplayer.is_server():
		return
	var player: Player = _sender()
	if player == null or player.is_dead or not is_at_counter(player.global_position, PAY_REACH):
		return
	var problem: String = ledger.buy(player.character, counts)
	if problem != "":
		player.show_message(problem)
		return
	player.show_message("SHOP_PAID")
	if cashier != null and is_instance_valid(cashier) and not cashier.is_busy():
		cashier.ring_up()
	_publish()


## Host: a player pressed E at the shelf of `good`.
func take(player: Player, good: int) -> void:
	if not multiplayer.is_server() or player == null or player.is_dead:
		return
	var character: int = player.character
	if ledger.owed(character, good) <= 0:
		player.show_message("SHOP_PAY_FIRST")
		return
	var index: int = ShopGoods.STOCK[good as ShopGoods.Good] - ledger.on_shelf(good)
	var item: WorldItem = (_pools[good] as Array)[index] as WorldItem if index < (_pools[good] as Array).size() else null
	if item == null:
		return
	if not has_room(player.inventory.model, item.data.is_heavy):
		player.show_message("MSG_HANDS_FULL")
		return
	ledger.take(character, good)
	_publish()
	item.set_dormant(false)
	item.release(shelves[good].global_position, Vector3.ZERO)
	player.inventory.pick_up(item)


## Whether an inventory has room for one more thing (tried on a copy).
static func has_room(model: InventoryModel, heavy: bool) -> bool:
	return model.copy().add("trial", heavy)


## How many of each good have left the shelves (in ShopGoods.ALL order).
func _out_counts() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for good: int in ShopGoods.ALL:
		out.append(ShopGoods.STOCK[good as ShopGoods.Good] - ledger.on_shelf(good))
	return out


## Host: the book goes to everybody.
func _publish() -> void:
	_apply_book.rpc(ledger.get_state())


func _send_book(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_book.rpc_id(peer_id, ledger.get_state())


@rpc("authority", "call_local", "reliable")
func _apply_book(state: Dictionary) -> void:
	if not multiplayer.is_server():
		ledger.set_state(state)
	_apply_out(_out_counts())
	if is_instance_valid(menu):
		menu.refresh()


## Every peer: the shelves show what is left; goods not yet taken stay shut away. A taken one is let out here too, so
## that it is out on every peer before the host moves it into the hands.
func _apply_out(out: PackedInt32Array) -> void:
	for slot: int in ShopGoods.ALL.size():
		var good: int = ShopGoods.ALL[slot]
		var pool: Array = _pools[good]
		var gone: int = out[slot] if slot < out.size() else 0
		for index: int in pool.size():
			var item: WorldItem = pool[index] as WorldItem
			if is_instance_valid(item) and index >= gone:
				item.set_dormant(true)
			elif is_instance_valid(item) and index < gone and item.dormant:
				item.set_dormant(false)
		shelves[good].show_count(ShopGoods.STOCK[good as ShopGoods.Good] - gone)


func get_state() -> Dictionary:
	return {"book": ledger.get_state()}


## Host (a checkpoint): the book as it was; the taken goods are put back by their own saved state.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var book: Variant = state.get("book")
	ledger.set_state(book as Dictionary if book is Dictionary else {})
	_publish()


## The local player's money, paid-for and taken rows (for the menu).
func own_character() -> int:
	var player: Player = _own_player()
	return player.character if player != null else 0


func _sender() -> Player:
	var from: int = multiplayer.get_remote_sender_id()
	if from == 0:
		from = multiplayer.get_unique_id()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == from:
			return player
	return null


func _own_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null
