class_name NotebookPanel
extends Control
## Hold Tab to see the objective and every note; a note you just read opens full screen. With Tab held, E opens the
## farmer's diary (PaperReader).

@onready var _book: PanelContainer = %Book
@onready var _book_text: RichTextLabel = %BookText
@onready var _reader: PanelContainer = %Reader
@onready var _reader_title: Label = %ReaderTitle
@onready var _reader_text: RichTextLabel = %ReaderText

## The E that closes a page must not also use what is behind it.
const CLOSE_GRACE_MSEC: int = 300

static var _reading: bool = false
static var _closed_at: int = 0
static var _open: NotebookPanel

var _connected: Notebook
var _open_entry: Dictionary = {}


static func blocks_interaction() -> bool:
	return _reading or Time.get_ticks_msec() - _closed_at < CLOSE_GRACE_MSEC or PaperReader.blocks_interaction()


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
	_book.visible = Input.is_action_pressed(&"notebook") and not _reader.visible and not PaperReader.is_open()


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or _connected == null:
		return
	_refresh()
	if _reader.visible:
		_write_reader()


func _input(event: InputEvent) -> void:
	if _book.visible and event.is_action_pressed(&"interact") and PaperReader.open_diary(get_tree()):
		get_viewport().set_input_as_handled()
		return
	if _reader.visible and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"pause")):
		_reader.hide()
		_reading = false
		_closed_at = Time.get_ticks_msec()
		get_viewport().set_input_as_handled()


func _open_reader(entry: Dictionary) -> void:
	_open_entry = entry
	_write_reader()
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
		text += "[b]%s[/b]\n%s\n\n" % [_plain(tr(entry["title"])), _plain(Notebook.render(entry))]
	if not Diary.is_empty():
		text += tr("PAPER_OPEN_DIARY").format({"key": ControlBindings.label_of(&"interact")})
	_book_text.text = text if text != "" else tr("UI_NOTEBOOK_EMPTY")
