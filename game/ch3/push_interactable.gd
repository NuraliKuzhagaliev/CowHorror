class_name PushInteractable
extends Interactable
## A hold that goes faster with more hands (P6, docs/GDD.md section 11): one pusher fills the ring
## in 6 s, two or more in 3 s (`Ch3Rules.push_rate`). It drains when let go, like every hold.
## The host counts the pushers; once the ring is full the push is done for good.

signal pushed

var is_done: bool = false

var _pushers: Dictionary[int, Player] = {}
var _sent_value: float = 0.0


func _init() -> void:
	kind = Kind.HOLD


## It counts its own pushers in every tick.
func _ready() -> void:
	set_physics_process(true)


func set_holding(player: Player, is_holding: bool) -> void:
	var peer_id: int = player.get_multiplayer_authority()
	if is_holding and not is_done:
		_pushers[peer_id] = player
	else:
		_pushers.erase(peer_id)


## How many living players are pushing within reach right now.
func pusher_count() -> int:
	var body: Node3D = get_parent() as Node3D
	var count: int = 0
	for peer_id: int in _pushers.keys():
		var pusher: Player = _pushers[peer_id]
		if not is_instance_valid(pusher) or pusher.is_dead or pusher.global_position.distance_to(body.global_position) > MAX_HOLD_DISTANCE:
			_pushers.erase(peer_id)
		else:
			count += 1
	return count


## Host only: a slam from outside throws the push back.
func apply_slam() -> void:
	if not multiplayer.is_server() or is_done:
		return
	progress = Ch3Rules.after_slam(progress)
	_apply_progress.rpc(progress)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or is_done:
		return
	var count: int = pusher_count()
	if count > 0:
		progress = minf(progress + Ch3Rules.push_rate(count) * delta, 1.0)
	else:
		progress = maxf(progress - DRAIN_FACTOR * Ch3Rules.push_rate(1) * delta, 0.0)
	if progress >= 1.0:
		is_done = true
		_pushers.clear()
		_apply_progress.rpc(1.0)
		pushed.emit()
	elif absf(progress - _sent_value) >= SEND_STEP:
		_sent_value = progress
		_apply_progress.rpc(progress)


## Everybody: the leaf is shut for good (a reload or a late joiner).
func finish() -> void:
	is_done = true
	progress = 1.0
	prompt_key = ""
	progress_changed.emit(1.0)
