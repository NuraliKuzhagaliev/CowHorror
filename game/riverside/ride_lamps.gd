class_name RideLamps
extends Node
## The lamps of the park by the river are still dark when the evening begins. They come on one after another before
## whoever rides first, a player or Arman, each with its blink and its tick, and stay on. The host says how many burn;
## every peer shows it, also one that joins late. In the steppe the lamps go out in the same way (`RoadLamps`).

## Host: a lamp has come on for a player who is ahead of Arman; how many in a row by now.
signal came_on_for_a_player(player: Player, in_a_row: int)

const NODE_NAME: String = "RideLamps"
const LAMPS: String = "light_p_??"
## Only those along the ride: the ones round the start burn from the first scene on (world z).
const FROM_Z: float = 400.0
## A lamp comes on when the first of them is this near before it (metres of the way).
const AHEAD: float = 27.0
## Whoever is this far before Arman (metres) has the lamps on their side.
const LEADS_BY: float = 1.5
const LOOK_EVERY: float = 0.1
## Above the hum of a lamp that burns, and no further than the next one (dB, metres).
const SOUND_DB: float = -6.0
const HEARD: float = 45.0

## The light anchors along the way, the first one they come to first.
var posts: Array[Node3D] = []
## Every peer: so many of them burn.
var burning: int = 0
## Rides with them; null: only the players count.
var friend: Node3D

var _look_in: float = 0.0
var _in_a_row: int = 0


static func create(level: Node, map: Node3D, with: Node3D) -> RideLamps:
	var made: RideLamps = RideLamps.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made.friend = with
	for node: Node in map.find_children(LAMPS, "Node3D", true, false):
		var lamp: Node3D = node as Node3D
		if lamp.global_position.z < FROM_Z and not RoadLamps.lights_of(lamp).is_empty():
			made.posts.append(lamp)
	made.posts.sort_custom(func(one: Node3D, other: Node3D) -> bool: return one.global_position.z > other.global_position.z)
	level.add_child(made)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)
	for lamp: Node3D in posts:
		_light(lamp, false)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply.rpc_id(peer, burning, true)


# ---- the host -------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0 or burning >= posts.size() or not multiplayer.is_server():
		return
	_look_in = LOOK_EVERY
	look(Graybox.players(get_tree()))


## Host: lights what is before the first of them. They ride towards smaller z.
func look(team: Array[Player]) -> void:
	var first: Player = null
	for player: Player in team:
		if first == null or player.global_position.z < first.global_position.z:
			first = player
	if first == null:
		return
	var his: float = friend.global_position.z if is_instance_valid(friend) else INF
	var foremost: float = minf(first.global_position.z, his)
	var count: int = burning
	while count < posts.size() and posts[count].global_position.z >= foremost - AHEAD:
		count += 1
	if count == burning:
		return
	_apply.rpc(count, false)
	_in_a_row = _in_a_row + 1 if his - first.global_position.z >= LEADS_BY else 0
	if _in_a_row > 0:
		came_on_for_a_player.emit(first, _in_a_row)


# ---- every peer ----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply(count: int, at_once: bool) -> void:
	count = clampi(count, 0, posts.size())
	for index: int in range(burning, count):
		if at_once or index < count - 1:
			_light(posts[index], true)
		else:
			_blink(posts[index])
	burning = maxi(burning, count)


## It blinks and burns, as a lamp of the street comes on.
func _blink(lamp: Node3D) -> void:
	AiSfx.play_at(self, RoadLamps.ON_SOUND, lamp.global_position, SOUND_DB, HEARD)
	var blinks: Tween = create_tween()
	for step: int in RoadLamps.BLINKS.size():
		if step > 0:
			blinks.tween_interval(RoadLamps.BLINKS[step] - RoadLamps.BLINKS[step - 1])
		blinks.tween_callback(_light.bind(lamp, step % 2 == 0))


static func _light(lamp: Node3D, lit: bool) -> void:
	for light: Light3D in RoadLamps.lights_of(lamp):
		light.visible = lit
	RoadLamps.glow(lamp, lit)
