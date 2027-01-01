extends GutTest
## The notebook while Tab is held: what belongs to another part of the road is not in it, and whatever is longer than the page
## can be reached (the mouse is the game's, so only the wheel can turn it).

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")

var _book: Notebook
var _panel: NotebookPanel


func before_each() -> void:
	_book = add_child_autofree(Notebook.new())
	var hud: Control = add_child_autofree(HUD.instantiate())
	_panel = hud.find_children("*", "NotebookPanel", true, false)[0] as NotebookPanel
	await wait_process_frames(2)


func after_each() -> void:
	Input.action_release(&"notebook")
	NotebookPanel._reading = false
	NotebookPanel._is_held = false


func _text() -> String:
	return (_panel.get_node(^"%BookText") as RichTextLabel).text


func _wheel(button: MouseButton) -> void:
	var notch: InputEventMouseButton = InputEventMouseButton.new()
	notch.button_index = button
	notch.pressed = true
	_panel._input(notch)


func _open_it() -> void:
	Input.action_press(&"notebook")
	await wait_process_frames(3)


func test_the_rules_of_the_mug_are_only_on_its_road() -> void:
	_book.set_page(MugGame.PAGE_ID, MugGame.PAGE_TITLE, MugGame.PAGE_TEXT)
	_book.set_page("f2_truck", "F2_NOTE_TITLE", "F2_CAR_DONE")
	assert_false(_text().contains(tr(MugGame.PAGE_TEXT)), "no mug on the farm")
	assert_string_contains(_text(), tr("F2_NOTE_TITLE"))
	var mug: MugGame = autofree(MugGame.new())
	MugGame.current = mug
	await _open_it()
	assert_string_contains(_text(), tr(MugGame.PAGE_TEXT), "where it is played it is there, as soon as the book is opened")
	MugGame.current = null
	Input.action_release(&"notebook")
	await wait_process_frames(2)
	await _open_it()
	assert_false(_text().contains(tr(MugGame.PAGE_TEXT)))


func test_the_wheel_reaches_the_end_of_a_long_book() -> void:
	for page: int in 12:
		_book.set_page("page%d" % page, "F2_NOTE_TITLE", MugGame.PAGE_TEXT)
	await _open_it()
	var bar: VScrollBar = (_panel.get_node(^"%BookText") as RichTextLabel).get_v_scroll_bar()
	assert_gt(bar.max_value, bar.page, "longer than the page")
	assert_true(NotebookPanel.takes_the_wheel(), "and the hands leave the wheel alone")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	assert_eq(bar.value, 0.0)
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	assert_gt(bar.value, 0.0)
	for notch: int in 60:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	assert_almost_eq(bar.value, bar.max_value - bar.page, 1.0, "the last line")
	Input.action_release(&"notebook")
	await wait_process_frames(2)
	assert_false(NotebookPanel.takes_the_wheel())
	await _open_it()
	assert_eq(bar.value, 0.0, "opened again it begins at the top")


func test_a_long_note_turns_too() -> void:
	_panel._open_reader({"title": "F2_NOTE_TITLE", "text": "\n".repeat(80), "codes": {}})
	await wait_process_frames(3)
	var bar: VScrollBar = (_panel.get_node(^"%ReaderText") as RichTextLabel).get_v_scroll_bar()
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	assert_gt(bar.value, 0.0)
