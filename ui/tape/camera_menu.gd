class_name CameraMenu
extends CanvasLayer
## The files on Arman's camcorder, on its own flip screen: the folders of the days (the last one first, some do not open),
## the files in a folder with a small picture of the chosen one, and the file itself. W/S or the arrows choose, a click
## opens, A/D go to the neighbours of an open file, a click on it or Esc goes back. The row after the folders is the
## team's own tape (`TapeGallery`). Local to the player who holds the camcorder; the host only hears that they are
## watching (`TapeLog.ask_watching`), so that no heart gives out meanwhile.

signal tape_wanted

const LAYER_INDEX: int = 7
## The flip screen in its own pixels.
const SCREEN: Vector2i = Vector2i(320, 240)
const ROWS: int = 8
const ROW_HEIGHT: int = 22
const LIST_TOP: int = 24
const LIST_WIDTH: int = 158
const PREVIEW: Rect2 = Rect2(172.0, 26.0, 140.0, 105.0)
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)
const CASE: Color = Color(0.06, 0.06, 0.07)
const CASE_EDGE: Color = Color(0.3, 0.3, 0.32)
const GLASS: Color = Color(0.03, 0.045, 0.085)
const BAR: Color = Color(0.10, 0.16, 0.32)
const CHOSEN: Color = Color(0.20, 0.34, 0.66)
const FLIP: Shader = preload("res://assets/shaders/flip_screen.gdshader")
const CRACK: Texture2D = preload("res://assets/items/textures/tex_cam_crack.png")
const SAID_SECONDS: float = 1.4
## The end of his last recording: the tune somebody whistles over the fallen camera.
const WHISTLE: AudioStream = preload("res://assets/audio/sfx/whistle.wav")
const WHISTLE_BEFORE_END: float = 2.6
const WHISTLE_DB: float = -14.0
const CLIP_DB: float = -8.0

var folders: Array[CameraFiles.Folder] = []
var folder_index: int = 0
## The files are on the screen, not the folders.
var in_folder: bool = false
var index: int = 0
## The chosen file fills the screen.
var is_viewing: bool = false

var _view: Control
var _paper: Control
var _glass: TextureRect
var _log: TapeLog
var _player: Player
var _item: WorldItem
var _open: bool = false
var _pressed: bool = false
var _clock: float = 0.0
var _whistle: AudioStreamPlayer
var _sound: AudioStreamPlayer
## What the camera says for a moment (a folder that does not open).
var _said: String = ""
var _said_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The picture shown last (held here: the screen draws it after this script is done), and which one it is.
var _frame: Texture2D
var _frame_of: String = ""


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Screen"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_to_group(CutscenePlayer.HUD_GROUP)
	_view.draw.connect(_draw_screen)
	_view.visible = false
	add_child(_view)
	_build_flip_screen()
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = CLIP_DB
	_sound.bus = Settings.BUS_SFX
	add_child(_sound)
	_whistle = AudioStreamPlayer.new()
	_whistle.stream = WHISTLE
	_whistle.volume_db = WHISTLE_DB
	_whistle.bus = Settings.BUS_SFX
	add_child(_whistle)


## The screen is drawn small, in its own pixels, and shown big.
func _build_flip_screen() -> void:
	var port: SubViewport = SubViewport.new()
	port.name = "Flip"
	port.size = SCREEN
	port.disable_3d = true
	port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(port)
	_paper = Control.new()
	_paper.size = SCREEN
	_paper.draw.connect(_draw_paper)
	port.add_child(_paper)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = FLIP
	look.set_shader_parameter(&"crack_tex", CRACK)
	_glass = TextureRect.new()
	_glass.name = "Glass"
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.texture = port.get_texture()
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glass.material = look
	_view.add_child(_glass)


func _exit_tree() -> void:
	close()


func is_open() -> bool:
	return _open


func open(player: Player, item: WorldItem, log: TapeLog) -> void:
	_player = player
	_item = item
	_log = log
	folders = CameraFiles.folders(get_tree().get_node_count_in_group(&"players"))
	folder_index = clampi(folder_index, 0, folders.size())
	index = clampi(index, 0, maxi(_files().size() - 1, 0))
	_said_left = 0.0
	_frame_of = ""
	is_viewing = false
	_pressed = false
	_clock = 0.0
	_open = true
	_view.visible = true
	if not player.inventory.changed.is_connected(_look_at_the_hands):
		player.inventory.changed.connect(_look_at_the_hands)
	player.input_locked = true
	log.ask_watching(true)
	TapeSounds.play_flat(self, "click", -10.0)


func close() -> void:
	if not _open:
		return
	_open = false
	_view.visible = false
	_whistle.stop()
	_sound.stop()
	if is_instance_valid(_player):
		_player.input_locked = false
		if _player.inventory.changed.is_connected(_look_at_the_hands):
			_player.inventory.changed.disconnect(_look_at_the_hands)
	if is_instance_valid(_log) and _log.is_inside_tree():
		_log.ask_watching(false)


## The chosen file, or null among the folders.
func current() -> CameraFiles.Entry:
	return _files()[index] if in_folder and index < _files().size() else null


## The files of the chosen folder; none on the row of the team's tape.
func _files() -> Array[CameraFiles.Entry]:
	return folders[folder_index].files if folder_index < folders.size() else [] as Array[CameraFiles.Entry]


## Up (-1) or down (+1).
func step(direction: int) -> void:
	var before: int = index if in_folder else folder_index
	if in_folder:
		index = clampi(index + direction, 0, maxi(_files().size() - 1, 0))
	else:
		folder_index = clampi(folder_index + direction, 0, folders.size())
	if before != (index if in_folder else folder_index):
		_restart_clip()
		_click("cam_nav")


func press() -> void:
	_pressed = true


## A click opens the folder or the file, or goes back from it.
func release() -> void:
	if not _pressed:
		return
	_pressed = false
	if is_viewing:
		back()
	elif in_folder:
		is_viewing = current() != null
		_restart_clip()
		_click("cam_denied" if current().is_damaged() else "cam_nav")
	elif folder_index >= folders.size():
		close()
		tape_wanted.emit()
	else:
		_open_folder(folders[folder_index])


func _open_folder(folder: CameraFiles.Folder) -> void:
	if folder.locked_key != "":
		_said = tr(folder.locked_key)
		_said_left = SAID_SECONDS
		_click("cam_denied")
		return
	in_folder = true
	index = 0
	_click("cam_nav")


## Out of the file, out of the folder, or out of the menu.
func back() -> void:
	if is_viewing:
		is_viewing = false
		_restart_clip()
	elif in_folder:
		in_folder = false
		_click("cam_nav")
	else:
		close()


## The clip starts from its beginning; the artist's with its own sound.
func _restart_clip() -> void:
	_clock = 0.0
	_whistle.stop()
	_sound.stop()
	var file: CameraFiles.Entry = current()
	if is_viewing and file != null and file.is_video and not file.is_damaged() and not file.is_filmed():
		_sound.stream = ItemSounds.stream(CameraFiles.CLIP_SOUND % file.id)
		_sound.play()


func _click(sound: String) -> void:
	ItemSounds.play(_player, sound, -16.0, 4.0)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	var up: bool = event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward")
	var down: bool = event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back")
	if up or event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		step(-1)
	elif down or event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		step(1)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		back()
	else:
		return
	get_viewport().set_input_as_handled()


## The camcorder left the hands: at once, before a kill scene hides the interface and remembers what was shown.
func _look_at_the_hands() -> void:
	if _open and not _is_in_hand():
		close()


func _is_in_hand() -> bool:
	return is_instance_valid(_player) and not _player.is_dead and is_instance_valid(_item) and _player.inventory.held_item() == _item


func _process(delta: float) -> void:
	if not _open:
		return
	if not _is_in_hand():
		close()
		return
	var before: float = _clock
	_clock += delta
	_said_left = maxf(_said_left - delta, 0.0)
	_whistle_at_the_end(before)
	_place_glass()
	_view.queue_redraw()
	_paper.queue_redraw()


func _whistle_at_the_end(before: float) -> void:
	var file: CameraFiles.Entry = current()
	if not is_viewing or file == null or file.record_key != ArmanReel.BEHIND_THE_TREE or not file.is_filmed():
		return
	var at: float = maxf(file.seconds() - WHISTLE_BEFORE_END, 0.0)
	if before <= at and _clock > at:
		_whistle.play()


## Which frame of a recording is on now: it stops at its last one.
func frame_index(file: CameraFiles.Entry) -> int:
	return mini(int(_clock * file.rate()), file.frames() - 1) if is_viewing else 0


## The picture of a file now, and the part of it to show.
func _picture_of(file: CameraFiles.Entry) -> Texture2D:
	var number: int = frame_index(file) if file.is_filmed() else 0
	var wanted: String = "%s/%d/%s" % [file.id, number, file.is_filmed()]
	if _frame_of != wanted:
		_frame_of = wanted
		if not file.is_video:
			_frame = file.picture()
		else:
			_frame = ArmanReel.texture(file.record_key, number) if file.is_filmed() else file.sheet()
	return _frame


func _part_of(file: CameraFiles.Entry, picture: Texture2D, box: Vector2) -> Rect2:
	if not file.is_video or file.is_filmed():
		return _cover(picture.get_size(), box)
	var number: int = frame_index(file)
	var cell: Vector2 = Vector2(number % CameraFiles.SHEET_COLUMNS, number / CameraFiles.SHEET_COLUMNS)
	return Rect2(cell * CameraFiles.SHEET_FRAME, CameraFiles.SHEET_FRAME)


# ---- the case round the screen, in the picture of the game ----------------------------------------------------

func _place_glass() -> void:
	var area: Vector2 = _view.size
	var room: Rect2 = TapeDraw.frame_43(area * 0.8)
	# Whole pixels of the small screen, or the letters lose their legs.
	var scale: float = maxf(floorf(room.size.y / SCREEN.y), 1.0) if room.size.y >= SCREEN.y else room.size.y / SCREEN.y
	_glass.size = Vector2(SCREEN) * scale
	_glass.position = ((area - _glass.size) * 0.5 - Vector2(0.0, area.y * 0.03)).round()


func _draw_screen() -> void:
	if not _open:
		return
	var area: Vector2 = _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, area), SHADE, true)
	var screen: Rect2 = Rect2(_glass.position, _glass.size)
	_view.draw_rect(screen.grow(14.0), CASE, true)
	_view.draw_rect(screen.grow(14.0), CASE_EDGE, false, 3.0)
	var size: int = maxi(int(area.y * 0.028), 12)
	var hint: String = "CAM_HINT_LIST"
	if in_folder:
		hint = "CAM_HINT_FILE" if is_viewing else "CAM_HINT_FOLDER"
	TapeDraw.text(_view, Vector2(screen.get_center().x, screen.end.y + 14.0 + size * 1.5), tr(hint), size, TapeDraw.DIM, HORIZONTAL_ALIGNMENT_CENTER, area.x * 0.95)


# ---- the screen itself, 320 x 240 -------------------------------------------------------------------------------

func _draw_paper() -> void:
	if not _open:
		return
	_paper.draw_rect(Rect2(Vector2.ZERO, SCREEN), GLASS, true)
	if is_viewing and current() != null:
		_draw_file(current())
	else:
		_draw_list()
	if _said_left > 0.0:
		var box: Rect2 = Rect2(70.0, 96.0, 180.0, 40.0)
		_paper.draw_rect(box, Color.BLACK, true)
		_paper.draw_rect(box, TapeDraw.REC_RED, false, 2.0)
		Pixel.centred(_paper, box.get_center() - Vector2(0.0, 7.0), _said, TapeDraw.INK, 2 if Pixel.width_of(_said, 2) < 170 else 1)


func _draw_list() -> void:
	var rows: int = _files().size() if in_folder else folders.size() + 1
	var chosen: int = index if in_folder else folder_index
	_paper.draw_rect(Rect2(0.0, 0.0, SCREEN.x, 18.0), BAR, true)
	Pixel.text(_paper, Vector2(8.0, 5.0), folders[folder_index].name if in_folder else tr("CAM_TITLE"), TapeDraw.AMBER)
	Pixel.to_the_right(_paper, Vector2(312.0, 5.0), "%d/%d" % [chosen + 1, rows], TapeDraw.DIM)
	var first: int = clampi(chosen - ROWS / 2, 0, maxi(rows - ROWS, 0))
	for row: int in mini(ROWS, rows):
		var number: int = first + row
		var box: Rect2 = Rect2(4.0, LIST_TOP + row * ROW_HEIGHT, LIST_WIDTH, ROW_HEIGHT - 2)
		if number == chosen:
			_paper.draw_rect(box, CHOSEN, true)
		if in_folder:
			_draw_file_row(box, _files()[number])
		else:
			_draw_folder_row(box, number)
	if in_folder:
		_draw_preview()
	elif folder_index < folders.size():
		_draw_folder_preview(folders[folder_index])


func _draw_folder_row(box: Rect2, number: int) -> void:
	var at: Vector2 = box.position + Vector2(6.0, 6.0)
	if number >= folders.size():
		Pixel.text(_paper, at, tr("CAM_TEAM_TAPE") % _log.clips().size(), TapeDraw.AMBER)
		return
	var folder: CameraFiles.Folder = folders[number]
	_paper.draw_rect(Rect2(at + Vector2(0.0, 1.0), Vector2(5.0, 2.0)), TapeDraw.AMBER, true)
	_paper.draw_rect(Rect2(at + Vector2(0.0, 2.0), Vector2(11.0, 6.0)), TapeDraw.AMBER, true)
	Pixel.text(_paper, at + Vector2(17.0, 0.0), folder.name, TapeDraw.DIM if folder.locked_key != "" else TapeDraw.INK)
	var side: String = Pixel.LOCK if folder.locked_key != "" else folder.date.left(5)
	Pixel.to_the_right(_paper, Vector2(box.end.x - 5.0, at.y), side, TapeDraw.DIM)


func _draw_file_row(box: Rect2, file: CameraFiles.Entry) -> void:
	var at: Vector2 = box.position + Vector2(6.0, 6.0)
	var damaged: bool = file.is_damaged()
	var ink: Color = TapeDraw.DIM if damaged else TapeDraw.INK
	if file.is_video:
		Pixel.text(_paper, at, Pixel.RIGHT, ink)
	else:
		_paper.draw_rect(Rect2(at + Vector2(0.5, 0.5), Vector2(9.0, 6.0)), ink, false, 1.0)
	Pixel.text(_paper, at + Vector2(17.0, 0.0), file.id, ink)
	var side: String = tr("CAM_DAMAGED_SHORT") if damaged else file.time
	Pixel.to_the_right(_paper, Vector2(box.end.x - 5.0, at.y), Pixel.cut(side, 72), TapeDraw.REC_RED if damaged else TapeDraw.DIM)


func _draw_folder_preview(folder: CameraFiles.Folder) -> void:
	_paper.draw_rect(PREVIEW, Color.BLACK, true)
	if folder.locked_key != "":
		Pixel.centred(_paper, PREVIEW.get_center() - Vector2(0.0, 12.0), Pixel.LOCK, TapeDraw.DIM, 3)
	elif not folder.files.is_empty():
		_draw_picture(PREVIEW, folder.files[0])
	Pixel.text(_paper, PREVIEW.position + Vector2(0.0, PREVIEW.size.y + 8.0), folder.date, TapeDraw.DIM)
	if folder.locked_key == "":
		Pixel.to_the_right(_paper, PREVIEW.end + Vector2(0.0, 8.0), str(folder.files.size()), TapeDraw.DIM)


func _draw_preview() -> void:
	var file: CameraFiles.Entry = current()
	if file == null:
		return
	_draw_picture(PREVIEW, file)
	Pixel.text(_paper, PREVIEW.position + Vector2(0.0, PREVIEW.size.y + 8.0), "%s  %s" % [file.date, file.time], TapeDraw.DIM)
	_draw_note(Vector2(PREVIEW.position.x, PREVIEW.end.y + 22.0), PREVIEW.size.x, file)


func _draw_file(file: CameraFiles.Entry) -> void:
	_draw_picture(Rect2(Vector2.ZERO, SCREEN), file)
	var lines: int = _note_of(file, SCREEN.x - 16.0).size()
	var strip: float = lines * Pixel.LINE + 10.0
	_paper.draw_rect(Rect2(0.0, SCREEN.y - strip, SCREEN.x, strip), Color(0.0, 0.0, 0.0, 0.6), true)
	_paper.draw_rect(Rect2(0.0, 0.0, SCREEN.x, 16.0), Color(0.0, 0.0, 0.0, 0.5), true)
	Pixel.text(_paper, Vector2(8.0, 4.0), file.id, TapeDraw.INK)
	Pixel.to_the_right(_paper, Vector2(312.0, 4.0), "%s  %s" % [file.date, file.time], TapeDraw.INK)
	if file.is_video and not file.is_damaged():
		var played: float = minf(_clock / maxf(file.seconds(), 0.01), 1.0)
		_paper.draw_rect(Rect2(0.0, SCREEN.y - strip, SCREEN.x * played, 2.0), TapeDraw.AMBER, true)
	_draw_note(Vector2(8.0, SCREEN.y - strip + 6.0), SCREEN.x - 16.0, file)


func _note_of(file: CameraFiles.Entry, width: float) -> PackedStringArray:
	return Pixel.wrap(tr("CAM_DAMAGED") if file.is_damaged() else tr(file.note_key()), int(width))


func _draw_note(at: Vector2, width: float, file: CameraFiles.Entry) -> void:
	var ink: Color = TapeDraw.REC_RED.lightened(0.35) if file.is_damaged() else TapeDraw.INK
	for line: String in _note_of(file, width):
		Pixel.text(_paper, at, line, ink)
		at.y += Pixel.LINE


## The picture itself in 4:3 (cut to fit); a damaged file shows what is left of it, or noise.
func _draw_picture(box: Rect2, file: CameraFiles.Entry) -> void:
	var picture: Texture2D = _picture_of(file)
	if picture != null:
		_paper.draw_texture_rect_region(picture, box, _part_of(file, picture, box.size))
	if file.is_damaged():
		_rng.seed = int(_clock * 10.0)
		TapeDraw.static_noise(_paper, box, _rng, 8.0, 0.5 if picture == null else 0.16)
		Pixel.centred(_paper, box.get_center() - Vector2(0.0, 4.0), tr("CAM_DAMAGED_SHORT"), TapeDraw.INK)


## The part of a picture that fills a box of another shape.
static func _cover(picture: Vector2, box: Vector2) -> Rect2:
	var scale: float = minf(picture.x / maxf(box.x, 1.0), picture.y / maxf(box.y, 1.0))
	var part: Vector2 = box * scale
	return Rect2((picture - part) * 0.5, part)
