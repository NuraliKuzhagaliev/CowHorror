class_name CheckpointList
extends PanelContainer
## The checkpoints reached in this run, the latest one first. The host picks one and everybody goes there; the others
## read that the host decides.

## The place in CheckpointHistory.saves.
signal chosen(index: int)
signal beginning_chosen
signal closed

const LIST_SIZE: Vector2 = Vector2(520.0, 330.0)

var _note: Label
var _scroll: ScrollContainer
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
	title.text = "UI_CHECKPOINTS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 24)
	box.add_child(title)
	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = LIST_SIZE.x
	box.add_child(_note)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = LIST_SIZE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_back = Button.new()
	_back.text = "UI_BACK"
	_back.custom_minimum_size = Vector2(0.0, 44.0)
	_back.pressed.connect(func() -> void: closed.emit())
	box.add_child(_back)


## `may_choose`: this player is the host (or plays alone).
func open(history: CheckpointHistory, may_choose: bool) -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var is_empty: bool = history.saves.is_empty() and history.began < 1
	_note.text = "UI_CP_HOST_DECIDES" if not may_choose else ("UI_CP_NONE" if is_empty else "UI_CP_ALL_GO")
	_scroll.visible = may_choose and not is_empty
	visible = true
	if may_choose:
		for index: int in range(history.saves.size() - 1, -1, -1):
			var save: Dictionary = history.saves[index]
			_add(CheckpointHistory.chapter_of(save), CheckpointHistory.name_key(str(save["checkpoint_id"])), func() -> void: chosen.emit(index))
		if history.began > 0:
			_add(history.began, "UI_CP_BEGINNING", func() -> void: beginning_chosen.emit())
	(_list.get_child(0) as Button if _list.get_child_count() > 0 else _back).grab_focus()


func _add(chapter: int, key: String, action: Callable) -> void:
	var button: CheckpointButton = CheckpointButton.create(chapter, key)
	button.custom_minimum_size = Vector2(0.0, 40.0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(action)
	_list.add_child(button)
