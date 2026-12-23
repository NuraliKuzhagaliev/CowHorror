class_name PlayerList
extends PanelContainer
## The host's list of who plays along, each with "Remove from the game". It asks once more, because whoever is removed
## cannot come back into this game.

signal removed(peer_id: int)
signal closed

const WIDTH: float = 560.0

var _list: VBoxContainer
var _back: Button


func _init() -> void:
	# Before it has a parent: later the preset would keep it where it is, in the corner.
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	add_child(box)
	var title: Label = Label.new()
	title.text = "UI_PLAYERS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 24)
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "UI_REMOVE_NOTE"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = WIDTH
	box.add_child(note)
	_list = VBoxContainer.new()
	box.add_child(_list)
	_back = Button.new()
	_back.text = "UI_BACK"
	_back.custom_minimum_size = Vector2(0.0, 44.0)
	_back.pressed.connect(func() -> void: closed.emit())
	box.add_child(_back)


## `accounts`: peer id -> the name of their Steam account, where there is one.
func open(registry: PlayerRegistry, accounts: Dictionary[int, String] = {}) -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for peer_id: int in registry.entries:
		if peer_id != 1:
			_add(peer_id, PlayerRegistry.CHARACTERS[int(registry.entries[peer_id]["character"])], accounts.get(peer_id, ""))
	visible = true
	_back.grab_focus()


func _add(peer_id: int, character_key: String, account: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var who: Label = Label.new()
	who.text = character_key
	row.add_child(who)
	var name_label: Label = Label.new()
	# Somebody else's name: shown as it is, never looked up as a key.
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text = account
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	var button: Button = Button.new()
	button.text = "UI_REMOVE_PLAYER"
	button.custom_minimum_size = Vector2(300.0, 44.0)
	button.pressed.connect(_on_pressed.bind(button, peer_id))
	row.add_child(button)
	_list.add_child(row)


func _on_pressed(button: Button, peer_id: int) -> void:
	if button.text != "UI_REMOVE_SURE":
		button.text = "UI_REMOVE_SURE"
		return
	button.disabled = true
	removed.emit(peer_id)
