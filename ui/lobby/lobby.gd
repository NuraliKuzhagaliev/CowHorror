class_name Lobby
extends Control
## The meeting under the bridge before the game: each friend rolls up on their own bike and rings, they hear each other
## (`LobbyVoice`), and ready is a bell. On the flip screen of Arman's camcorder stand the four heroes (a free one can be
## taken, a friend can be muted, and by the host sent away), the bell for a guest and Start for the host, the invitation, the
## microphone and the way out.
## The host decides everything (`Net`); this only shows it and asks.

## The player wants back to the first screen.
signal leave_requested

const MAIN: String = "main"
const FRIENDS: String = "friends"
## The host's page about one friend: no sound of them, or out of the game with them.
const FRIEND: String = "friend"
const COLOURS: Array[Color] = [Color(0.86, 0.2, 0.18), Color(0.25, 0.45, 0.95), Color(0.25, 0.7, 0.35), Color(0.95, 0.75, 0.2)]
const MESSAGE_AT: Rect2 = Rect2(392.0, 304.0, 352.0, 60.0)
## How long the lobby stays after Start when no loading screen comes (seconds).
const STAYS: float = 3.0
## Two bells no closer than this (seconds): somebody may try all four heroes.
const BELL_GAP: float = 0.35
const BELL_DB: float = -8.0
const NAME_ABOVE: float = 13.0

var riders: LobbyRiders

@onready var voice: LobbyVoice = $Voice as LobbyVoice

var _view: Control
var _stage: MenuStage
var _screen: CameraPanel
var _heroes: Array[CameraRow] = []
var _plates: Array[Label] = []
var _ready_button: CameraRow
var _start_button: CameraRow
var _invite_button: CameraRow
var _voice_button: CameraRow
var _leave_button: CameraRow
var _code_label: Label
var _friends: VBoxContainer
var _friend_name: Label
var _mute_button: CameraRow
var _remove_button: CameraRow
## Whom that page is about (0: nobody).
var _friend: int = 0
var _message: Label
## What is said while the host has not let us in yet (a translation key).
var _waiting: String = ""
var _is_starting: bool = false
## Who stood where at the last look: hero -> [peer, ready].
var _seen: Dictionary[int, Array] = {}
## The first look at a lobby others are in already: they were here before us.
var _is_first_look: bool = true
var _was_in: bool = false
var _bell_clock: float = 0.0


func _ready() -> void:
	Net.registry_changed.connect(_refresh)
	MenuSounds.create(self, "Leave")
	Net.started.connect(_on_started)
	visibility_changed.connect(_on_visibility_changed)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


## Shows the lobby. `waiting`: what is going on while nobody has let us in yet.
func open(waiting: String = "NET_CONNECTING") -> void:
	_waiting = waiting
	_is_starting = false
	if _view == null:
		_seen.clear()
		_is_first_look = true
		_was_in = false
		_build()
		voice.open()
	visible = true
	set_process(true)
	_screen.turn_to(MAIN)
	_refresh()


## The view is there only while it is seen: its pictures take memory the level needs.
func _on_visibility_changed() -> void:
	if visible or _view == null:
		return
	set_process(false)
	voice.close()
	_view.queue_free()
	_view = null
	_friend = 0
	riders = null
	_heroes.clear()
	_plates.clear()


# ---- building it ----------------------------------------------------------------------------------------------------------

func _build() -> void:
	_view = Control.new()
	_view.name = "View"
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	riders = LobbyRiders.new()
	riders.rang.connect(func(_hero: int) -> void: _ring())
	_stage = MenuStage.create(MenuPlace.Place.LOBBY)
	_stage.painter = riders.paint
	_view.add_child(_stage)
	for hero: int in PlayerRegistry.CHARACTERS.size():
		var plate: Label = CameraPanel.make_strip(TapeDraw.INK)
		plate.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		plate.visible = false
		_stage.add_child(plate)
		_plates.append(plate)
	_screen = CameraPanel.create(_stage)
	_build_main_page()
	_friends = _screen.add_page(FRIENDS, "LOBBY_FRIENDS")
	_build_friend_page()
	_message = CameraPanel.make_strip(TapeDraw.AMBER)
	_message.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_view.add_child(_message)
	_stage.laid_out.connect(_lay_out)
	_lay_out()


func _build_main_page() -> void:
	var page: VBoxContainer = _screen.add_page(MAIN, "LOBBY_TITLE")
	for hero: int in PlayerRegistry.CHARACTERS.size():
		var row: CameraRow = CameraRow.create("", _on_hero_pressed.bind(hero))
		row.name = "Hero%d" % hero
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.mark = COLOURS[hero]
		page.add_child(row)
		_heroes.append(row)
	_ready_button = _add_row(page, "Ready", "UI_READY_BUTTON", _toggle_ready)
	_start_button = _add_row(page, "Start", "UI_START", Net.start_game)
	_invite_button = _add_row(page, "Invite", "UI_INVITE", _on_invite_pressed)
	_voice_button = _add_row(page, "Microphone", "", _next_voice_mode)
	_voice_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_leave_button = _add_row(page, "Leave", "LOBBY_LEAVE", func() -> void: leave_requested.emit())
	_code_label = CameraPanel.make_note()
	_code_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	page.add_child(_code_label)


func _build_friend_page() -> void:
	var page: VBoxContainer = _screen.add_page(FRIEND, "")
	_friend_name = CameraPanel.make_note()
	# Somebody else's name: shown as it is, never looked up as a key.
	_friend_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	page.add_child(_friend_name)
	_mute_button = _add_row(page, "Mute", "LOBBY_MUTE", _on_mute_pressed)
	_remove_button = _add_row(page, "Remove", "UI_REMOVE_PLAYER", _on_remove_pressed)
	# Whoever goes on to another line has thought better of it.
	_remove_button.focus_exited.connect(func() -> void: _remove_button.text = "UI_REMOVE_PLAYER")
	_add_row(page, "Back", "UI_BACK", func() -> void: _screen.turn_to(MAIN))
	var note: Label = CameraPanel.make_note("UI_REMOVE_NOTE")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(note)


func _add_row(page: VBoxContainer, called: String, key: String, action: Callable) -> CameraRow:
	var row: CameraRow = CameraRow.create(key, action)
	row.name = called
	page.add_child(row)
	return row


func _lay_out() -> void:
	var there: Rect2 = _stage.on_screen(MESSAGE_AT)
	_message.position = there.position
	_message.size = Vector2(there.size.x, 0.0)
	for hero: int in _plates.size():
		_place_plate(hero)


## The name stands over the head.
func _place_plate(hero: int) -> void:
	var plate: Label = _plates[hero]
	plate.reset_size()
	var above: Vector2 = _stage.on_screen(Rect2(riders.sheets.head(hero) - Vector2(0.0, NAME_ABOVE), Vector2.ZERO)).position
	plate.position = (above - Vector2(plate.size.x * 0.5, 0.0)).round()


# ---- who is here ------------------------------------------------------------------------------------------------------------

func _refresh() -> void:
	if _view == null:
		return
	_follow_the_registry()
	var registry: PlayerRegistry = Net.registry
	var me: int = multiplayer.get_unique_id()
	# Until the host has given us a place there is nothing to press but the way out.
	var is_in: bool = registry.entries.has(me)
	for hero: int in _heroes.size():
		_write_hero(hero, registry.owner_of(hero), is_in)
	_screen.corner.text = "%d/%d" % [registry.entries.size(), PlayerRegistry.MAX_PLAYERS] if is_in else ""
	_ready_button.visible = not multiplayer.is_server()
	_ready_button.disabled = not is_in
	var am_ready: bool = is_in and bool(registry.entries[me]["ready"])
	_ready_button.side = tr("UI_ON") if am_ready else "[%s]" % ControlBindings.label_of(&"bike_bell")
	_ready_button.side_colour = TapeDraw.AMBER if am_ready else CameraPanel.QUIET
	_start_button.visible = multiplayer.is_server()
	_start_button.disabled = not registry.can_start()
	_invite_button.visible = Net.steam.lobby_id != 0
	_code_label.visible = Net.steam.lobby_id != 0
	_code_label.text = tr("UI_LOBBY_CODE") % Net.steam.lobby_id
	_write_voice_mode()
	_write_friend_page()
	if is_in and not _was_in:
		# Let in: the keys go from the way out to the bell.
		(_start_button if _start_button.visible else _ready_button).grab_focus()
	_was_in = is_in
	_message.text = _message_text()
	_message.reset_size()
	_lay_out()


## Whoever is new rolls up, whoever has just got ready rings, whoever has left is gone.
func _follow_the_registry() -> void:
	var now: Dictionary[int, Array] = {}
	var me: int = multiplayer.get_unique_id()
	for peer_id: int in Net.registry.entries:
		var entry: Dictionary = Net.registry.entries[peer_id]
		now[int(entry["character"])] = [peer_id, bool(entry["ready"])]
	for hero: int in PlayerRegistry.CHARACTERS.size():
		var before: Array = _seen.get(hero, [])
		var after: Array = now.get(hero, [])
		if after.is_empty():
			if not before.is_empty():
				riders.go_away(hero)
		elif before.is_empty() or before[0] != after[0]:
			if _is_first_look and after[0] != me:
				riders.stand(hero)
			else:
				riders.roll_up(hero)
		elif bool(after[1]) and not bool(before[1]):
			riders.say_ready(hero)
	for before: Array in _seen.values():
		if not Net.registry.entries.has(int(before[0])):
			voice.forget(int(before[0]))
	_seen = now
	_is_first_look = _is_first_look and now.is_empty()
	_stage.redraw()


func _write_hero(hero: int, peer_id: int, is_in: bool) -> void:
	var row: CameraRow = _heroes[hero]
	var hero_name: String = tr(PlayerRegistry.CHARACTERS[hero])
	row.disabled = not is_in
	if peer_id == 0:
		row.text = hero_name
		row.side = tr("LOBBY_TAKE") if is_in else ""
		row.side_colour = CameraPanel.QUIET
	else:
		row.text = "%s  %s" % [hero_name, _who(peer_id)]
		row.side = _how(peer_id)
		row.side_colour = TapeDraw.AMBER if peer_id == 1 or bool(Net.registry.entries[peer_id]["ready"]) else CameraPanel.QUIET
	_plates[hero].text = hero_name


## Whoever has left takes their page along.
func _write_friend_page() -> void:
	if _friend == 0:
		return
	if not Net.registry.entries.has(_friend):
		_friend = 0
		if _screen.page == FRIEND:
			_screen.turn_to(MAIN)
		return
	var entry: Dictionary = Net.registry.entries[_friend]
	_screen.retitle(FRIEND, PlayerRegistry.CHARACTERS[int(entry["character"])])
	_friend_name.text = readable(PlayerRegistry.account_of(entry))
	_friend_name.visible = _friend_name.text != ""
	_mute_button.text = "LOBBY_UNMUTE" if voice.muted.has(_friend) else "LOBBY_MUTE"


## "you", or what their account is called.
func _who(peer_id: int) -> String:
	if peer_id == multiplayer.get_unique_id():
		return "(%s)" % tr("UI_YOU")
	return Pixel.cut(readable(PlayerRegistry.account_of(Net.registry.entries[peer_id])), 96)


## A name in the letters this screen has.
static func readable(text: String) -> String:
	var kept: String = ""
	for letter: String in text:
		if letter == " " or Pixel.FONT.has_char(letter.unicode_at(0)):
			kept += letter
	return kept.strip_edges()


func _how(peer_id: int) -> String:
	if voice.muted.has(peer_id):
		return tr("LOBBY_MUTED")
	if peer_id == 1:
		return tr("UI_HOST")
	return tr("UI_READY") if bool(Net.registry.entries[peer_id]["ready"]) else tr("LOBBY_NOT_READY")


func _message_text() -> String:
	var hint: String = ""
	if Net.registry.entries.size() > 1 and not _is_starting:
		hint = "LOBBY_FRIEND_HINT" if multiplayer.is_server() else "LOBBY_MUTE_HINT" if Net.steam.is_available else ""
	return _what_is_going_on() + ("\n" + tr(hint) if hint != "" else "")


## One line about what everybody is waiting for.
func _what_is_going_on() -> String:
	var registry: PlayerRegistry = Net.registry
	if _is_starting:
		return tr("LOBBY_STARTS")
	if not registry.entries.has(multiplayer.get_unique_id()):
		return tr(_waiting)
	if registry.entries.size() == 1:
		return tr("LOBBY_ALONE")
	var late: PackedStringArray = []
	for peer_id: int in registry.entries:
		if peer_id != 1 and not bool(registry.entries[peer_id]["ready"]):
			late.append(tr(PlayerRegistry.CHARACTERS[int(registry.entries[peer_id]["character"])]))
	if not late.is_empty():
		return tr("LOBBY_WAITS") % ", ".join(late)
	return tr("LOBBY_HOST_CAN_START" if multiplayer.is_server() else "LOBBY_WAITS_FOR_HOST")


# ---- what is pressed --------------------------------------------------------------------------------------------------------

## A free hero is taken; a friend is heard or not. The host may also send them away: a page of its own asks which.
func _on_hero_pressed(hero: int) -> void:
	var holder: int = Net.registry.owner_of(hero)
	if holder == 0:
		Net.choose_character(hero)
	elif holder != multiplayer.get_unique_id():
		if multiplayer.is_server():
			_open_friend_page(holder)
		else:
			voice.toggle_mute(holder)
			_refresh()


func _open_friend_page(peer_id: int) -> void:
	_friend = peer_id
	_remove_button.text = "UI_REMOVE_PLAYER"
	_write_friend_page()
	_screen.turn_to(FRIEND)
	# Always on the harmless one first, wherever the keys were the last time.
	_mute_button.grab_focus()


func _on_mute_pressed() -> void:
	voice.toggle_mute(_friend)
	_refresh()


## It asks once more: whoever is removed cannot come back into this game.
func _on_remove_pressed() -> void:
	if _remove_button.text != "UI_REMOVE_SURE":
		_remove_button.text = "UI_REMOVE_SURE"
		return
	Net.remove_player(_friend)
	_screen.turn_to(MAIN)


func _toggle_ready() -> void:
	var entry: Dictionary = Net.registry.entries.get(multiplayer.get_unique_id(), {})
	if not entry.is_empty():
		Net.set_ready(not bool(entry["ready"]))


func _next_voice_mode() -> void:
	Settings.voice_mode = ((Settings.voice_mode + 1) % Settings.VoiceMode.size()) as Settings.VoiceMode
	Settings.save_voice()
	_write_voice_mode()


func _write_voice_mode() -> void:
	_voice_button.disabled = not Net.steam.is_available
	if not Net.steam.is_available:
		_voice_button.text = tr("LOBBY_VOICE_STEAM")
		return
	match Settings.voice_mode:
		Settings.VoiceMode.PUSH_TO_TALK:
			_voice_button.text = tr("LOBBY_VOICE_HOLD").format({"key": ControlBindings.label_of(VoiceChat.ACTION)})
		Settings.VoiceMode.OPEN_MIC:
			_voice_button.text = tr("LOBBY_VOICE_OPEN")
		Settings.VoiceMode.OFF:
			_voice_button.text = tr("LOBBY_VOICE_OFF")


## The first Esc goes to the way out, the second takes it: nobody leaves their friends by accident. The key of the bell is
## the ready button too.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or _view == null or _is_starting:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		if _screen.page != MAIN:
			_screen.turn_to(MAIN)
		elif _leave_button.has_focus():
			leave_requested.emit()
		else:
			_leave_button.grab_focus()
	elif event.is_action_pressed(&"bike_bell") and not event.is_echo() and not multiplayer.is_server():
		_toggle_ready()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_invite_pressed() -> void:
	if Net.steam.has_overlay():
		Net.steam.open_invite_overlay()
	for child: Node in _friends.get_children():
		_friends.remove_child(child)
		child.queue_free()
	var friends: Dictionary[int, String] = Net.steam.online_friends()
	if friends.is_empty():
		_friends.add_child(CameraPanel.make_note("UI_NO_FRIENDS"))
	for id: int in friends:
		var row: CameraRow = CameraRow.create(friends[id], func() -> void: pass)
		# A friend's name is not a translation key.
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.pressed.connect(_invite.bind(id, row))
		_friends.add_child(row)
	_friends.add_child(CameraRow.create("UI_BACK", _screen.turn_to.bind(MAIN)))
	_screen.turn_to(FRIENDS)


func _invite(friend_id: int, row: CameraRow) -> void:
	if Net.steam.invite(friend_id):
		row.side = Pixel.MAIL
		row.side_colour = TapeDraw.AMBER


# ---- while it is open -------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	# As in the main menu: whatever comes into the world behind it does not take the pointer away.
	if is_visible_in_tree() and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _view == null:
		return
	_bell_clock -= delta
	if riders.advance(delta):
		_stage.redraw()
	for hero: int in _plates.size():
		var peer_id: int = Net.registry.owner_of(hero)
		_plates[hero].visible = peer_id != 0 and riders.is_here(hero)
		_show_voice(hero, peer_id != 0 and voice.is_speaking(peer_id))


## A note beside the name of whoever is speaking.
func _show_voice(hero: int, is_speaking: bool) -> void:
	var text: String = tr(PlayerRegistry.CHARACTERS[hero]) + (" " + Pixel.NOTE if is_speaking else "")
	if _plates[hero].text != text:
		_plates[hero].text = text
		_plates[hero].add_theme_color_override(&"font_color", TapeDraw.AMBER if is_speaking else TapeDraw.INK)
		_place_plate(hero)


func _ring() -> void:
	if _bell_clock > 0.0:
		return
	_bell_clock = BELL_GAP
	var heard: AudioStreamPlayer = AudioStreamPlayer.new()
	heard.stream = AiSfx.stream(BikeBell.TAKES[BikeBell.Voice.CALM])
	heard.bus = Settings.BUS_SFX
	heard.volume_db = BELL_DB
	# On the lobby itself: the bell of the start rings on under the loading screen.
	add_child(heard)
	heard.finished.connect(heard.queue_free)
	heard.play()


## The host has pressed Start: one more bell, and the lobby stays until the loading screen is there.
func _on_started() -> void:
	if not visible or _view == null:
		return
	_is_starting = true
	voice.close()
	_bell_clock = 0.0
	_ring()
	_message.text = tr("LOBBY_STARTS")
	_message.reset_size()
	for row: Node in _view.find_children("*", "Button", true, false):
		(row as Button).disabled = true
	create_tween().tween_callback(func() -> void:
		if _is_starting:
			visible = false).set_delay(STAYS)
