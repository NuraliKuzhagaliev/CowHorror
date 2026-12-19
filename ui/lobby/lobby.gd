extends PanelContainer
## Four slots: pick a character, press Ready; the host presses Start.

@onready var _slots: VBoxContainer = %Slots
@onready var _characters: HBoxContainer = %Characters
@onready var _ready_button: Button = %Ready
@onready var _start_button: Button = %Start
@onready var _invite_button: Button = %Invite
@onready var _friends: VBoxContainer = %Friends
var _code_label: Label


func _ready() -> void:
	for character: int in PlayerRegistry.CHARACTERS.size():
		var button: Button = Button.new()
		button.text = PlayerRegistry.CHARACTERS[character]
		button.pressed.connect(Net.choose_character.bind(character))
		_characters.add_child(button)
	for slot: int in PlayerRegistry.MAX_PLAYERS:
		_slots.add_child(Label.new())
	_ready_button.toggled.connect(Net.set_ready)
	_start_button.pressed.connect(Net.start_game)
	_invite_button.pressed.connect(_on_invite_pressed)
	Net.registry_changed.connect(_refresh)
	_code_label = Label.new()
	_code_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_invite_button.get_parent().add_child(_code_label)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


## Shows the lobby from a clean state.
func open() -> void:
	_ready_button.set_pressed_no_signal(false)
	_clear_friends()
	visible = true
	_refresh()


func _refresh() -> void:
	var registry: PlayerRegistry = Net.registry
	var peers: Array = registry.entries.keys()
	peers.sort()
	for slot: int in PlayerRegistry.MAX_PLAYERS:
		var label: Label = _slots.get_child(slot)
		label.text = _describe(peers[slot]) if slot < peers.size() else tr("UI_EMPTY_SLOT")
	var me: int = multiplayer.get_unique_id()
	# Until the host has given us a slot there is nothing to press.
	var is_in: bool = registry.entries.has(me)
	for character: int in PlayerRegistry.CHARACTERS.size():
		var holder: int = registry.owner_of(character)
		(_characters.get_child(character) as Button).disabled = not is_in or (holder != 0 and holder != me)
	_ready_button.visible = not multiplayer.is_server()
	_ready_button.disabled = not is_in
	_start_button.visible = multiplayer.is_server()
	_start_button.disabled = not registry.can_start()
	_invite_button.visible = Net.steam.lobby_id != 0
	_code_label.visible = Net.steam.lobby_id != 0
	_code_label.text = tr("UI_LOBBY_CODE") % Net.steam.lobby_id


func _on_invite_pressed() -> void:
	if Net.steam.has_overlay():
		Net.steam.open_invite_overlay()
	_clear_friends()
	var friends: Dictionary[int, String] = Net.steam.online_friends()
	if friends.is_empty():
		var nobody: Label = Label.new()
		nobody.text = "UI_NO_FRIENDS"
		_friends.add_child(nobody)
	for id: int in friends:
		var button: Button = Button.new()
		button.text = friends[id]
		# A friend's name is not a translation key.
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(_invite.bind(id, button))
		_friends.add_child(button)
	(%FriendsScroll as ScrollContainer).visible = true


func _invite(friend_id: int, button: Button) -> void:
	if Net.steam.invite(friend_id):
		button.disabled = true


func _clear_friends() -> void:
	(%FriendsScroll as ScrollContainer).visible = false
	for child: Node in _friends.get_children():
		child.queue_free()


func _describe(peer_id: int) -> String:
	var entry: Dictionary = Net.registry.entries[peer_id]
	var text: String = tr(PlayerRegistry.CHARACTERS[entry["character"]])
	if peer_id == multiplayer.get_unique_id():
		text += " (%s)" % tr("UI_YOU")
	if peer_id == 1:
		return "%s — %s" % [text, tr("UI_HOST")]
	return "%s — %s" % [text, tr("UI_READY") if entry["ready"] else tr("UI_NOT_READY")]
