class_name Hud
extends Control
## Prompt, short messages, the tired-eyes darkening and the FPS counter.

## The screen darkens below this share of stamina.
const DARKEN_BELOW: float = 0.3
const DARKEN_STRENGTH: float = 0.6
const MESSAGE_SECONDS: float = 2.5

var _stamina: Stamina
var _message_left: float = 0.0

@onready var _prompt: Label = %Prompt
@onready var _message: Label = %Message
@onready var _fps: Label = %Fps
@onready var _connection: Label = %Connection
@onready var _darkness: ColorRect = %Darkness
@onready var _slots: Label = %Slots
@onready var _ring: ProgressBar = %HoldRing

var _player: Player


func _process(delta: float) -> void:
	_fps.visible = OS.is_debug_build()
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if _player != null and _player.hiding.is_hidden():
		_prompt.text = tr("PROMPT_LEAVE_SPOT") if _player.hiding.can_leave() else ""
	_message_left = maxf(_message_left - delta, 0.0)
	_message.visible = _message_left > 0.0
	if _stamina != null:
		var tired: float = clampf(1.0 - _stamina.value / Stamina.MAXIMUM / DARKEN_BELOW, 0.0, 1.0)
		(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", tired * DARKEN_STRENGTH)


## The line under the FPS counter that says whether anyone is connected.
func show_connection(text: String) -> void:
	_connection.text = text


## Shows the prompts and messages of this player.
func bind(player: Player) -> void:
	_stamina = player.get_node(^"%Stamina")
	(player.get_node(^"%Interactor") as Interactor).prompt_changed.connect(_on_prompt_changed)
	player.message_requested.connect(_on_message_requested)
	_player = player
	(player.get_node(^"%Interactor") as Interactor).hold_changed.connect(_on_hold_changed)
	player.inventory.changed.connect(_show_inventory.bind(player.inventory))
	_show_inventory(player.inventory)


## Forgets the player, who is about to be removed.
func unbind() -> void:
	_stamina = null
	_prompt.text = ""
	_slots.text = ""
	_player = null
	_ring.visible = false
	(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", 0.0)


func _on_hold_changed(progress: float) -> void:
	_ring.value = progress
	_ring.visible = progress > 0.0


func _on_prompt_changed(prompt_key: String) -> void:
	_prompt.text = "" if prompt_key.is_empty() else "[E] %s" % tr(prompt_key)


func _on_message_requested(message_key: String) -> void:
	show_message(tr(message_key))


## The four slots, the chosen one in brackets; a heavy item replaces them.
func _show_inventory(inventory: Inventory) -> void:
	var model: InventoryModel = inventory.model
	var item: WorldItem = inventory.held_item()
	if model.heavy != "" and item != null:
		_slots.text = tr(item.data.name_key)
		return
	var parts: PackedStringArray = []
	for slot: int in InventoryModel.SLOTS:
		var path: String = model.slots[slot]
		var carried: WorldItem = get_node_or_null(path) as WorldItem if path != "" else null
		var title: String = tr(carried.data.name_key) if carried != null else "—"
		var text: String = "%d %s" % [slot + 1, title]
		parts.append("[ %s ]" % text if slot == model.selected else text)
	_slots.text = "    ".join(parts)


## A short line in the lower part of the screen.
func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS
