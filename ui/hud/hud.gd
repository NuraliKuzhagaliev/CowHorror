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


func _process(delta: float) -> void:
	_fps.visible = OS.is_debug_build()
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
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


## Forgets the player, who is about to be removed.
func unbind() -> void:
	_stamina = null
	_prompt.text = ""
	(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", 0.0)


func _on_prompt_changed(prompt_key: String) -> void:
	_prompt.text = "" if prompt_key.is_empty() else "[E] %s" % tr(prompt_key)


func _on_message_requested(message_key: String) -> void:
	show_message(tr(message_key))


## A short line in the lower part of the screen.
func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS
