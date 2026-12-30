class_name FenceSnag
extends Node3D
## The bent bars over the gap in the fence take hold of whoever crawls in under them, once each. Pull on and the jacket
## tears, loud, and a bell answers from the corn; ease back a hand's width and it comes off without a sound. Only the one
## who is held feels it, on their own machine; a tear goes to the host, who makes the noise and hangs the strip on the
## bar for everybody, for the rest of the night.

## The bars are here (z), the middle of a body that goes through; the gap is so wide each way.
const HOLDS_AT: float = 0.05
const HALF_WIDTH: float = 0.6
## Pulling so long it tears (seconds); easing back so far it lets go (metres). Held one gets no further than this (m/s).
const TEARS_AFTER: float = 0.9
const LETS_GO_AFTER: float = 0.12
const HELD_PACE: float = 0.15
## The strain eases when nobody pulls, in this many seconds.
const EASES_IN: float = 1.6
const SAYS_AFTER: float = 0.5
const HINT_AFTER: float = 4.0
const HINT: String = "MSG_GAIT_FENCE"
## Host: only somebody this near to the gap has torn anything there (metres), and this far it is heard.
const NEAR: float = 2.5
const HEARD: float = 14.0
## The bell out in the corn, so long after the tear.
const BELL_OUT: Vector3 = Vector3(2.0, 0.9, 12.0)
const BELL_IN: float = 0.7
## The strip on the bar (metres), where each next one hangs, and the jacket of each hero.
const STRIP: Vector2 = Vector2(0.06, 0.15)
const STRIP_AT: Vector3 = Vector3(0.0, 1.2, 0.02)
const STRIPS_APART: Array[float] = [0.1, -0.24, 0.36, -0.05]
const JACKETS: Array[Color] = [Color(0.27, 0.29, 0.38), Color(0.46, 0.13, 0.10), Color(0.32, 0.37, 0.27), Color(0.66, 0.58, 0.47)]

enum Word { CAUGHT, FREE }

## Every peer: who has torn their jacket here, in the order of it (peer -> character).
var torn: Dictionary[int, int] = {}
var _strips: Array[Node3D] = []
var _said: Dictionary[int, int] = {}
## The one at this machine: held now, how hard it pulls (0 to 1), whether they have been through it already.
var is_held: bool = false
var strain: float = 0.0
var _is_done: bool = false
var _held_for: float = 0.0
var _last_z: float = INF
var _stretch: AudioStreamPlayer3D


static func create(fence: Node3D) -> FenceSnag:
	var snag: FenceSnag = FenceSnag.new()
	snag.name = "FenceSnag"
	snag.position = Vector3(FarmFence.GAP_AT.x, 0.0, FarmFence.GAP_AT.y)
	fence.add_child(snag)
	return snag


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


func _physics_process(delta: float) -> void:
	var player: Player = _own_player()
	if player == null:
		return
	var here: Vector3 = player.global_position - global_position
	if is_held:
		_hold(player, here, delta)
	elif not _is_done and _can_catch(player) and absf(here.x) <= HALF_WIDTH and _last_z > HOLDS_AT and here.z <= HOLDS_AT and _last_z < 1.0:
		_catch(player)
	_last_z = here.z


func _process(_delta: float) -> void:
	# The strips move with the wind of the night.
	var time: float = GameClock.msec() * 0.001
	for index: int in _strips.size():
		var sway: float = sin(time * 2.1 + index * 1.7) * 0.22 + sin(time * 5.3 + index) * 0.07
		_strips[index].rotation = Vector3(0.18 + sway * (0.5 + WindField.strength_now()), 0.0, sway * 0.3)


## On all fours and their own master.
static func _can_catch(player: Player) -> bool:
	return player.gait.crawl > 0.5 and not player.is_dead and player.carrier == null and player.vehicle == null and player.down_left <= 0.0


func _catch(player: Player) -> void:
	is_held = true
	strain = 0.0
	_held_for = 0.0
	WorldSfx.play_at(self, "jacket_catch", player.global_position + Vector3.UP * 0.9, -2.0, 1.0, 10.0)
	player.pull_back(0.6)


func _hold(player: Player, here: Vector3, delta: float) -> void:
	if not _can_catch(player):
		_release(player)
		return
	var before: float = _held_for
	_held_for += delta
	player.pace_cap = HELD_PACE
	var pulls: bool = player.wished_way().z < -0.3
	strain = clampf(strain + (delta / TEARS_AFTER if pulls else -delta / EASES_IN), 0.0, 1.0)
	player.pull_back(0.35 + 0.65 * strain)
	_hear_the_cloth(player, pulls)
	if before < SAYS_AFTER and _held_for >= SAYS_AFTER:
		_tell.rpc_id(1, Word.CAUGHT)
	if before < HINT_AFTER and _held_for >= HINT_AFTER:
		player.show_message(HINT)
	if strain >= 1.0:
		WorldSfx.play_at(self, "jacket_tear", player.global_position + Vector3.UP * 0.9, 1.0, 1.0, 24.0)
		_request_tear.rpc_id(1)
		_release(player)
		player.lurch()
	elif here.z >= HOLDS_AT + LETS_GO_AFTER:
		_release(player)


func _release(player: Player) -> void:
	if _held_for >= SAYS_AFTER:
		_tell.rpc_id(1, Word.FREE)
	is_held = false
	_is_done = true
	strain = 0.0
	player.pace_cap = INF
	player.pull_back(0.0)
	if _stretch != null:
		_stretch.queue_free()
		_stretch = null


## The cloth strains as long as one pulls.
func _hear_the_cloth(player: Player, pulls: bool) -> void:
	if pulls and not is_instance_valid(_stretch):
		_stretch = WorldSfx.play_at(self, "jacket_stretch", player.global_position + Vector3.UP * 0.9, -3.0, 1.0, 8.0)
	elif not pulls and is_instance_valid(_stretch):
		_stretch.queue_free()
	if not is_instance_valid(_stretch):
		_stretch = null


## Host: somebody has torn their jacket on the bars. Believed once, and only of somebody who is there.
@rpc("any_peer", "call_local", "reliable")
func _request_tear() -> void:
	if not multiplayer.is_server():
		return
	var peer: int = multiplayer.get_remote_sender_id()
	var player: Player = _player_of(peer)
	if torn.has(peer) or player == null or not _is_at_the_gap(player):
		return
	NoiseSystem.report(player.global_position, HEARD, NoiseSystem.Kind.ITEM, peer)
	_apply_torn.rpc(peer, player.character)


## Host: the one who is held, or has just come free, has something to say.
@rpc("any_peer", "call_local", "reliable")
func _tell(word: Word) -> void:
	if not multiplayer.is_server():
		return
	var peer: int = multiplayer.get_remote_sender_id()
	var player: Player = _player_of(peer)
	if player == null or int(_said.get(peer, -1)) >= word or not _is_at_the_gap(player) or StepLines.current == null:
		return
	_said[peer] = word
	if word == Word.CAUGHT:
		StepLines.current.say_once(StepLines.CAUGHT, player, 0.0)
	else:
		StepLines.current.say_after(StepLines.CAUGHT, StepLines.JUST_THE_FENCE, player, StepLines.AFTER_THE_FENCE)


@rpc("authority", "call_local", "reliable")
func _apply_torn(peer: int, character: int) -> void:
	_hang_strip(peer, character)
	if peer != multiplayer.get_unique_id():
		WorldSfx.play_at(self, "jacket_tear", global_position + Vector3.UP * 0.9, 2.0, 1.0, 24.0)
	get_tree().create_timer(BELL_IN, false).timeout.connect(_ring)


func _ring() -> void:
	if is_inside_tree():
		AiSfx.play_at(self, "cow_bell", global_position + BELL_OUT, 0.0, 60.0)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_strips.rpc_id(peer, torn)


@rpc("authority", "reliable")
func _apply_strips(all: Dictionary) -> void:
	for peer: Variant in all:
		if peer is int and all[peer] is int:
			_hang_strip(peer as int, all[peer] as int)


func _hang_strip(peer: int, character: int) -> void:
	if torn.has(peer):
		return
	var index: int = torn.size()
	torn[peer] = character
	var holder: Node3D = Node3D.new()
	holder.name = "Strip%d" % index
	holder.position = STRIP_AT + Vector3.RIGHT * STRIPS_APART[index % STRIPS_APART.size()]
	var cloth: MeshInstance3D = MeshInstance3D.new()
	cloth.mesh = _strip_mesh(JACKETS[clampi(character, 0, JACKETS.size() - 1)])
	holder.add_child(cloth)
	add_child(holder)
	_strips.append(holder)


## A torn strip: narrow, ragged below, seen from both sides.
static func _strip_mesh(colour: Color) -> ArrayMesh:
	var edge: PackedVector2Array = PackedVector2Array([
		Vector2(-0.5, 0.0), Vector2(0.5, 0.05), Vector2(0.38, -0.45), Vector2(0.52, -0.8), Vector2(0.1, -0.72), Vector2(-0.06, -1.0), Vector2(-0.4, -0.7),
	])
	var points: PackedVector3Array = PackedVector3Array()
	var ways: PackedVector3Array = PackedVector3Array()
	for index: int in range(1, edge.size() - 1):
		for corner: int in [0, index, index + 1]:
			points.append(Vector3(edge[corner].x * STRIP.x, edge[corner].y * STRIP.y, 0.012 * sin(edge[corner].y * 5.0)))
			ways.append(Vector3.BACK)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, paint)
	return mesh


func _is_at_the_gap(player: Player) -> bool:
	var flat: Vector3 = player.global_position - global_position
	return Vector2(flat.x, flat.z).length() <= NEAR


func _own_player() -> Player:
	return _player_of(multiplayer.get_unique_id())


func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer and node.multiplayer == multiplayer:
			return node as Player
	return null
