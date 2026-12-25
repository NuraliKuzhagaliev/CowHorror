class_name WalkBikeZone
extends Node
## A stretch where bikes are only walked (the broken bridge): riding into it puts the riders on their feet with the
## bike in their hands, and E on a bike there takes it by the handlebar instead of mounting. Host only.

const GROUP: StringName = &"walk_bike_zones"

var box: AABB
## The bike stays where the rider got off (the fence of the farm: it does not fit through), instead of in their hands.
var leaves_bikes: bool = false
## ... and whoever comes in fast is thrown off it (the fence of the farm, the owner's script of 2026-12-25): on the ground
## for so long (s), the bike on its side beside them.
const THROWN_FROM: float = 2.5
const THROWN_PUSH: float = 3.2
const THROWN_SECONDS: float = 1.3
## Host: this player fell.
signal thrown_off(player: Player)

static func covers(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as WalkBikeZone).box.has_point(point):
			return true
	return false


func _ready() -> void:
	add_to_group(GROUP)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike == null or bike.kind != Vehicle.Kind.BIKE or not box.has_point(bike.global_position):
			continue
		for peer: int in bike.occupants.duplicate():
			if peer != 0:
				var speed: float = absf(bike.speed)
				bike.dismount_to_walk(peer)
				if leaves_bikes:
					(bike.get_node(BikePush.NODE_NAME) as BikePush).release()
					if speed >= THROWN_FROM:
						_throw_off(peer, bike)
				_tell.rpc_id(peer, "MSG_LEAVE_BIKE" if leaves_bikes else "MSG_WALK_BIKE")


func _throw_off(peer: int, bike: Vehicle) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer:
			player.knock.rpc_id(peer, -bike.global_basis.z * THROWN_PUSH, THROWN_SECONDS)
			_crash.rpc(bike.global_position)
			thrown_off.emit(player)


@rpc("authority", "call_local", "reliable")
func _crash(at: Vector3) -> void:
	VehSfx.play_at(self, "bike_crash", at, 2.0, 1.0, 40.0)


## The rider's own screen says why they are suddenly on foot.
@rpc("authority", "call_local", "reliable")
func _tell(message: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority():
			player.message_requested.emit(message)
