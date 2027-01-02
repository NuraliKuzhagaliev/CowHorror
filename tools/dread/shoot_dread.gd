extends Node
## The cards of the HUD and the notebook over a picture of the game, to look at. Not shipped.
##   godot --path . --resolution 1280x720 res://tools/dread/shoot_dread.tscn -- OUT_FOLDER en|ru BACKGROUND.png [NOTEBOOK.json]
## NOTEBOOK.json: the "notebook" of a save, to have real pages in it.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")

var _out: String
var _tag: String


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	Settings.language = args[1]
	TranslationServer.set_locale(args[1])
	_tag = "%s_%d" % [args[1], get_window().size.x]
	DirAccess.make_dir_recursive_absolute(_out)
	var back: TextureRect = TextureRect.new()
	back.texture = ImageTexture.create_from_image(Image.load_from_file(args[2]))
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(back)
	var book: Notebook = Notebook.new()
	add_child(book)
	var hud: Hud = HUD.instantiate() as Hud
	add_child(hud)
	await _wait(0.3)
	var card: HudNotice = hud.get_node(^"%Notice") as HudNotice
	hud.set_process(false)
	card.visible = true
	await _card(card, HudNotice.Kind.OBJECTIVE, "F2_OBJ_KEY", "goal", [0.35, 1.2, 4.6])
	await _card(card, HudNotice.Kind.HINT, "F2_HINT_KEY_BACK", "hint", [0.35, 1.2, 6.0])
	var nudge: GoalHint = hud.get_node(^"%GoalHint") as GoalHint
	nudge.advance(0.1, "A", true, false)
	nudge.advance(GoalHint.WAIT + 0.1, "A", true, false)
	for step: int in 90:
		nudge.advance(1.0 / 30.0, "A", true, false)
	await _shot("nudge")
	nudge.visible = false
	if args.size() > 3:
		book.restore(JSON.parse_string(FileAccess.get_file_as_string(args[3])) as Dictionary)
	else:
		book.set_objective("F2_OBJ_KEY")
		book.set_page("f2_truck", "F2_NOTE_TITLE", "F2_CAR_DONE")
	Input.action_press(&"notebook")
	for shot: Array in [[0.4, "book_a"], [1.6, "book_b"], [5.0, "book_c"], [8.0, "book_d"]]:
		await _wait(float(shot[0]))
		await _shot(str(shot[1]))
	Input.action_release(&"notebook")
	await _wait(0.3)
	var panel: NotebookPanel = hud.find_children("*", "NotebookPanel", true, false)[0] as NotebookPanel
	panel._open_reader({"title": "F2_NOTE_TITLE", "text": "F2_HINT_KEY_BACK", "codes": {}})
	await _wait(4.0)
	await _shot("reader")
	get_tree().quit()


func _card(card: HudNotice, kind: HudNotice.Kind, key: String, called: String, at: Array) -> void:
	card.clear()
	card.push(kind, key)
	var clock: float = 0.0
	for when: float in at:
		while clock < when:
			card.advance(1.0 / 60.0, true, false)
			clock += 1.0 / 60.0
		await _shot("%s_%.1f" % [called, when])
	card.clear()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _tag, called])
