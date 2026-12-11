class_name Interactable
extends Node
## Marks its parent body as usable with E (docs/TECH_ARCHITECTURE.md section 11).
## The node must be named "Interactable" and be a direct child of a physics body.
## TAP happens at once. HOLD and COOP_HOLD fill a ring while E is held; COOP_HOLD needs two players
## holding at the same time. The host measures the time, so nobody can shorten it.

signal interacted(player: Player)
signal progress_changed(value: float)

enum Kind { TAP, HOLD, COOP_HOLD }

## The ring grows only while someone is within this distance of the body.
const MAX_HOLD_DISTANCE: float = 3.5
const SEND_STEP: float = 0.05
## An interrupted ring drains this many times faster than it filled.
const DRAIN_FACTOR: float = 3.0

## Translation key of the prompt, for example PROMPT_OPEN.
@export var prompt_key: String = ""
## True for actions on the user's own body, such as climbing. Others are decided by the host.
@export var is_local: bool = false
@export var kind: Kind = Kind.TAP
@export var hold_seconds: float = 1.0

## From 0 to 1; on every peer, as told by the host.
var progress: float = 0.0

var _holders: Dictionary[int, Player] = {}
var _sent: float = 0.0


func interact(player: Player) -> void:
	interacted.emit(player)


func required_holders() -> int:
	return 2 if kind == Kind.COOP_HOLD else 1


## Host only: a player starts or stops holding E on this.
func set_holding(player: Player, is_holding: bool) -> void:
	if kind == Kind.TAP:
		return
	var peer_id: int = player.get_multiplayer_authority()
	if is_holding:
		_holders[peer_id] = player
	else:
		_holders.erase(peer_id)


func _physics_process(delta: float) -> void:
	if kind == Kind.TAP or not multiplayer.is_server():
		return
	var body: Node3D = get_parent() as Node3D
	for peer_id: int in _holders.keys():
		var holder: Player = _holders[peer_id]
		if not is_instance_valid(holder) or holder.global_position.distance_to(body.global_position) > MAX_HOLD_DISTANCE:
			_holders.erase(peer_id)
	var before: float = progress
	if _holders.size() >= required_holders():
		progress = minf(progress + delta / hold_seconds, 1.0)
	else:
		progress = maxf(progress - delta * DRAIN_FACTOR / hold_seconds, 0.0)
	if progress >= 1.0:
		var first: Player = _holders.values()[0]
		_holders.clear()
		progress = 0.0
		_apply_progress.rpc(0.0)
		_sent = 0.0
		interact(first)
	elif absf(progress - _sent) >= SEND_STEP or (progress == 0.0 and before != 0.0):
		_sent = progress
		_apply_progress.rpc(progress)


@rpc("authority", "call_local", "unreliable_ordered")
func _apply_progress(value: float) -> void:
	progress = value
	progress_changed.emit(value)
