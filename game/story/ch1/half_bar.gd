class_name HalfBar
extends Node
## By the bikes Arman breaks his bar in two and holds one half out in his left hand. Whoever presses E on it has it: from
## then on it is a bar like those of the shop, carried and eaten. Nobody has to: after a while he puts it away. The host
## decides (`offer`, `put_away`); every peer keeps it in the hand it sees.

## Host: somebody has it.
signal taken(player: Player)

enum Step { POCKET, HELD_OUT, TAKEN, GONE }

const BAR: ItemData = preload("res://game/items/data/chocolate.tres")
## He holds it so far from him, so high (metres).
const OUT: float = 0.52
const HEIGHT: float = 1.16
## The middle of it lies so high over the palm (metres).
const LIFT: float = 0.03
## It lies across the palm.
const LIES: Basis = Basis(Vector3.UP, PI / 2.0)

var step: Step = Step.POCKET
var item: WorldItem

var _friend: RoadFriend


static func create(level: Node3D, friend: RoadFriend) -> HalfBar:
	var half: HalfBar = HalfBar.new()
	half.name = "HalfBar"
	half._friend = friend
	half.item = Graybox.WORLD_ITEM.instantiate() as WorldItem
	half.item.name = "Bar"
	half.item.data = BAR
	half.add_child(half.item)
	level.add_child(half)
	BrokenBar.halve(half.item)
	return half


## Before the bar itself tells a newcomer who carries it, they are told that there is one.
func _enter_tree() -> void:
	multiplayer.peer_connected.connect(_on_peer)


func _exit_tree() -> void:
	multiplayer.peer_connected.disconnect(_on_peer)


func _ready() -> void:
	add_to_group(&"stateful")
	item.set_dormant(true)


func _on_peer(peer: int) -> void:
	if multiplayer.is_server() and step != Step.POCKET:
		_apply.rpc_id(peer, step)


## Host: he holds it out to somebody.
func offer(to: Player) -> void:
	if not multiplayer.is_server() or step != Step.POCKET:
		return
	_reach_to(to)
	_apply.rpc(Step.HELD_OUT)


## Host, every tick while he holds it out: his hand goes after them.
func follow(to: Player) -> void:
	if step != Step.HELD_OUT:
		return
	if item.state != WorldItem.State.IN_WORLD:
		_friend.reach_for(Vector3.INF)
		var has_it: Player = null
		for player: Player in Graybox.players(get_tree()):
			if player.get_multiplayer_authority() == item.holder_id:
				has_it = player
		_apply.rpc(Step.TAKEN)
		taken.emit(has_it)
	elif Engine.get_physics_frames() % 6 == 0:
		_reach_to(to)


## Host: nobody wants it now. (Whoever has taken it in this very moment keeps it.)
func put_away() -> void:
	if step == Step.HELD_OUT and item.state != WorldItem.State.IN_WORLD:
		follow(null)
	elif step == Step.HELD_OUT:
		_friend.reach_for(Vector3.INF)
		_apply.rpc(Step.GONE)


func _reach_to(to: Player) -> void:
	var way: Vector3 = (to.global_position - _friend.global_position) * Vector3(1.0, 0.0, 1.0)
	if way.length() > 0.1:
		_friend.reach_for(_friend.global_position + way.normalized() * OUT + Vector3.UP * HEIGHT, true)


func get_state() -> Dictionary:
	return {"step": step}


func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("step")
	if multiplayer.is_server() and (saved is int or saved is float) and int(saved) != Step.POCKET:
		_apply.rpc(Step.TAKEN if int(saved) == Step.TAKEN else Step.GONE)


@rpc("authority", "call_local", "reliable")
func _apply(next: int) -> void:
	step = next as Step
	item.set_dormant(step not in [Step.HELD_OUT, Step.TAKEN])
	if step == Step.HELD_OUT:
		item.freeze = true
		_place()


func _process(_delta: float) -> void:
	if step == Step.HELD_OUT and item.state == WorldItem.State.IN_WORLD:
		_place()


## In the palm, wherever that is this frame.
func _place() -> void:
	var palm: Vector3 = _friend.left_palm()
	if palm.is_finite():
		item.global_transform = Transform3D(Basis(Vector3.UP, _friend.global_rotation.y) * LIES, palm + Vector3.UP * LIFT)
