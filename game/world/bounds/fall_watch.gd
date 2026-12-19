class_name FallWatch
extends Node
## Whoever falls from a height is dead at once (docs/MAP_EDGES.md). Added by MapBounds for a map whose config names a
## `lethal_fall` or `deadly` places. The host alone judges, from the bodies as it sees them, and hands the dead to
## DeathDirector: the checkpoint and the rest of the team are its business.

## Host: this player has fallen to death, so many metres.
signal fell(player: Player, metres: float)

## Ground this far under the feet carries the body (a step down and a steep slope included).
const SOLE: float = 0.4
## Seen in one tick further than this from the last place, the body was put there by the game: no fall.
const JUMP: float = 3.0
## Nobody is judged this long after such a move, nor when the level has just appeared.
const GRACE_SECONDS: float = 0.5

var config: MapBoundsConfig

## By peer: the highest point since the feet were last on the ground, the last place, the time left without judgement.
var _peak: Dictionary[int, float] = {}
var _last: Dictionary[int, Vector3] = {}
var _grace: Dictionary[int, float] = {}


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.multiplayer == multiplayer and player.is_inside_tree():
			_watch(player, delta)


func _watch(player: Player, delta: float) -> void:
	var peer: int = player.get_multiplayer_authority()
	var at: Vector3 = player.global_position
	var was: Vector3 = _last.get(peer, Vector3.INF)
	_last[peer] = at
	_grace[peer] = maxf(_grace.get(peer, GRACE_SECONDS) - delta, 0.0)
	if not was.is_finite() or was.distance_to(at) > JUMP:
		_grace[peer] = GRACE_SECONDS
	if _grace[peer] > 0.0 or player.is_dead or player.is_climbing or player.hiding.is_in_spot() or CutscenePlayer.is_any_running():
		_peak[peer] = at.y
		return
	_peak[peer] = maxf(_peak[peer], at.y)
	var height: float = _peak[peer] - at.y
	if config.is_deadly(at):
		_kill(player, height)
	elif _stands(player, at):
		_peak[peer] = at.y
		if config.lethal_fall > 0.0 and height > config.lethal_fall:
			_kill(player, height)


func _stands(player: Player, at: Vector3) -> bool:
	# Level ground and teammates; never the own body.
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		at + Vector3.UP * 0.3, at + Vector3.DOWN * SOLE, 3, [player.get_rid()])
	return not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _kill(player: Player, height: float) -> void:
	var peer: int = player.get_multiplayer_authority()
	_peak[peer] = player.global_position.y
	_grace[peer] = GRACE_SECONDS
	fell.emit(player, height)
	if DeathDirector.current != null:
		DeathDirector.current.kill(peer)
