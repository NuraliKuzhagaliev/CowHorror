class_name NotebookPanel
extends Control
## Hold Tab to see the objective and every note; a note you just read opens full screen. With Tab held, E opens the
## farmer's diary (PaperReader). The mouse is held by the game, so the wheel turns whatever is longer than the page.
## Nobody likes to look into it: the page is black with damp, the world goes dark round it, something breathes while it is open
## (`DreadSounds`), and the longer it is held the more comes through the paper.

@onready var _book: PanelContainer = %Book
@onready var _book_text: RichTextLabel = %BookText
@onready var _reader: PanelContainer = %Reader
@onready var _reader_title: Label = %ReaderTitle
@onready var _reader_text: RichTextLabel = %ReaderText

## The E that closes a page must not also use what is behind it.
const CLOSE_GRACE_MSEC: int = 300
## How much of a page one notch of the wheel turns.
const WHEEL_SHARE: float = 0.25
const PAGE: Texture2D = preload("res://assets/menu/page.png")
const RUNS: Texture2D = preload("res://assets/menu/page_runs.png")
const HAND: Texture2D = preload("res://assets/menu/page_hand.png")
const DARK: Shader = preload("res://ui/hud/darkness.gdshader")
## Inside the torn edge of the page, where words may be.
const ROOM: Vector2 = Vector2(48.0, 42.0)
const TITLE_SIZE: int = 24
const TEXT_SIZE: int = 22
## Seconds: until the page is soaked; from when and for how long a hand is pressed against it from the other side.
const RUNS_FOR: float = 14.0
const HAND_AFTER: float = 2.2
const HAND_FOR: float = 3.0
const HAND_SHARE: float = 0.55
## Under the words: they come first.
const RUNS_SHARE: float = 0.8
## How dark the world gets round it, how fast, and how fast the breath comes and goes (a share a second).
const DARKEST: float = 0.85
const DARKENS: float = 0.9
const BREATH_COMES: float = 0.7
const BREATH_GOES: float = 4.0

static var _reading: bool = false
static var _closed_at: int = 0
static var _open: NotebookPanel
static var _is_held: bool = false

var _connected: Notebook
var _open_entry: Dictionary = {}
var _shade: ColorRect
var _under: AudioStreamPlayer
## The book being opened or shut: one at a time, however fast the key is pressed.
var _voice: AudioStreamPlayer
## Seconds the book or a page of it has been looked at; under 0 nothing is open.
var _age: float = -1.0
## The page of the two that was looked at a moment ago.
var _haunted: PanelContainer
var _seeping: Dictionary[PanelContainer, Array] = {}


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


func _ready() -> void:
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark: ShaderMaterial = ShaderMaterial.new()
	dark.shader = DARK
	_shade.material = dark
	_shade.visible = false
	add_child(_shade)
	move_child(_shade, 0)
	_under = DreadSounds.under()
	add_child(_under)
	for panel: PanelContainer in [_book, _reader] as Array[PanelContainer]:
		_dress(panel)
	GrimTheme.as_title(_reader_title)
	_reader_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for text: RichTextLabel in [_book_text, _reader_text] as Array[RichTextLabel]:
		text.add_theme_font_override(&"normal_font", GrimTheme.PLAIN)
		text.add_theme_font_size_override(&"normal_font_size", TEXT_SIZE)
		text.add_theme_color_override(&"font_outline_color", Color.BLACK)
		text.add_theme_constant_override(&"outline_size", 4)


## A page of it, and what will come through: [runs, hand].
func _dress(panel: PanelContainer) -> void:
	GrimTheme.wear(panel)
	var page: StyleBoxTexture = StyleBoxTexture.new()
	page.texture = PAGE
	page.content_margin_left = ROOM.x
	page.content_margin_right = ROOM.x
	page.content_margin_top = ROOM.y
	page.content_margin_bottom = ROOM.y
	panel.add_theme_stylebox_override(&"panel", page)
	var holder: Node2D = Node2D.new()
	holder.name = "Seeping"
	panel.add_child(holder)
	panel.move_child(holder, 0)
	var runs: TextureRect = DreadCard.seep(RUNS, 1.0)
	runs.position = Vector2(8.0, 10.0)
	runs.size = Vector2(panel.offset_right - panel.offset_left, panel.offset_bottom - panel.offset_top) - runs.position * 2.0
	runs.modulate.a = RUNS_SHARE
	var hand: TextureRect = DreadCard.seep(HAND, 0.0)
	hand.size = HAND.get_size() * 2.0
	hand.modulate.a = HAND_SHARE
	holder.add_child(runs)
	holder.add_child(hand)
	_seeping[panel] = [runs, hand]


func _process(delta: float) -> void:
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
	_haunt(delta)


## What happens round the words while they are looked at.
func _haunt(delta: float) -> void:
	var panel: PanelContainer = _reader if _reader.visible else _book if _book.visible else null
	# In the menu and in a scene the screen belongs to others: what is not seen is not heard.
	var is_seen: bool = is_visible_in_tree() and visibility_layer != 0
	if not is_seen:
		panel = null
		DreadSounds.cut(_voice)
	if panel != null and _age < 0.0:
		_age = 0.0
		_say(&"open")
		if not _under.playing:
			_under.play(randf() * _under.stream.get_length())
	elif panel == null and _age >= 0.0:
		_age = -1.0
		if is_seen:
			_say(&"shut")
	_under.volume_linear = move_toward(_under.volume_linear, 1.0 if panel != null else 0.0, delta * (BREATH_COMES if panel != null else BREATH_GOES))
	if panel == null and _under.playing and _under.volume_linear <= 0.0:
		_under.stop()
	_shade.visible = panel != null
	if panel != _haunted and panel != null:
		_place_hand(panel)
	_haunted = panel
	if panel == null:
		return
	_age += delta
	(_shade.material as ShaderMaterial).set_shader_parameter(&"strength", minf(_age * DARKENS, DARKEST))
	DreadCard.run(_seeping[panel][0] as TextureRect, 0.12 + _age / RUNS_FOR)
	DreadCard.run(_seeping[panel][1] as TextureRect, (_age - HAND_AFTER) / HAND_FOR)
	panel.self_modulate.v = DreadCard.light(_age)


func _say(sound: StringName) -> void:
	DreadSounds.cut(_voice)
	_voice = DreadSounds.play(self, sound)


## Somewhere in the lower half, as a left or a right one.
func _place_hand(panel: PanelContainer) -> void:
	var hand: TextureRect = _seeping[panel][1] as TextureRect
	var whole: Vector2 = Vector2(panel.offset_right - panel.offset_left, panel.offset_bottom - panel.offset_top)
	hand.flip_h = randf() < 0.5
	hand.position = Vector2(randf_range(whole.x * 0.35, whole.x - hand.size.x - 20.0), whole.y - hand.size.y * randf_range(0.85, 1.0) + 20.0)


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


## In the letters of the menu, red; what is to be done now does not keep still.
static func _title(words: String, shakes: bool = false) -> String:
	var made: String = "[b][font_size=%d][color=#%s]%s[/color][/font_size][/b]" % [TITLE_SIZE, GrimTheme.TITLE.to_html(false), words]
	return "[shake rate=14.0 level=7]%s[/shake]" % made if shakes else made


func _refresh() -> void:
	var text: String = ""
	if _connected.objective_key != "":
		text += "%s\n%s\n\n" % [_title(tr("UI_OBJECTIVE"), true), _plain(tr(_connected.objective_key))]
	for entry: Dictionary in _connected.entries:
		if _is_over(entry):
			continue
		text += "%s\n%s\n\n" % [_title(_plain(tr(entry["title"]))), _plain(Notebook.render(entry))]
	if not Diary.is_empty():
		text += tr("PAPER_OPEN_DIARY").format({"key": ControlBindings.label_of(&"interact")})
	_book_text.text = text if text != "" else tr("UI_NOTEBOOK_EMPTY")


## The rules of the mug are for the road it is played on. On the farm they only pushed what matters off the page.
static func _is_over(entry: Dictionary) -> bool:
	return str(entry.get("id", "")) == MugGame.PAGE_ID and MugGame.current == null
