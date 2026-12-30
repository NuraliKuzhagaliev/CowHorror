class_name BoostSpot
extends StaticBody3D
## A marked spot: one player gives a boost, and for a short time another can climb a ledge
## that is too high alone (docs/MOVEMENT_CONTROLS.md section 7).

const ACTIVE_SECONDS: float = 2.0
## How much higher a ledge can be when someone gives a boost.
const EXTRA_HEIGHT: float = 0.9

var is_active: bool = false
## Peer id of the player giving the boost.
var booster_id: int = 0

var _timer: SceneTreeTimer


func _ready() -> void:
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	if is_active:
		return
	_apply_boost.rpc(true, player.get_multiplayer_authority())
	_timer = get_tree().create_timer(ACTIVE_SECONDS, false)
	_timer.timeout.connect(func() -> void: _apply_boost.rpc(false, 0))


@rpc("authority", "call_local", "reliable")
func _apply_boost(active: bool, peer_id: int) -> void:
	is_active = active
	booster_id = peer_id
