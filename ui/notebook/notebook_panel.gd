class_name NotebookPanel
extends Control
## Hold Tab to see the objective and every note; a note you just read opens full screen. With Tab held, E opens the
## farmer's diary (PaperReader). The mouse is held by the game, so the wheel turns whatever is longer than the page.

@onready var _book: PanelContainer = %Book
@onready var _book_text: RichTextLabel = %BookText
@onready var _reader: PanelContainer = %Reader
@onready var _reader_title: Label = %ReaderTitle
@onready var _reader_text: RichTextLabel = %ReaderText

## The E that closes a page must not also use what is behind it.
const CLOSE_GRACE_MSEC: int = 300
## How much of a page one notch of the wheel turns.
const WHEEL_SHARE: float = 0.25

static var _reading: bool = false
static var _closed_at: int = 0
static var _open: NotebookPanel
static var _is_held: bool = false

var _connected: Notebook
var _open_entry: Dictionary = {}


static func blocks_interaction() -> bool:
	return _reading or GameClock.msec() - _closed_at < CLOSE_GRACE_MSEC or PaperReader.blocks_interaction()


## The wheel turns a page now, and nothing in the hands.
static func takes_the_wheel() -> bool:
	return _is_held or _reading


## The page being read closes (the reader was taken away from it).
static func close_page() -> void:
	if _reading and is_instance_valid(_open):
		_open._reader.hide()
	_reading = false
	PaperReader.close_page()


func _process(_delta: float) -> void:
	if Notebook.current != _connected and Notebook.current != null:
		_connected = Notebook.current
		_connected.changed.connect(_refresh)
		_connected.reader_requested.connect(_open_reader)
		_refresh()
	var is_open: bool = Input.is_action_pressed(&"notebook") and not _reader.visible and not PaperReader.is_open()
	if is_open and not _book.visible:
		_open_book()
	_book.visible = is_open
	_is_held = is_open


## From the top, and as it is now: what belongs to another part of the road has gone since.
func _open_book() -> void:
	if _connected != null:
		_refresh()
	_book_text.get_v_scroll_bar().value = 0.0


func _exit_tree() -> void:
	_is_held = false


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or _connected == null:
		return
	_refresh()
	if _reader.visible:
		_write_reader()


func _input(event: InputEvent) -> void:
	if _turn_by_wheel(event):
		get_viewport().set_input_as_handled()
		return
	if _book.visible and event.is_action_pressed(&"interact") and PaperReader.open_diary(get_tree()):
		get_viewport().set_input_as_handled()
		return
	if _reader.visible and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"pause")):
		_reader.hide()
		_reading = false
		_closed_at = GameClock.msec()
		get_viewport().set_input_as_handled()


## True when it was the wheel over an open page: the hands must not change what they hold by it.
func _turn_by_wheel(event: InputEvent) -> bool:
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel == null or wheel.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return false
	if not _book.visible and not _reader.visible:
		return false
	if wheel.pressed:
		var bar: VScrollBar = (_reader_text if _reader.visible else _book_text).get_v_scroll_bar()
		bar.value += bar.page * WHEEL_SHARE * (1.0 if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
	return true


func _open_reader(entry: Dictionary) -> void:
	_open_entry = entry
	_write_reader()
	_reader_text.get_v_scroll_bar().value = 0.0
	_reader.show()
	_open = self
	_reading = true


func _write_reader() -> void:
	_reader_title.text = tr(_open_entry["title"])
	_reader_text.text = _plain(Notebook.render(_open_entry))


## The pages come from the host: a bracket in them is a bracket and never a tag (an [img] tag loads a file).
static func _plain(words: String) -> String:
	return words.replace("[", "[lb]")


func _refresh() -> void:
	var text: String = ""
	if _connected.objective_key != "":
		text += "[b]%s[/b]\n%s\n\n" % [tr("UI_OBJECTIVE"), _plain(tr(_connected.objective_key))]
	for entry: Dictionary in _connected.entries:
		if _is_over(entry):
			continue
		text += "[b]%s[/b]\n%s\n\n" % [_plain(tr(entry["title"])), _plain(Notebook.render(entry))]
	if not Diary.is_empty():
		text += tr("PAPER_OPEN_DIARY").format({"key": ControlBindings.label_of(&"interact")})
	_book_text.text = text if text != "" else tr("UI_NOTEBOOK_EMPTY")


## The rules of the mug are for the road it is played on. On the farm they only pushed what matters off the page.
static func _is_over(entry: Dictionary) -> bool:
	return str(entry.get("id", "")) == MugGame.PAGE_ID and MugGame.current == null
