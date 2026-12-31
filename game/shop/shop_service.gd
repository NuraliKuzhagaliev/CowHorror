class_name ShopService
extends Node
## Main's part of the shop (the till itself is AzsShop, in the riverside level):
## - eating and drinking: the owner asks (EatTool), the host checks the item is in that player's hands, uses it up, takes
##   the stress off (StressDirector.relieve) and gives the stamina back on the owner's peer;
## - the pockets: a level is freed when the next one loads, and with it every item in it. What the shop sold (and
##   every other thing of ItemCatalog.CARRIED_ON) a player still carries goes with them: the host notes it when a level leaves, then in the next level every peer builds the
##   same items under "ShopPocket" and the host puts them into the same hands. The list is a chapter flag
##   (`shop_pockets`, saved with every checkpoint), so a reload or Continue in that level builds them again before the
##   checkpoint puts them where they were.

const FLAG: StringName = &"shop_pockets"
## The camcorder of a chapter's kit (StartKit).
const KIT_CAMERA: NodePath = ^"Kit_camcorder_0"
const POCKET: String = "ShopPocket"
const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
## The level the shop is in: it keeps its own goods, nothing is handed out there.
const SHOP_LEVEL: String = "res://levels/riverside_road/riverside_road.tscn"
## Seconds after a level appears before the host hands the pockets out (the bodies are put at the spawn by then).
const HAND_OUT_AFTER: float = 1.5
const LOOK_EVERY: float = 0.25

static var current: ShopService

## Host: what the players carried out of the last level: [character, item id, charge] rows.
var carried: Array = []
## Host: what they carry now, looked at a few times a second (when a level is freed its items have already left the
## hands by the time the level hears of it).
var carrying: Array = []

var _level: Node
var _level_path: String = ""
var _built_for: Node
var _hand_out_left: float = -1.0
var _to_hand: Array = []
var _look_left: float = 0.0
## Host: the next level is not walked into from this one (a save, a new run): nothing goes along.
var _is_fresh_start: bool = false


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Host: a save or a new run begins. What the players of the level before it hold (behind the menu)
## must not take the place of the saved pockets.
func start_afresh() -> void:
	_is_fresh_start = true


## Host: a player wants to eat or drink what is in their hands.
@rpc("any_peer", "call_local", "reliable")
func request_eat(item_path: NodePath) -> void:
	if not multiplayer.is_server():
		return
	var from: int = multiplayer.get_remote_sender_id()
	if from == 0:
		from = multiplayer.get_unique_id()
	var item: WorldItem = get_node_or_null(item_path) as WorldItem
	if item == null or item.data == null or item.data.tool != ItemData.Tool.EAT:
		return
	var eater: Player = _player_of(from)
	if item.state != WorldItem.State.HELD or item.holder_id != from or eater == null or eater.inventory.held_item() != item:
		return
	var calm: float = maxf(item.data.calm, 0.0)
	item._apply_consumed.rpc()
	if StressDirector.current != null:
		StressDirector.current.relieve(from, calm)
		StressDirector.current.shield(from, item.data.shield, item.data.shield_seconds)
	_quieten(_player_of(from), item.data)
	_apply_eaten.rpc_id(from, String(ItemCatalog.id_of(item.data)))


## The owner's peer: the stamina comes back, the snack's own work begins (Stamina.feed). Its sounds came with the bites.
@rpc("authority", "call_local", "reliable")
func _apply_eaten(id: String) -> void:
	var player: Player = _own_player()
	var food: ItemData = ItemCatalog.data(StringName(id))
	if player == null or food == null:
		return
	var stamina: Stamina = player.get_node_or_null(^"%Stamina") as Stamina
	if stamina != null:
		stamina.add(clampf(food.energy, 0.0, Stamina.MAXIMUM))
		stamina.feed(food.haste, food.haste_seconds, food.thrift, food.thrift_seconds)
	_quieten(player, food)
	player.message_requested.emit("MSG_ATE")


## Kurt: on the owner's peer the breathing sounds quieter, on the host it is heard less far.
static func _quieten(player: Player, food: ItemData) -> void:
	if player != null:
		(player.get_node(^"%Stamina") as Stamina).quieten(food.hush, food.hush_seconds)


func _player_of(peer: int) -> Player:
	for player: Player in _players():
		if player.get_multiplayer_authority() == peer:
			return player
	return null


## The [character, item id, charge] rows of everything the players hold now that goes on with them. The camcorder lies in the kit of the next chapter: its row says whose it is.
static func pockets_of(players: Array[Player]) -> Array:
	var found: Array = []
	for player: Player in players:
		for path: String in player.inventory.model.slots:
			_note(found, player, path)
		_note(found, player, player.inventory.model.heavy)
		if player.camera_strap.camera() != null:
			found.append([player.character, String(ItemCatalog.CAMERA), 1.0])
	return found


static func _note(found: Array, player: Player, path: String) -> void:
	if path == "":
		return
	var item: WorldItem = player.get_node_or_null(NodePath(path)) as WorldItem
	if item == null or item.state != WorldItem.State.HELD:
		return
	var id: StringName = ItemCatalog.id_of(item.data)
	if ItemCatalog.CARRIED_ON.has(id):
		found.append([player.character, String(id), item.charge])


## The item of a saved row, or null. Saves of before 2026-12-22 have the good's number in place of the id.
static func item_of_row(row: Variant) -> ItemData:
	if not row is Array or (row as Array).size() < 2:
		return null
	var thing: Variant = (row as Array)[1]
	if thing is int or thing is float:
		return ShopGoods.data(int(thing)) if ShopGoods.DATA.has(int(thing) as ShopGoods.Good) else null
	var id: StringName = StringName(str(thing))
	return ItemCatalog.data(id) if ItemCatalog.CARRIED_ON.has(id) else null


## What a level hands out: false for the shop's own level and for a reload of the level the team was in.
static func hands_out(previous_path: String, next_path: String) -> bool:
	return next_path != "" and next_path != SHOP_LEVEL and next_path != previous_path


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	var level: Node = _find_level()
	if level != _level:
		_arrive(level)
	if multiplayer.is_server() and level != null:
		_look_left -= delta
		if _look_left <= 0.0:
			_look_left = LOOK_EVERY
			carrying = pockets_of(_players())
	if level != null and _built_for != level and _list_for(level).size() > 0:
		_build(level)
	if _hand_out_left >= 0.0 and multiplayer.is_server():
		_hand_out_left = maxf(_hand_out_left - delta, 0.0)
		# Not before every peer has the level (and so the pocket's items): the loader waits for all of them.
		if is_zero_approx(_hand_out_left) and not _is_loading():
			_hand_out_left = -1.0
			_hand_out()


func _arrive(level: Node) -> void:
	var previous: String = _level_path
	_level = level
	_level_path = level.scene_file_path if level != null else ""
	if level == null or not multiplayer.is_server():
		return
	if previous != "":
		carried = carrying
	carrying = []
	if _is_fresh_start:
		carried = []
		_is_fresh_start = false
	if hands_out(previous, _level_path) and not carried.is_empty() and ChapterDirector.current != null:
		var lists: Dictionary = (ChapterDirector.current.flag(FLAG, {}) as Dictionary).duplicate()
		lists[_level_path] = carried.duplicate(true)
		ChapterDirector.current.set_flag(FLAG, lists)
		_to_hand = carried.duplicate(true)
		_hand_out_left = HAND_OUT_AFTER
	carried = []


func _players() -> Array[Player]:
	var players: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node is Player and not (node as Player).is_dead:
			players.append(node as Player)
	return players


## Every peer: a level built while its list is already known (a reload, Continue) gets its items at once, before the
## checkpoint is restored.
func _on_node_added(node: Node) -> void:
	if node.name == &"Level" and node.get_parent() != null and node.get_parent().name == &"SubViewport":
		_build_when_ready.call_deferred(node)


func _build_when_ready(level: Node) -> void:
	if is_instance_valid(level) and level.is_inside_tree() and _built_for != level and _list_for(level).size() > 0:
		_build(level)


func _list_for(level: Node) -> Array:
	if ChapterDirector.current == null:
		return []
	var lists: Variant = ChapterDirector.current.flag(FLAG, {})
	if not lists is Dictionary:
		return []
	var list: Variant = (lists as Dictionary).get(level.scene_file_path, [])
	return list if list is Array else []


## Every peer: the same items, with the same names, under the level's ShopPocket.
func _build(level: Node) -> void:
	_built_for = level
	if level.get_node_or_null(POCKET) != null:
		return
	var holder: Node3D = Node3D.new()
	holder.name = POCKET
	level.add_child(holder)
	var spawn: Variant = level.get(&"spawn_point")
	var at: Vector3 = spawn as Vector3 if spawn is Vector3 else Vector3.ZERO
	var list: Array = _list_for(level)
	for index: int in list.size():
		var data: ItemData = item_of_row(list[index])
		if data == null:
			continue
		var row: Array = list[index]
		var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
		item.name = "Pocket%d" % index
		item.data = data
		item.charge = clampf(float(row[2]), 0.0, 1.0) if row.size() > 2 else 1.0
		item.position = at + Vector3(0.3 * index, 0.4, 0.0)
		holder.add_child(item)
		# A guest hears of the list in the same moment as of the first thing that falls, and has built none of them yet: until they are handed out
		# they hang still and nothing is told of them.
		if _hand_out_left >= 0.0:
			item.freeze = true


## Host: into the hands of whoever carried each thing out of the last level.
func _hand_out() -> void:
	var holder: Node = _level.get_node_or_null(POCKET) if _level != null else null
	if holder == null:
		return
	for index: int in _to_hand.size():
		var item: WorldItem = holder.get_node_or_null("Pocket%d" % index) as WorldItem
		var player: Player = _player_of_character(int(_to_hand[index][0]))
		if player != null and str(_to_hand[index][1]) == String(ItemCatalog.CAMERA):
			_give_camera(player)
			continue
		if item == null or player == null or item.state != WorldItem.State.IN_WORLD:
			continue
		item.release(player.global_position + Vector3.UP * 0.6, Vector3.ZERO)
		player.inventory.pick_up(item)
	for node: Node in holder.get_children():
		var left: WorldItem = node as WorldItem
		if left != null and left.state == WorldItem.State.IN_WORLD:
			left.freeze = false
			left.sleeping = false
	_to_hand = []


## The camera of this chapter goes to whoever carried the one of the last.
func _give_camera(player: Player) -> void:
	var item: WorldItem = _level.get_node_or_null(KIT_CAMERA) as WorldItem
	if item != null and item.state == WorldItem.State.IN_WORLD:
		item.release(player.global_position + Vector3.UP * 0.6, Vector3.ZERO)
		player.inventory.pick_up(item)


func _player_of_character(character: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.character == character and not player.is_dead:
			return player
	return null


func _own_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null


func _is_loading() -> bool:
	var main: Node = get_parent()
	var loader: Node = main.get_node_or_null(^"Screen/SubViewport/LevelLoader") if main != null else null
	return loader != null and bool(loader.get(&"is_loading"))


func _find_level() -> Node:
	var main: Node = get_parent()
	return main.get_node_or_null(^"Screen/SubViewport/Level") if main != null else null
