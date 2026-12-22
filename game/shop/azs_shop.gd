class_name AzsShop
extends Node3D
## The shop of the petrol station on the riverside map (the owner's lists of 2026-12-21 and the script of 2026-12-22). The
## goods of ShopGoods lie on the shelves; E takes one, and it is on the team's bill (ShopLedger). The bill is paid at
## the till from the team's one purse, once somebody is there to take the money (`open_till`): coming up to the counter
## opens the till's menu (ShopMenu). What has not been paid for never leaves the shop: outside it is found back on its
## shelf. The host keeps the book, checks every request and sends the book to everybody. The goods themselves are
## ordinary WorldItems, built shut away (dormant) on every peer and let out one by one into the hands that take them.
## Built under the map's station node, in the model's own coordinates (as CashierNpc).

## Host: the whole bill has been paid.
signal paid(player: Player)

## Where the customer stands at the counter (model coordinates, flat), and how near opens the menu.
const COUNTER_SPOT: Vector3 = Vector3(1580.6, 9.2, -98.4)
const MENU_REACH: float = 1.5
## A request at the till counts only this near the counter (the host's check).
const PAY_REACH: float = 2.5
## Each good's place: the surface it lies on (model coordinates, the artist's `pickup_azs_*` where he has one), the way
## its row runs, and the size of the box E aims at (along the row, up, across).
const SHELVES: Dictionary[int, Array] = {
	ShopGoods.Good.SODA: [Vector3(1574.95, 10.26, -106.26), Vector3.RIGHT, Vector3(0.42, 0.16, 0.22)],
	ShopGoods.Good.CHOCOLATE: [Vector3(1580.3, 10.18, -99.6), Vector3.RIGHT, Vector3(0.48, 0.08, 0.16)],
	ShopGoods.Good.ENERGY: [Vector3(1575.8, 10.26, -106.16), Vector3.RIGHT, Vector3(0.34, 0.2, 0.16)],
	ShopGoods.Good.BATTERY: [Vector3(1582.35, 10.19, -99.35), Vector3.RIGHT, Vector3(0.3, 0.16, 0.18)],
	# The side wing of the counter, facing the shop floor: seeds next to the chocolates, then firecrackers, then flares.
	ShopGoods.Good.SEEDS: [Vector3(1580.15, 10.19, -100.2), Vector3.RIGHT, Vector3(0.45, 0.14, 0.12)],
	ShopGoods.Good.FIRECRACKER: [Vector3(1580.15, 10.19, -100.8), Vector3.RIGHT, Vector3(0.32, 0.08, 0.2)],
	ShopGoods.Good.FLARE: [Vector3(1580.15, 10.19, -101.3), Vector3.RIGHT, Vector3(0.3, 0.06, 0.28)],
	# On the shelves in the middle of the hall, seen from the counter's side.
	ShopGoods.Good.DOG_FOOD: [Vector3(1573.1, 10.8, -100.64), Vector3.FORWARD, Vector3(0.5, 0.26, 0.16)],
	ShopGoods.Good.WATER: [Vector3(1576.4, 10.26, -106.23), Vector3.RIGHT, Vector3(0.44, 0.26, 0.2)],
	ShopGoods.Good.TAPE: [Vector3(1575.72, 10.8, -101.05), Vector3.FORWARD, Vector3(0.36, 0.14, 0.14)],
	ShopGoods.Good.FLASHLIGHT: [Vector3(1583.04, 10.18, -99.12), Vector3.RIGHT, Vector3(0.36, 0.1, 0.24)],
}
## The artist's own copies of the goods (`pickup_azs_*`): ours lie there instead. His notes stay, they are read where
## they are: mesh name -> title and text of the note.
const PICKUPS: String = "pickup_azs_*"
const NOTES: Dictionary[String, Array] = {
	"pickup_azs_note_cashier": ["ITEM_NOTE_CASHIER", "ITEM_TEXT_NOTE_CASHIER"],
	"pickup_azs_note_missing": ["ITEM_NOTE_MISSING", "ITEM_TEXT_NOTE_MISSING"],
}
## The inside of the shop in its own frame (YardProps.shop_frame): x along its front, y up, z out of the door.
const INSIDE: AABB = AABB(Vector3(-7.4, -1.0, -4.9), Vector3(14.8, 5.0, 9.8))
## How often the host looks whether something unpaid has gone out.
const WATCH_EVERY: float = 0.4

## Every peer: the till's book as the host last sent it, and whether there is somebody to take the money.
var ledger: ShopLedger = ShopLedger.new()
var is_till_open: bool = false
var shelves: Dictionary[int, ShopShelf] = {}
var menu: ShopMenu
## Host: the senior man rings the till when the bill is paid (may be null in a test).
var cashier: CashierNpc

var _pools: Dictionary[int, Array] = {}
var _near_counter: bool = false
var _watch_clock: float = 0.0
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
	for node: Node in get_parent().find_children(PICKUPS, "MeshInstance3D", true, false):
		if NOTES.has(String(node.name)):
			_build_note(node as MeshInstance3D)
		else:
			(node as MeshInstance3D).visible = false
	multiplayer.peer_connected.connect(_send_book)
	_show_book.call_deferred()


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


## The artist's sheet of paper can be read where it hangs or stands.
func _build_note(sheet: MeshInstance3D) -> void:
	var note: NoteSheet = NoteSheet.new()
	note.name = String(sheet.name).trim_prefix("pickup_azs_").to_pascal_case()
	note.title_key = NOTES[String(sheet.name)][0]
	note.text_key = NOTES[String(sheet.name)][1]
	note.collision_layer = WorldItem.LAYER
	note.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = sheet.get_aabb().size.max(Vector3(0.18, 0.18, 0.08))
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = sheet.get_aabb().get_center()
	note.add_child(shape)
	Graybox.add_interactable(note, "PROMPT_READ")
	add_child(note)
	note.global_transform = sheet.global_transform.orthonormalized()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_watch_clock -= delta
	if _watch_clock <= 0.0:
		_watch_clock = WATCH_EVERY
		_watch_the_door()


func _process(_delta: float) -> void:
	var player: Player = _own_player()
	if is_instance_valid(menu) and CutscenePlayer.is_any_running():
		_unlock_after_scene = true
	elif _unlock_after_scene and not CutscenePlayer.is_any_running():
		_unlock_after_scene = false
		if player != null and player.vehicle == null and not is_instance_valid(menu):
			player.input_locked = false
	var near: bool = (is_till_open and ledger.bill() > 0 and player != null and not player.is_dead and player.vehicle == null
		and is_at_counter(player.global_position))
	# Opens on stepping up to the counter; closed by the player, it opens again on the next coming up.
	if near and not _near_counter and not is_instance_valid(menu) and not player.input_locked and not CutscenePlayer.is_any_running():
		menu = ShopMenu.create(self, player)
	_near_counter = near


## Is a place in the world near enough the counter for the menu?
func is_at_counter(world: Vector3, reach: float = MENU_REACH) -> bool:
	var spot: Vector3 = to_global(COUNTER_SPOT)
	return Vector2(world.x - spot.x, world.z - spot.z).length() <= reach and absf(world.y - spot.y) < 2.0


## Is a place in the world inside the shop's walls?
func is_inside(world: Vector3) -> bool:
	return INSIDE.has_point(YardProps.shop_frame().affine_inverse() * to_local(world))


# ---- the host ---------------------------------------------------------------------------------------------

## Host: somebody stands at the till from now on (or nobody does).
func open_till(on: bool) -> void:
	is_till_open = on
	_publish()


## Host: a player pressed E at the shelf of `good`.
func take(player: Player, good: int) -> void:
	if not multiplayer.is_server() or player == null or player.is_dead:
		return
	var slot: int = ShopGoods.ALL.find(good as ShopGoods.Good)
	var problem: String = ledger.refusal(slot)
	if problem != "":
		player.show_message(problem)
		return
	if not has_room(player.inventory.model, ShopGoods.data(good).is_heavy):
		player.show_message("MSG_BACKPACK_FULL")
		return
	var item: WorldItem = _pools[good][ledger.take(slot)] as WorldItem
	_publish()
	item.release(shelves[good].global_position, Vector3.ZERO)
	player.inventory.pick_up(item)


## Whether an inventory has room for one more thing (tried on a copy).
static func has_room(model: InventoryModel, heavy: bool) -> bool:
	return model.copy().add("trial", heavy)


## A peer pays the bill.
@rpc("any_peer", "call_local", "reliable")
func request_pay() -> void:
	var player: Player = _customer()
	if player == null:
		return
	var problem: String = ledger.pay()
	if problem != "":
		player.show_message(problem)
		return
	player.show_message("SHOP_PAID")
	if cashier != null and is_instance_valid(cashier) and not cashier.is_busy():
		cashier.ring_up()
	_publish()
	paid.emit(player)


## Host: the friend settles the bill for everybody (nobody came to the till for long, or nobody is left in the shop).
## Whatever has become of the tape meanwhile, one goes onto the bill, and to one of the team.
func pay_for_all() -> void:
	if not multiplayer.is_server():
		return
	var slot: int = ShopGoods.ALL.find(ShopGoods.REQUIRED)
	var fetched: int = -1 if ledger.has_tape() else ledger.take(slot)
	if ledger.pay() != "":
		return
	_publish()
	if fetched >= 0:
		_give(_pools[ShopGoods.REQUIRED][fetched] as WorldItem, Graybox.players(get_tree()))
	paid.emit(null)


## Does this player carry something that is still on the bill?
func owes(player: Player) -> bool:
	for slot: int in ShopGoods.ALL.size():
		var pool: Array = _pools[ShopGoods.ALL[slot]]
		for index: int in pool.size():
			var item: WorldItem = pool[index] as WorldItem
			if (ledger.where(slot, index) == ShopLedger.Where.UNPAID and item.state == WorldItem.State.HELD
					and item.holder_id == player.get_multiplayer_authority()):
				return true
	return false


## Host: for so many seconds nothing is put back on its shelf (the cashier is about to catch whoever runs with it).
func look_away(seconds: float) -> void:
	_watch_clock = seconds


## Host: the paid tape lies about somewhere (dropped, or its carrier died or left) and nobody living has one: it goes to
## one of `team`. True when it had to.
func hand_over_tape(team: Array[Player]) -> bool:
	if not multiplayer.is_server() or team.is_empty():
		return false
	if team.any(func(player: Player) -> bool: return ItemCatalog.carried(player, ItemCatalog.TAPE) != null):
		return false
	var slot: int = ShopGoods.ALL.find(ShopGoods.REQUIRED)
	var pool: Array = _pools[ShopGoods.REQUIRED]
	for index: int in pool.size():
		var item: WorldItem = pool[index] as WorldItem
		if ledger.where(slot, index) == ShopLedger.Where.PAID and item.state == WorldItem.State.IN_WORLD:
			_give(item, team)
			return true
	return false


## Host: the team has left the shop for good: what gets lost from now on comes back to `at` (world), not to its shelf.
func move_home(at: Vector3) -> void:
	for pool: Array in _pools.values():
		for item: WorldItem in pool:
			item.home = at


## Into the hands of the first who has room; with all full, the first puts something down for it.
func _give(item: WorldItem, team: Array[Player]) -> void:
	if team.is_empty():
		return
	var to: Player = team[0]
	for player: Player in team:
		if has_room(player.inventory.model, item.data.is_heavy):
			to = player
			break
	if not has_room(to.inventory.model, item.data.is_heavy):
		var things: Array[WorldItem] = to.inventory.backpack_items()
		if not things.is_empty():
			things[0].release(to.global_position + Vector3.UP * 0.6, Vector3.ZERO)
	item.release(to.global_position + Vector3.UP * 0.6, Vector3.ZERO)
	to.inventory.pick_up(item)


## A peer at the till gives one of the unpaid goods back.
@rpc("any_peer", "call_local", "reliable")
func request_put_back(slot: int) -> void:
	var player: Player = _customer()
	if player == null or slot < 0 or slot >= ShopGoods.ALL.size():
		return
	var tape: bool = ShopGoods.ALL[slot] == ShopGoods.REQUIRED
	if tape and ledger.count(slot, ShopLedger.Where.PAID) + ledger.count(slot, ShopLedger.Where.UNPAID) <= 1:
		player.show_message(ShopLedger.ERR_NO_TAPE)
		return
	var pool: Array = _pools[ShopGoods.ALL[slot]]
	for index: int in pool.size():
		if _put_back(slot, index):
			_publish()
			return
	player.show_message("SHOP_ERR_USED")


## The living player at the counter who sent this request, when the till takes one now; else null.
func _customer() -> Player:
	if not multiplayer.is_server() or not is_till_open:
		return null
	var player: Player = _sender()
	return player if player != null and not player.is_dead and is_at_counter(player.global_position, PAY_REACH) else null


## An unpaid thing that is still whole goes back (what was eaten or burnt stays on the bill).
func _put_back(slot: int, index: int) -> bool:
	var item: WorldItem = _pools[ShopGoods.ALL[slot]][index] as WorldItem
	if item.state == WorldItem.State.CONSUMED or item.is_burning() or not ledger.put_back(slot, index):
		return false
	if item.charge < 1.0:
		# The next one buys a full flashlight.
		item._apply_charge.rpc(1.0)
	return true


## Nothing unpaid goes out of the shop, in hands, in a backpack or through the air.
func _watch_the_door() -> void:
	var changed: bool = false
	for slot: int in ShopGoods.ALL.size():
		if ledger.count(slot, ShopLedger.Where.UNPAID) == 0:
			continue
		var pool: Array = _pools[ShopGoods.ALL[slot]]
		for index: int in pool.size():
			var item: WorldItem = pool[index] as WorldItem
			if ledger.where(slot, index) != ShopLedger.Where.UNPAID:
				continue
			# Eaten between the shelves once the cashier is there: he takes the money for it at once.
			if is_till_open and ledger.purse < ShopGoods.START_PURSE and item.state == WorldItem.State.CONSUMED:
				ledger.charge(slot, index)
				changed = true
				continue
			var carrier: Player = _player_of(item.holder_id) if item.state == WorldItem.State.HELD else null
			var at: Vector3 = carrier.global_position if carrier != null else item.global_position
			if is_inside(at) or not _put_back(slot, index):
				continue
			changed = true
			if carrier != null:
				carrier.show_message("SHOP_PUT_BACK")
	if changed:
		_publish()


## Host: the book goes to everybody.
func _publish() -> void:
	_apply_book.rpc(ledger.get_state(), is_till_open)


func _send_book(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_book.rpc_id(peer_id, ledger.get_state(), is_till_open)


# ---- every peer -------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_book(state: Dictionary, till_open: bool) -> void:
	if not multiplayer.is_server():
		ledger.set_state(state)
	is_till_open = till_open
	_show_book()
	if is_instance_valid(menu):
		menu.refresh()


## The shelves show what is left; what lies there stays shut away. A taken one is let out here too, so that it is out
## on every peer before the host moves it into the hands; one that is put back leaves them here.
func _show_book() -> void:
	for slot: int in ShopGoods.ALL.size():
		var good: int = ShopGoods.ALL[slot]
		var pool: Array = _pools[good]
		for index: int in pool.size():
			var item: WorldItem = pool[index] as WorldItem
			if is_instance_valid(item):
				item.set_dormant(ledger.where(slot, index) == ShopLedger.Where.SHELF)
		shelves[good].show_count(ledger.on_shelf(slot))


func get_state() -> Dictionary:
	return {"book": ledger.get_state(), "till": is_till_open}


## Host (a checkpoint): the book as it was; the taken goods are put back by their own saved state.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var book: Variant = state.get("book")
	ledger.set_state(book as Dictionary if book is Dictionary else {})
	is_till_open = str(state.get("till", false)) == "true"
	_publish()


func _sender() -> Player:
	var from: int = multiplayer.get_remote_sender_id()
	return _player_of(from if from != 0 else multiplayer.get_unique_id())


func _own_player() -> Player:
	return _player_of(multiplayer.get_unique_id())


func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == peer:
			return player
	return null
