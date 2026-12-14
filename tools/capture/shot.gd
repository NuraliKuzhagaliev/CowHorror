extends Node
## Capture helper (not shipped): `godot res://tools/capture/shot.tscn -- MODE OUT.png`.
## Modes: card (first ending card), summary (ending summary), chapters (main menu with the chapter list open).

var _mode: String = ""
var _out: String = ""
var _frames: int = 0
var _screen: EndingScreen


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_mode = args[0]
	_out = args[1]
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	if _mode == "chapters":
		var menu: MainMenu = MainMenu.new()
		root.add_child(menu)
		menu._toggle_chapters()
		# The dev profile may have reached chapter 1 only: add the other rows to judge the layout.
		for chapter: int in range(menu._chapter_list.get_child_count() + 1, Chapters.count() + 1):
			var row: Button = Button.new()
			row.text = tr(String(Chapters.info(chapter)["title"]))
			row.custom_minimum_size = Vector2(300.0, 34.0)
			menu._chapter_list.add_child(row)
	else:
		var summary: Dictionary = {"seconds": 4725, "deaths": 2, "survivors": 3, "team": 4, "clips": 7, "best": 82, "endings": 1}
		_screen = EndingScreen.show_on(root, Chapters.ENDING_SIGNAL, summary)
		if _mode == "summary":
			_screen._cards = []
			_screen._show_next()


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 50:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
