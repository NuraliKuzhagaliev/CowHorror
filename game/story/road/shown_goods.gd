class_name ShownGoods
extends StaticBody3D
## E on Arman with a thing of the shop in the hand: he says in one line what it is good for, each thing once an evening.
## So nobody has to guess what to buy. While he is on foot and nobody hunts them; the host answers, what has been shown is
## known to everybody and goes into the save.

const PROMPT: String = "SHOP_SHOW_HIM"
const LINE: String = "SHOP_SAYS_%d"
## A little thicker than he is himself: the eyes meet this first.
const THICK: float = 0.46
const TALL: float = 1.8
const FROM: float = 2.6
const TURN_RATE: float = 6.0
const LOOKS_FOR: float = 2.4

## Every peer: the goods he has had his word about.
var shown: PackedInt32Array = []
## Host: whether he has an ear for it now (func() -> bool).
var may_show: Callable = func() -> bool: return true

var _friend: RoadFriend
var _talk: Conversation
var _shape: CollisionShape3D
var _asks: Player
var _looks_left: float = 0.0


static func add_to(friend: RoadFriend, talk: Conversation) -> ShownGoods:
	var made: ShownGoods = ShownGoods.new()
	# Named before it is added: it has RPCs.
	made.name = "ShownGoods"
	made._friend = friend
	made._talk = talk
	friend.add_child(made)
	return made


func _ready() -> void:
	add_to_group(&"stateful")
	collision_layer = WorldItem.LAYER
	collision_mask = 0
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = THICK
	capsule.height = TALL
	_shape = CollisionShape3D.new()
	_shape.shape = capsule
	_shape.position.y = TALL / 2.0
	_shape.disabled = true
	add_child(_shape)
	var use: Interactable = Graybox.add_interactable(self, PROMPT)
	use.hand = &"interact"
	use.interacted.connect(_on_shown)
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server():
			_apply_shown.rpc_id(peer, shown))


func _physics_process(delta: float) -> void:
	var own: Player = _own_player()
	var has_news: bool = own != null and not _friend.is_riding and not _friend.is_walking_bike and good_in_hand(own) >= 0
	if _shape.disabled == has_news:
		_shape.disabled = not has_news
	if _looks_left <= 0.0 or not multiplayer.is_server():
		return
	_looks_left -= delta
	if is_instance_valid(_asks) and not _friend.is_moving:
		_friend.turn_to(PathWalker.yaw_of(_asks.global_position - _friend.global_position), TURN_RATE, delta)


## The thing of the shop this player holds and he has said nothing about yet; -1: none.
func good_in_hand(player: Player) -> int:
	var held: WorldItem = player.inventory.held_item()
	var good: int = ShopGoods.good_of(held.data) if held != null else -1
	return good if good >= 0 and not shown.has(good) else -1


## Host: somebody holds it out to him.
func _on_shown(player: Player) -> void:
	if not multiplayer.is_server() or player.is_dead or player.global_position.distance_to(_friend.global_position) > FROM:
		return
	var good: int = good_in_hand(player)
	if good < 0 or _friend.is_riding or not bool(may_show.call()):
		(player.get_node(^"%Interactor") as Interactor).refuse()
		return
	_asks = player
	_looks_left = LOOKS_FOR
	_talk.put_in([["ARM", LINE % good]])
	_apply_shown.rpc(shown + PackedInt32Array([good]))


@rpc("authority", "call_local", "reliable")
func _apply_shown(goods: PackedInt32Array) -> void:
	shown = goods


func get_state() -> Dictionary:
	return {"shown": Array(shown)}


func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("shown")
	var goods: PackedInt32Array = []
	if saved is Array:
		for value: Variant in saved as Array:
			if (value is int or value is float and is_finite(value)) and ShopGoods.ALL.has(int(value)):
				goods.append(int(value))
	if multiplayer.is_server():
		_apply_shown.rpc(goods)


func _own_player() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.multiplayer == multiplayer and player.is_multiplayer_authority():
			return player
	return null
