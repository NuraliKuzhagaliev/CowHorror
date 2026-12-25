class_name Hud
extends Control
## Prompt, short messages, the tired-eyes darkening and the FPS counter.

## The screen darkens below this share of stamina.
const DARKEN_BELOW: float = 0.3
const DARKEN_STRENGTH: float = 0.6
const MESSAGE_SECONDS: float = 2.5
## Letters of a panicked line tremble this much (times the player's setting for shaking).
const SHAKE_LEVEL: float = 7.0

var _stamina: Stamina
var _message_left: float = 0.0
var _speech: SpeechTyper = SpeechTyper.new()
var _blip: AudioStreamPlayer
var _watched: DialogueDirector
var _watched_deaths: DeathDirector
## The chapter whose hints may be on the card.
var _chapter: int = 0
var _watched_notebook: Notebook

@onready var _prompt: Label = %Prompt
@onready var _message: Label = %Message
@onready var _fps: Label = %Fps
@onready var _connection: Label = %Connection
@onready var _darkness: ColorRect = %Darkness
@onready var _slots: Hotbar = %Slots
@onready var _ring: ProgressBar = %HoldRing
@onready var _subtitle: RichTextLabel = %Subtitle
@onready var _fade: ColorRect = %Fade
@onready var _goal_hint: GoalHint = %GoalHint
var _backpack: BackpackPanel = BackpackPanel.new()
var _inspect: InspectPanel = InspectPanel.new()
@onready var _notice: HudNotice = %Notice

var _player: Player
var _was_dead: bool = false
## What is on screen, as keys: the words are written again when the language changes.
var _prompt_key: String = ""
var _message_key: String = ""
var _message_names: Array = []


func _ready() -> void:
	_inspect.name = "Inspect"
	add_child(_inspect)
	_backpack.name = "Backpack"
	add_child(_backpack)


func _enter_tree() -> void:
	# A cutscene hides everything in this group (and puts it back).
	add_to_group(CutscenePlayer.HUD_GROUP)


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or not is_node_ready():
		return
	_write_prompt()
	_write_message()
	_write_subtitle()
	if _player != null:
		_show_inventory(_player.inventory)


func _process(delta: float) -> void:
	_fps.visible = OS.is_debug_build()
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	var is_dead: bool = _player != null and _player.is_dead
	if _was_dead and not is_dead:
		_on_prompt_changed("")
	_was_dead = is_dead
	if is_dead:
		var watched: Player = _player.spectator.target()
		_prompt.text = tr("UI_SPECTATING") % (tr(PlayerRegistry.CHARACTERS[watched.character]) if watched != null else "-")
	elif _player != null and _player.hiding.is_in_spot():
		_prompt.text = tr("PROMPT_LEAVE_SPOT") if _player.hiding.can_leave() else ""
	_message_left = maxf(_message_left - delta, 0.0)
	var objective: String = Notebook.current.objective_key if Notebook.current != null else ""
	_goal_hint.advance(delta, objective, _player != null and not is_dead and is_visible_in_tree() and not NotebookPanel.blocks_interaction(),
		Input.is_action_pressed(&"notebook"))
	_watch_dialogue()
	_watch_deaths()
	_advance_notice(delta, objective, is_dead)
	_advance_speech(delta)
	_message.visible = _message_left > 0.0
	if _stamina != null:
		# Only a winded player's view darkens (7 s of non-stop sprint), like the breathing.
		var tired: float = clampf(1.0 - _stamina.value / Stamina.MAXIMUM / DARKEN_BELOW, 0.0, 1.0) if _stamina.is_winded else 0.0
		(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", tired * DARKEN_STRENGTH)


## A card at the top of the screen (`HudNotice`): "objective updated" or a hint. Both are translation keys.
func show_notice(key: String, is_hint: bool = true) -> void:
	_notice.push(HudNotice.Kind.HINT if is_hint else HudNotice.Kind.OBJECTIVE, key)


func _advance_notice(delta: float, objective: String, is_dead: bool) -> void:
	if Notebook.current != _watched_notebook and Notebook.current != null:
		_watched_notebook = Notebook.current
		_watched_notebook.hint_given.connect(show_notice)
	var chapter: int = ChapterDirector.current.chapter if ChapterDirector.current != null else 0
	if chapter != _chapter:
		_chapter = chapter
		_notice.forget_hints()
	_notice.watch_objective(objective)
	_notice.advance(delta, _player != null and not is_dead and is_visible_in_tree() and not NotebookPanel.blocks_interaction(),
		Input.is_action_pressed(&"notebook"))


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
	_backpack.bind(player)
	_inspect.bind(player)


## Forgets the player, who is about to be removed.
func unbind() -> void:
	_stamina = null
	_on_prompt_changed("")
	_slots.show_hand("", false, "")
	_backpack.unbind()
	_inspect.unbind()
	_player = null
	_notice.clear()
	_ring.visible = false
	(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", 0.0)


func _on_hold_changed(progress: float) -> void:
	_ring.value = progress
	_ring.visible = progress > 0.0


func _on_prompt_changed(prompt_key: String) -> void:
	_prompt_key = prompt_key
	_write_prompt()


func _write_prompt() -> void:
	_prompt.text = "" if _prompt_key.is_empty() else "[E] %s" % tr(_prompt_key)


func _on_message_requested(message_key: String) -> void:
	show_message(message_key)


## What is in the hand (or both hands) and how full the backpack is.
func _show_inventory(inventory: Inventory) -> void:
	if not is_inside_tree():
		return
	var item: WorldItem = inventory.held_item()
	var line: String = "[%s] %s %d/%d" % [
		ControlBindings.label_of(Inventory.BACKPACK_ACTION), tr("UI_BACKPACK"), inventory.model.room_used(),
		InventoryModel.CAPACITY,
	]
	_slots.show_hand(tr(item.data.name_key) if item != null else "", inventory.model.heavy != "", line)


## Subtitles of what characters say, with the speaker's name in their colour. Both are translation keys.
func show_subtitle(speaker_key: String, line_key: String, colour: Color) -> void:
	_speech.say(speaker_key, line_key, colour)
	_write_subtitle()


## The words on the screen stop at once, in the middle of a letter.
func cut_speech() -> void:
	_speech.cut()
	_subtitle.visible = false


func _advance_speech(delta: float) -> void:
	var before: Dictionary = _speech.line
	var text: String = tr(before["text"]) if not before.is_empty() else ""
	if _speech.advance(delta, text) and is_visible_in_tree():
		_play_blip()
	if not is_same(before, _speech.line):
		_write_subtitle()
		text = tr(_speech.line["text"]) if not _speech.line.is_empty() else ""
	_subtitle.visible = not _speech.line.is_empty() and Settings.subtitles
	if _subtitle.visible:
		# The name and its colon are there at once.
		_subtitle.visible_characters = tr(_speech.line["speaker"]).length() + 2 + _speech.shown
		_subtitle.modulate.a = _speech.opacity(text)


func _play_blip() -> void:
	if _blip == null:
		_blip = AudioStreamPlayer.new()
		_blip.bus = Settings.BUS_VOICE
		_blip.max_polyphony = 2
		add_child(_blip)
	var speaker: String = _speech.line["speaker"]
	var mood: SpeechVoice.Mood = _speech.line["mood"]
	var spread: float = SpeechVoice.spread(speaker, mood)
	_blip.stream = SpeechVoice.blip(speaker)
	_blip.volume_db = SpeechVoice.volume_db(speaker, mood) + linear_to_db(maxf(_speech.opacity(tr(_speech.line["text"])), 0.05))
	_blip.pitch_scale = 1.0 + randf_range(-spread, spread)
	_blip.play()


func _write_subtitle() -> void:
	if _speech.line.is_empty():
		return
	var words: String = tr(_speech.line["text"]).replace("[", "[lb]")
	if _speech.line["mood"] == SpeechVoice.Mood.PANIC and Settings.camera_shake > 0.0:
		words = "[shake rate=22 level=%d connected=0]%s[/shake]" % [ceili(SHAKE_LEVEL * Settings.camera_shake), words]
	_subtitle.text = "[font_size=%d][color=#%s]%s:[/color] %s[/font_size]" % [roundi(16.0 * Settings.subtitle_size), (_speech.line["colour"] as Color).to_html(false), tr(_speech.line["speaker"]), words]


func _watch_deaths() -> void:
	if DeathDirector.current != _watched_deaths and DeathDirector.current != null:
		_watched_deaths = DeathDirector.current
		_watched_deaths.fade_changed.connect(_on_fade)
		_watched_deaths.friend_died.connect(_on_friend_died)


## The living may be in the middle of a chase: a word, nothing more.
func _on_friend_died(character: int) -> void:
	if _player != null and not _player.is_dead:
		show_message("MSG_FRIEND_DIED", [PlayerRegistry.CHARACTERS[character]])


func _on_fade(to_black: bool, seconds: float) -> void:
	create_tween().tween_property(_fade, "color:a", 1.0 if to_black else 0.0, seconds)


func _watch_dialogue() -> void:
	if DialogueDirector.current != _watched and DialogueDirector.current != null:
		_watched = DialogueDirector.current
		_watched.line_played.connect(show_subtitle)
		_watched.speech_cut.connect(cut_speech)


## A short line in the lower part of the screen: a translation key, and the keys of the names it mentions (%s).
func show_message(key: String, names: Array = []) -> void:
	_message_key = key
	_message_names = names
	_write_message()
	_message_left = MESSAGE_SECONDS


func _write_message() -> void:
	# A message may name the steering keys, whatever they are bound to.
	var text: String = tr(_message_key).format({"left": ControlBindings.label_of(&"move_left"), "right": ControlBindings.label_of(&"move_right"), "crouch": ControlBindings.label_of(&"crouch")})
	_message.text = text if _message_names.is_empty() else text % _message_names.map(tr)
