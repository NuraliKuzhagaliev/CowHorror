class_name Hud
extends Control
## Prompt, short messages, the tired-eyes darkening and the FPS counter.

## The screen darkens below this share of stamina.
const DARKEN_BELOW: float = 0.3
const DARKEN_STRENGTH: float = 0.6
const MESSAGE_SECONDS: float = 2.5
## Work heard this far (metres) has the sign of loud work: the farmer takes no notice of less.
const LOUD_FROM: float = 8.0
const PROMPT_TAP: String = "UI_PROMPT_TAP"
const PROMPT_HOLD: String = "UI_PROMPT_HOLD"

var _stamina: Stamina
var _message_left: float = 0.0
var _aside: SpeechLabel = SpeechLabel.make_aside()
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
@onready var _ring: HoldRing = %HoldRing
@onready var _subtitle: SpeechLabel = %Subtitle
@onready var _fade: ColorRect = %Fade
@onready var _goal_hint: GoalHint = %GoalHint
var _backpack: BackpackPanel = BackpackPanel.new()
var _inspect: InspectPanel = InspectPanel.new()
var _papers: PaperReader = PaperReader.new()
var _mug_sign: MugSign = MugSign.new()
@onready var _notice: HudNotice = %Notice

var _player: Player
var _was_dead: bool = false
## What is on screen, as keys: the words are written again when the language changes.
var _prompt_key: String = ""
var _message_key: String = ""
var _message_names: Array = []


func _ready() -> void:
	add_child(_aside)
	_inspect.name = "Inspect"
	add_child(_inspect)
	_backpack.name = "Backpack"
	add_child(_backpack)
	_papers.name = "Papers"
	add_child(_papers)
	_mug_sign.name = "MugSign"
	add_child(_mug_sign)
	move_child(_mug_sign, _prompt.get_index())


func _enter_tree() -> void:
	# A cutscene hides everything in this group (and puts it back).
	add_to_group(CutscenePlayer.HUD_GROUP)


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or not is_node_ready():
		return
	_write_prompt()
	_write_message()
	_subtitle.write()
	_aside.write()
	if _player != null:
		_show_inventory(_player.inventory)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		# Behind the main menu and in the lobby: nothing is written anew, only a message grows old.
		_message_left = maxf(_message_left - delta, 0.0)
		return
	_fps.visible = Settings.show_fps or OS.is_debug_build()
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	var is_dead: bool = _player != null and _player.is_dead
	if is_dead and not _was_dead:
		NotebookPanel.close_page()
	if _was_dead and not is_dead:
		_on_prompt_changed("")
	_was_dead = is_dead
	if is_dead:
		var watched: Player = _player.spectator.target()
		_prompt.text = tr("UI_SPECTATING") % tr(PlayerRegistry.CHARACTERS[watched.character]) if watched != null else ""
	elif _player != null and _player.hiding.is_in_spot():
		_prompt.text = _with_keys(tr("PROMPT_LEAVE_SPOT")) if _player.hiding.can_leave() else ""
	# The scale of the camcorder is where the hand and the backpack are written, and the hand holds the camcorder.
	# A chapter's card has the screen for itself.
	_slots.visible = (TapeLog.current == null or not TapeLog.current.view_is_up()) and get_tree().get_node_count_in_group(ChapterCard.GROUP) == 0
	_message_left = maxf(_message_left - delta, 0.0)
	var objective: String = Notebook.current.objective_key if Notebook.current != null else ""
	_goal_hint.advance(delta, objective, _player != null and not is_dead and _is_seen(_goal_hint) and not NotebookPanel.blocks_interaction(),
		Input.is_action_pressed(&"notebook"))
	_watch_dialogue()
	_watch_deaths()
	_advance_notice(delta, objective, is_dead)
	_mug_sign.show_for(MugGame.current, _player if is_instance_valid(_player) and not is_dead and not NotebookPanel.blocks_interaction() else null)
	_subtitle.advance(delta)
	_aside.advance(delta)
	_message.visible = _message_left > 0.0
	if _stamina != null:
		# Only a winded player's view darkens (7 s of non-stop sprint), like the breathing.
		var tired: float = clampf(1.0 - _stamina.value / Stamina.MAXIMUM / DARKEN_BELOW, 0.0, 1.0) if _stamina.is_winded else 0.0
		var strain: float = _player.hiding.strain if _player != null else 0.0
		(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", maxf(tired * DARKEN_STRENGTH, strain))


## A card at the top of the screen (`HudNotice`): "objective updated" or a hint. Both are translation keys.
func show_notice(key: String, is_hint: bool = true, codes: Dictionary = {}) -> void:
	_notice.push(HudNotice.Kind.HINT if is_hint else HudNotice.Kind.OBJECTIVE, key, codes)


func _on_hint_given(key: String, codes: Dictionary) -> void:
	show_notice(key, true, codes)


func _advance_notice(delta: float, objective: String, is_dead: bool) -> void:
	if Notebook.current != _watched_notebook and Notebook.current != null:
		_watched_notebook = Notebook.current
		_watched_notebook.hint_given.connect(_on_hint_given)
	var chapter: int = ChapterDirector.current.chapter if ChapterDirector.current != null else 0
	if chapter != _chapter:
		_chapter = chapter
		_notice.forget_hints()
	_notice.watch_objective(objective)
	_notice.advance(delta, _player != null and not is_dead and _is_seen(_notice) and not NotebookPanel.blocks_interaction(),
		Input.is_action_pressed(&"notebook"))


## A scene that wants the eyes for itself and in which they still speak: nothing is left on the screen but the lines (and
## what darkens it). By the layer, so that it never fights with what each part does with its own `visible`.
func only_speech(on: bool) -> void:
	var stays: Array[CanvasItem] = [_subtitle, _aside, _fade, _darkness]
	for node: Node in get_children():
		var part: CanvasItem = node as CanvasItem
		if part != null and not stays.has(part):
			part.visibility_layer = 0 if on else 1


## Not while a scene has taken the screen for the speech alone: a card that cannot be seen waits.
func _is_seen(part: CanvasItem) -> bool:
	return is_visible_in_tree() and part.visibility_layer != 0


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
	NotebookPanel.close_page()
	_ring.visible = false
	(_darkness.material as ShaderMaterial).set_shader_parameter(&"strength", 0.0)


func _on_hold_changed(progress: float) -> void:
	_ring.value = progress
	_ring.visible = progress > 0.0
	var focus: Interactable = _focus()
	_ring.is_loud = focus != null and focus.loudness >= LOUD_FROM


func _on_prompt_changed(prompt_key: String) -> void:
	_prompt_key = prompt_key
	_write_prompt()


## The key, whether it is pressed or held, and what it does.
func _write_prompt() -> void:
	if _prompt_key.is_empty():
		_prompt.text = ""
		return
	var focus: Interactable = _focus()
	var how: String = PROMPT_HOLD if focus != null and focus.kind != Interactable.Kind.TAP else PROMPT_TAP
	_prompt.text = _with_keys(tr(how) % tr(_prompt_key))


func _focus() -> Interactable:
	return (_player.get_node(^"%Interactor") as Interactor).focus if _player != null else null


## A text may name keys, whatever they are bound to.
static func _with_keys(text: String) -> String:
	return text.format({
		"use": ControlBindings.label_of(&"interact"), "walk": ControlBindings.label_of(&"push_bike"), "breath": ControlBindings.label_of(&"hold_breath"),
	})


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
	_subtitle.say(speaker_key, line_key, colour)


## Something said beside the way, not to the team: smaller, over the other line.
func show_aside(speaker_key: String, line_key: String, colour: Color) -> void:
	_aside.say(speaker_key, line_key, colour)


func cut_speech() -> void:
	_subtitle.cut()
	_aside.cut()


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


func _on_line_began(speaker_key: String, line_key: String, seconds: float) -> void:
	if is_instance_valid(_watched):
		_watched.line_began.emit(speaker_key, line_key, seconds)


func _watch_dialogue() -> void:
	if DialogueDirector.current != _watched and DialogueDirector.current != null:
		_watched = DialogueDirector.current
		_watched.line_played.connect(show_subtitle)
		if not _subtitle.began.is_connected(_on_line_began):
			_subtitle.began.connect(_on_line_began)
		_watched.aside_played.connect(show_aside)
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
