class_name FogLeash
extends Node
## Chapter 1, the stop at the thorns (the owner's change 21 of 2026-12-23): as long as the bikes are flat nobody can go
## after Arman. There is no wall: in the thickest of the fog whoever walks away from the bikes loses the way, and comes
## out by the bikes again (the picture of that one player goes black for a moment), with a line that the bike comes
## first. The others notice nothing. The host decides, ticked by `SteppeStory` while the bikes are being mended.

## So far from the parking place one is lost, and so near to the trunk already (metres, on the flat).
const FAR: float = 20.0
const NEAR_TREE: float = 11.0
const LINE: String = "ROAD_FOG_BACK"
const FADE_OUT: float = 0.45
const BLACK: float = 0.35
const FADE_IN: float = 0.7
## Beside one another when they come out.
const APART: float = 1.1

var parking: Vector3
var trunk: Vector3
## Where they come out of the fog again: across the road from the tree, the bikes before them.
var out_at: Vector3

## Host: who is being led back now.
var _led: Dictionary[int, bool] = {}
var _black: ColorRect


static func create(level: Node3D, bikes_at: Vector3, tree: Vector3, comes_out_at: Vector3) -> FogLeash:
	var made: FogLeash = FogLeash.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	made.name = "FogLeash"
	made.parking = bikes_at
	made.trunk = tree
	made.out_at = comes_out_at
	level.add_child(made)
	return made


func _ready() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Black"
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)


## Whether somebody there has walked off into the fog (`only_tree`: only those who went after him count).
func is_lost(at: Vector3, only_tree: bool = false) -> bool:
	return _flat(at - trunk) < NEAR_TREE or not only_tree and _flat(at - parking) > FAR


## Host: somebody is being led back now.
func is_leading() -> bool:
	return not _led.is_empty()


## Host, every tick while nobody may go.
func tick(team: Array[Player], only_tree: bool = false) -> void:
	for player: Player in team:
		if is_lost(player.global_position, only_tree) and not _led.has(player.get_multiplayer_authority()):
			_lead_back(player)


func _lead_back(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	_led[peer] = true
	if _is_here(peer):
		_apply_black.rpc_id(peer)
	await get_tree().create_timer(FADE_OUT + 0.05, false).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(player) and not player.is_dead:
		_put_back(player)
	await get_tree().create_timer(BLACK, false).timeout
	_led.erase(peer)


func _is_here(peer: int) -> bool:
	return peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer)


## By the bikes, looking at them; a bike they ride or push comes along.
func _put_back(player: Player) -> void:
	var at: Vector3 = out_at + Vector3(-APART * float(_led.size() - 1), 0.0, 0.0)
	var facing: float = PathWalker.yaw_of(parking - at)
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var push: BikePush = node.get_node_or_null(BikePush.NODE_NAME) as BikePush
		if push != null and push.pusher == player.get_multiplayer_authority():
			(node as Vehicle).return_to(at + Vector3(0.0, 0.3, 1.2))
	TeamPatience.bring(player, at, facing)
	if _is_here(player.get_multiplayer_authority()):
		_apply_facing.rpc_id(player.get_multiplayer_authority(), facing)
	player.show_message(LINE)


## The peer that is led back: its picture goes black and comes back.
@rpc("authority", "call_local", "reliable")
func _apply_black() -> void:
	var blink: Tween = create_tween()
	blink.tween_property(_black, "color:a", 1.0, FADE_OUT)
	blink.tween_interval(BLACK)
	blink.tween_property(_black, "color:a", 0.0, FADE_IN)


## The same peer, still black: looks at the bikes when it can see again.
@rpc("authority", "call_local", "reliable")
func _apply_facing(yaw: float) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority() and is_finite(yaw):
			player.rotation.y = yaw
			player.set_pitch(-0.15)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()
