class_name ScreenChoice
extends OptionButton
## The row of the settings menu for ScreenMode: full screen, or the windows that fit on this player's screen.

## What each item chooses; "" for a line that only says how things are.
var _choices: Array[String] = []


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fit_to_longest_item = false
	clip_text = true
	item_selected.connect(_on_selected)
	# F11, the maximise button, a window dragged by its corner or to another screen.
	get_window().size_changed.connect(_fill)
	visibility_changed.connect(_fill)
	_fill()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fill()


func _fill() -> void:
	clear()
	_choices.clear()
	disabled = not ScreenMode.can_change()
	if disabled:
		_add("", tr("SCREEN_EDITOR"))
		return
	var mode: ScreenMode = Settings.screen_mode
	_add(ScreenMode.FULL, tr("SCREEN_FULL") % ScreenMode.label_of(mode.screen_size()))
	for size_choice: Vector2i in ScreenMode.sizes_for(mode.room()):
		_add(ScreenMode.text_of(size_choice), tr("SCREEN_WINDOW") % ScreenMode.label_of(size_choice))
	var now: Vector2i = get_window().size
	var index: int = 0 if mode.is_full() else _choices.find(ScreenMode.text_of(now))
	if index < 0:
		# Maximised, or pulled to a size of its own.
		_add("", tr("SCREEN_WINDOW") % ScreenMode.label_of(now))
		index = _choices.size() - 1
	select(index)


func _add(choice: String, words: String) -> void:
	_choices.append(choice)
	add_item(words)


func _on_selected(index: int) -> void:
	if _choices[index] != "":
		Settings.choose_screen(_choices[index])
