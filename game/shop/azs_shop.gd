class_name AzsShop
extends Node3D
## The shop of the petrol station on the riverside map (the owner's script of 2026-12-25). The
## goods of ShopGoods stand in their boxes (ShopShelf); E takes one, and it is on the team's bill (ShopLedger). The bill is paid at
## the till from the team's one purse, once somebody is there to take the money (`open_till`): each lays what they carry on
## the counter with their own hands (E, one thing at a time); when all of it lies there the till's menu opens (ShopMenu).
## What has not been paid for never leaves the shop: outside it is found back on its shelf. The host keeps the book, checks every request and sends the book to everybody. The goods themselves are
## ordinary WorldItems, built shut away (dormant) on every peer and let out one by one into the hands that take them.
## Built under the map's station node, in the model's own coordinates (as CashierNpc).

## Host: the whole bill has been paid.
signal paid(player: Player)
## Host: somebody has put a good on the counter.
signal put_down(player: Player, good: int)

## Where the customer stands at the counter (model coordinates, flat).
const COUNTER_SPOT: Vector3 = Vector3(1580.6, 9.2, -100.35)
## The till deals only with whoever is this near the counter (the host checks it too).
const PAY_REACH: float = 2.5
## The top of the counter where the goods go: E there lays the next thing down, or pays (from CounterShow.FIRST, along the
## counter's own axes: across it, up, along it to the door).
const TOP: AABB = AABB(Vector3(-0.2, -0.02, -0.12), Vector3(0.38, 0.3, 1.0))
## More than there are of any good (`code_of`).
const CODES: int = 32
const PROMPT_LAY: String = "SHOP_LAY"
const PROMPT_PAY: String = "SHOP_TO_PAY"
## Whoever goes this far from the counter has taken their things along again.
const TAKES_ALONG: float = 4.0
## Between two things laid down by one player, and from the last one to the menu (seconds).
const LAY_EVERY: float = 0.12
const MENU_AFTER: float = 0.45
## The artist's word for each good: its box is `item_box_azs_<word>`. Water and energy drinks stand behind the third door
## of the fridge (RiversideKit hangs it). His other boxes (candy, chips, juice, noodles, soda) are not for sale.
const BOXES: Dictionary[int, String] = {
	ShopGoods.Good.CHOCOLATE: "bar", ShopGoods.Good.ENERGY: "energy", ShopGoods.Good.DOG_FOOD: "dogfood",
	ShopGoods.Good.WATER: "water", ShopGoods.Good.TAPE: "tape", ShopGoods.Good.FLASHLIGHT: "flashlight",
	ShopGoods.Good.KURT: "kurt",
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
var counter: CounterShow
## Host: a thing set down on its shelf again is heard no oftener than this (seconds; good -> when next).
const PUT_BACK_EVERY: float = 0.5
var _put_back_after: Dictionary[int, float] = {}
## Host: the senior man rings the till when the bill is paid (may be null in a test).
var cashier: CashierNpc

## Every peer: what lies on the counter, in the order it was put there (`code_of`). It is still in the inventory of whoever
## laid it down: only the hand is empty.
var laid: PackedInt32Array = []

var _pools: Dictionary[int, Array] = {}
var _top: StaticBody3D
var _top_use: Interactable
## Host: when each peer may lay the next thing (seconds).
var _lays_after: Dictionary[int, float] = {}
## This player has laid something down: the menu opens when nothing is missing any more.
var _awaits_menu: bool = false
var _menu_in: float = 0.0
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
	counter = CounterShow.create(self)
	_build_top()
	multiplayer.peer_connected.connect(_send_book)
	_show_book.call_deferred()


func _build_good(good: int) -> void:
	var shelf: ShopShelf = ShopShelf.build(get_parent() as Node3D, self, good, BOXES[good])
	shelf.get_node(^"Interactable").set(&"prompt_key", "SHOP_TAKE_%d" % good)
	shelf.take_requested.connect(take.bind(good))
	shelves[good] = shelf
	var pool: Array[WorldItem] = []
	var data: ItemData = ShopGoods.data(good)
	for index: int in ShopGoods.STOCK[good as ShopGoods.Good]:
		pool.append(Graybox.item(self, "Stock%d_%d" % [good, index], data, shelf.position + Vector3.UP * (data.size.y / 2.0 + 0.01)))
	_pools[good] = pool


func _build_top() -> void:
	_top = StaticBody3D.new()
	_top.name = "CounterTop"
	_top.collision_layer = 0
	_top.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = TOP.size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	_top.add_child(shape)
	var turned: Basis = YardProps.shop_frame().basis
	_top.transform = Transform3D(turned, CounterShow.FIRST + turned * TOP.get_center())
	add_child(_top)
	_top_use = Graybox.add_interactable(_top, PROMPT_LAY)
	_top_use.is_local = true
	_top_use.hand = &"take"
	_top_use.interacted.connect(_on_top)


func _physics_process(delta: float) -> void:
	_offer_the_top()
	if not multiplayer.is_server():
		return
	_watch_clock -= delta
	if _watch_clock <= 0.0:
		_watch_clock = WATCH_EVERY
		_watch_the_door()
		if not laid.is_empty() and _take_up():
			_publish()
		# Somebody may still join: the purse is theirs too until something is paid for.
		if ledger.fit_purse(get_tree().get_nodes_in_group(&"players").size()):
			_publish()


func _process(delta: float) -> void:
	var player: Player = _own_player()
	if is_instance_valid(menu) and CutscenePlayer.is_any_running():
		_unlock_after_scene = true
	elif _unlock_after_scene and not CutscenePlayer.is_any_running():
		_unlock_after_scene = false
		if player != null and player.vehicle == null and not is_instance_valid(menu):
			player.input_locked = false
	if not _awaits_menu:
		return
	if player == null or not may_deal(player) or is_instance_valid(menu):
		_awaits_menu = false
	elif not is_missing_something():
		_menu_in -= delta
		if _menu_in <= 0.0:
			_open_menu(player)


## Does the till take something from this player now?
func may_deal(player: Player) -> bool:
	return (is_till_open and ledger.bill() > 0 and not player.is_dead and player.vehicle == null
		and is_at_counter(player.global_position))


func _open_menu(player: Player) -> void:
	_awaits_menu = false
	if not is_instance_valid(menu) and not player.input_locked and not CutscenePlayer.is_any_running():
		menu = ShopMenu.create(self, player)


## The counter can be used by whoever stands before it with something to lay down or to pay for.
func _offer_the_top() -> void:
	var player: Player = _own_player()
	var is_open: bool = player != null and may_deal(player) and not is_instance_valid(menu)
	var layer: int = WorldItem.LAYER if is_open else 0
	if _top.collision_layer != layer:
		_top.collision_layer = layer
	if is_open:
		_top_use.prompt_key = PROMPT_PAY if to_lay(player).is_empty() else PROMPT_LAY


## This player's own E on the counter.
func _on_top(player: Player) -> void:
	if to_lay(player).is_empty():
		_open_menu(player)
		return
	_awaits_menu = true
	_menu_in = MENU_AFTER
	request_lay.rpc_id(1)


## One number for one single thing of the shop.
static func code_of(slot: int, index: int) -> int:
	return slot * CODES + index


func item_of(code: int) -> WorldItem:
	var slot: int = code / CODES
	if code < 0 or slot >= ShopGoods.ALL.size() or code % CODES >= _pools[ShopGoods.ALL[slot]].size():
		return null
	return _pools[ShopGoods.ALL[slot]][code % CODES] as WorldItem


## What this player carries that is on the bill and not on the counter yet; what the hand holds comes first.
func to_lay(player: Player) -> PackedInt32Array:
	var found: PackedInt32Array = []
	for code: int in _unpaid_in_hands():
		var item: WorldItem = item_of(code)
		if item.holder_id == player.get_multiplayer_authority():
			if item == player.inventory.held_item():
				found.insert(0, code)
			else:
				found.append(code)
	return found


## Somebody still carries a thing that is on the bill and not on the counter.
func is_missing_something() -> bool:
	return not _unpaid_in_hands().is_empty()


func _unpaid_in_hands() -> PackedInt32Array:
	var found: PackedInt32Array = []
	for slot: int in ShopGoods.ALL.size():
		if ledger.count(slot, ShopLedger.Where.UNPAID) == 0:
			continue
		var pool: Array = _pools[ShopGoods.ALL[slot]]
		for index: int in pool.size():
			if (ledger.where(slot, index) == ShopLedger.Where.UNPAID and not laid.has(code_of(slot, index))
					and (pool[index] as WorldItem).state == WorldItem.State.HELD):
				found.append(code_of(slot, index))
	return found


## Is a place in the world near enough the counter?
func is_at_counter(world: Vector3, reach: float = PAY_REACH) -> bool:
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
	if problem == "" and not has_room(player.inventory.model, ShopGoods.data(good).is_heavy):
		problem = "MSG_BACKPACK_FULL"
	if problem != "":
		player.show_message(problem)
		var now: float = GameClock.msec() / 1000.0
		if now >= _put_back_after.get(good, 0.0):
			_put_back_after[good] = now + PUT_BACK_EVERY
			_apply_put_back.rpc(good)
		return
	var shelf: ShopShelf = shelves[good]
	var index: int = ledger.take(slot, shelf.piece_looked_at(player.view_transform()))
	var item: WorldItem = _pools[good][index] as WorldItem
	# From where the piece lay, turned as it was: the hand finds it there.
	var from: Vector3 = MeshCut.middle(shelf.piece(index)) if index < shelf.stock() else shelf.global_position
	_publish()
	item.release(from, Vector3.ZERO, Basis(Vector3.UP, shelf.global_rotation.y))
	player.inventory.pick_up(item)


## Whether an inventory has room for one more thing (tried on a copy).
static func has_room(model: InventoryModel, heavy: bool) -> bool:
	return model.copy().add("trial", heavy)


## A peer lays the next of their own things on the counter.
@rpc("any_peer", "call_local", "reliable")
func request_lay() -> void:
	var player: Player = _customer()
	if player == null:
		return
	var now: float = GameClock.msec() / 1000.0
	if now < _lays_after.get(player.get_multiplayer_authority(), 0.0):
		return
	var own: PackedInt32Array = to_lay(player)
	if own.is_empty():
		return
	_lays_after[player.get_multiplayer_authority()] = now + LAY_EVERY
	laid.append(own[0])
	_publish()
	put_down.emit(player, ShopGoods.ALL[own[0] / CODES])


## Host: what is no more to be paid for, or went along with whoever had laid it down, lies there no longer.
func _take_up() -> bool:
	var left: PackedInt32Array = []
	for code: int in laid:
		var item: WorldItem = item_of(code)
		var owner_of: Player = _player_of(item.holder_id) if item.state == WorldItem.State.HELD else null
		if (ledger.where(code / CODES, code % CODES) == ShopLedger.Where.UNPAID and owner_of != null and not owner_of.is_dead
				and is_at_counter(owner_of.global_position, TAKES_ALONG)):
			left.append(code)
	if left == laid:
		return false
	laid = left
	return true


## A peer pays the bill.
@rpc("any_peer", "call_local", "reliable")
func request_pay() -> void:
	var player: Player = _customer()
	if player == null:
		return
	var bill: PackedInt32Array = ledger.unpaid()
	var problem: String = ledger.pay()
	if problem != "":
		player.show_message(problem)
		return
	_apply_rung_up.rpc(bill)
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


## A peer at the till gives one of the unpaid goods back: one of their own first, a friend's only when they have none.
@rpc("any_peer", "call_local", "reliable")
func request_put_back(slot: int) -> void:
	var player: Player = _customer()
	if player == null or slot < 0 or slot >= ShopGoods.ALL.size():
		return
	var tape: bool = ShopGoods.ALL[slot] == ShopGoods.REQUIRED
	if tape and ledger.count(slot, ShopLedger.Where.PAID) + ledger.count(slot, ShopLedger.Where.UNPAID) <= 1:
		player.show_message(ShopLedger.ERR_NO_TAPE)
		return
	for index: int in _own_first(slot, player):
		var carrier: Player = _carrier_of(slot, index)
		if _put_back(slot, index):
			_publish()
			if carrier != null and carrier != player:
				carrier.show_message("SHOP_PUT_BACK")
			return
	player.show_message("SHOP_ERR_USED")


## The pieces of one good in the order in which this player gives them back: what they carry or have laid down, what nobody
## has, what somebody else has.
func _own_first(slot: int, player: Player) -> Array[int]:
	var own: Array[int] = []
	var nobodys: Array[int] = []
	var others: Array[int] = []
	for index: int in (_pools[ShopGoods.ALL[slot]] as Array).size():
		var carrier: Player = _carrier_of(slot, index)
		(own if carrier == player else nobodys if carrier == null else others).append(index)
	return own + nobodys + others


## Who has this piece on them now, or null. (What lies on the counter still belongs to whoever laid it there.)
func _carrier_of(slot: int, index: int) -> Player:
	var item: WorldItem = _pools[ShopGoods.ALL[slot]][index] as WorldItem
	return _player_of(item.holder_id) if item.state == WorldItem.State.HELD else null


## The living player at the counter who sent this request, when the till takes one now; else null.
func _customer() -> Player:
	if not multiplayer.is_server() or not is_till_open:
		return null
	var player: Player = _sender()
	return player if player != null and not player.is_dead and is_at_counter(player.global_position) else null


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
			if is_till_open and ledger.has_paid() and item.state == WorldItem.State.CONSUMED:
				ledger.charge(slot, index)
				changed = true
				continue
			var carrier: Player = _carrier_of(slot, index)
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
	_take_up()
	_apply_book.rpc(ledger.get_state(), is_till_open, laid)


func _send_book(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_book.rpc_id(peer_id, ledger.get_state(), is_till_open, laid)


# ---- every peer -------------------------------------------------------------------------------------------

## Not for this player: what the hand had touched is set down on the shelf again.
@rpc("authority", "call_local", "unreliable")
func _apply_put_back(good: int) -> void:
	var shelf: ShopShelf = shelves.get(good) as ShopShelf
	if shelf != null:
		WorldSfx.play_at(self, "goods_down", shelf.global_position, -10.0, 1.0, 10.0)


@rpc("authority", "call_local", "reliable")
func _apply_rung_up(bill: PackedInt32Array) -> void:
	counter.ring_up(bill)


@rpc("authority", "call_local", "reliable")
func _apply_book(state: Dictionary, till_open: bool, on_counter: PackedInt32Array) -> void:
	if not multiplayer.is_server():
		ledger.set_state(state)
		laid = on_counter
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
			var is_here: bool = ledger.where(slot, index) == ShopLedger.Where.SHELF
			shelves[good].show_piece(index, is_here)
			if is_instance_valid(item):
				item.set_dormant(is_here)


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
