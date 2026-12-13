class_name StoryProp
extends StaticBody3D
## Something to look at and say something about: Arman's sneakers, a bell in the straw, the well.
## E marks it as inspected (host decides), everyone sees the same flag. It carries no game rule itself:
## the chapter's story listens to `inspected`.

signal inspected(prop: StoryProp)

@export var prompt_key: String = "PROMPT_READ"
## How often it may be used again, in seconds; 0 = once.
@export var cooldown: float = 0.0
## A line of a player after the first inspection (resolved with the character suffixes), if any.
@export var bark_id: String = ""

var found: bool = false

var _interactable: Interactable
var _ready_at: float = 0.0


func _ready() -> void:
	add_to_group(&"stateful")
	_interactable = Graybox.add_interactable(self, prompt_key)
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server():
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if found and (cooldown <= 0.0 or now < _ready_at):
		return
	_ready_at = now + cooldown
	var first: bool = not found
	_apply_found.rpc()
	if first and bark_id != "" and DialogueDirector.current != null:
		DialogueDirector.current.bark(bark_id, player)
	inspected.emit(self)


@rpc("authority", "call_local", "reliable")
func _apply_found() -> void:
	found = true


func get_state() -> Dictionary:
	return {"found": found}


func set_state(state: Dictionary) -> void:
	_apply_set.rpc(str(state.get("found", false)) == "true")


@rpc("authority", "call_local", "reliable")
func _apply_set(value: bool) -> void:
	found = value


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and found:
		_apply_found.rpc_id(peer_id)
