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


func _under() -> AudioStreamPlayer:
	return _panel.get_node(^"Under") as AudioStreamPlayer


func test_something_breathes_while_the_book_is_open() -> void:
	DreadSounds.played.clear()
	assert_false(_under().playing)
	await _open_it()
	assert_true(_under().playing)
	await wait_seconds(0.3)
	assert_gt(_under().volume_linear, 0.0)
	Input.action_release(&"notebook")
	await wait_seconds(0.5)
	assert_false(_under().playing, "and not a moment longer")
	assert_eq(DreadSounds.played, [&"open", &"shut"] as Array[StringName])


func test_nothing_is_heard_of_a_book_that_is_not_on_the_screen() -> void:
	DreadSounds.played.clear()
	var hud: Control = _panel.get_parent() as Control
	hud.visible = false
	await _open_it()
	assert_eq(DreadSounds.played.size(), 0, "behind the main menu, in a scene")
	hud.visible = true
	_panel.visibility_layer = 0
	await wait_process_frames(2)
	assert_eq(DreadSounds.played.size(), 0, "only speech")
	assert_false(_under().playing)
	_panel.visibility_layer = 1
	await wait_process_frames(2)
	assert_eq(DreadSounds.played, [&"open"] as Array[StringName])


func test_the_words_lie_over_what_comes_through_the_page() -> void:
	for page: String in ["Book", "Reader"]:
		var panel: PanelContainer = _panel.get_node(NodePath(page)) as PanelContainer
		assert_eq(panel.get_node(^"Seeping").get_index(), 0, page)


func _speaking() -> int:
	return _panel.get_children().filter(func(node: Node) -> bool: return node is AudioStreamPlayer and node.name != &"Under" and not node.is_queued_for_deletion()).size()


func test_a_scene_cuts_the_book_short() -> void:
	DreadSounds.played.clear()
	await _open_it()
	assert_eq(_speaking(), 1)
	_panel.visibility_layer = 0
	await wait_process_frames(2)
	assert_eq(_speaking(), 0)
	assert_eq(DreadSounds.played, [&"open"] as Array[StringName], "it is not shut: it is gone")


func test_from_a_note_to_the_book_the_hand_finds_its_place() -> void:
	_panel._open_reader({"title": "C2_DOC_VET_TITLE", "text": "F2_HINT_KEY_BACK", "codes": {}})
	await wait_process_frames(3)
	assert_almost_eq((_panel.get_node(^"Reader") as Control).size.x, 760.0, 1.0, "a long title does not widen the page")
	await _open_it()
	NotebookPanel.close_page()
	await wait_process_frames(3)
	assert_true((_panel.get_node(^"Book") as Control).visible)
	var hand: TextureRect = _panel.get_node(^"Book/Seeping").get_child(1) as TextureRect
	assert_gt(hand.position.y, 100.0)


func test_the_end_of_a_session_closes_the_note() -> void:
	_panel._open_reader({"title": "F2_NOTE_TITLE", "text": "F2_HINT_KEY_BACK", "codes": {}})
	(_panel.get_parent() as Hud).unbind()
	assert_false((_panel.get_node(^"Reader") as Control).visible)
	assert_false(NotebookPanel.takes_the_wheel())
