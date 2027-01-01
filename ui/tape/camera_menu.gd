class_name CameraMenu
extends CanvasLayer
## The files on Arman's camcorder, on its own flip screen: the folders of the days (the last one first, some do not open),
## the files in a folder with a small picture of the chosen one, and the file itself. The camera itself is before the face
## and its keys go in; this draws what its screen shows, and that again sharp over the glass in the full picture, as
## PhoneScreen does. W/S or the arrows choose, a click opens, A/D go to the neighbours of an open file, a click on it or Esc
## goes back. The row after the folders is the team's own tape (`TapeGallery`). Local to the player who holds the camcorder;
## the host only hears that they are watching (`TapeLog.ask_watching`), so that no heart gives out meanwhile.
##
## Watched together (`share`, TapeCircle) it only shows what the one with the camera does: the keys are not its own then.

signal tape_wanted

const LAYER_INDEX: int = 7
## The flip screen in its own pixels.
const SCREEN: Vector2i = Vector2i(320, 240)
const ROWS: int = 8
const ROW_HEIGHT: int = 22
const LIST_TOP: int = 24
const LIST_WIDTH: int = 158
const PREVIEW: Rect2 = Rect2(172.0, 26.0, 140.0, 105.0)
const GLASS: Color = Color(0.03, 0.045, 0.085)
const BAR: Color = Color(0.10, 0.16, 0.32)
const CHOSEN: Color = Color(0.20, 0.34, 0.66)
const FLIP: Shader = preload("res://assets/shaders/flip_screen.gdshader")
const CRACK: Texture2D = preload("res://assets/items/textures/tex_cam_crack.png")
const SAID_SECONDS: float = 1.4
## How far the row under the cursor shakes where nobody dares to open it (pixels of the flip screen).
const TREMBLE: float = 1.6
const DATE_LINE: float = 22.0
## The last line of the screen says what its keys do.
const HINT_LINE: float = 12.0
## Words keep so far from the right edge at the bottom: the glass is cracked in that corner.
const CRACKED_CORNER: float = 34.0
## The end of his last recording: the tune somebody whistles over the fallen camera.
const WHISTLE: AudioStream = preload("res://assets/audio/sfx/whistle.wav")
const WHISTLE_BEFORE_END: float = 2.6
const WHISTLE_DB: float = -14.0
const CLIP_DB: float = -8.0

## Where the flip screen was last seen (shares of the window): the last recording grows out of it (ArmanTapeView).
static var last_glass: Rect2 = Rect2()

var browser: CameraBrowser = CameraBrowser.new()
var folders: Array[CameraFiles.Folder]:
	get: return browser.folders
var folder_index: int:
	get: return browser.folder_index
	set(value): browser.folder_index = value
## The files are on the screen, not the folders.
var in_folder: bool:
	get: return browser.in_folder
var index: int:
	get: return browser.index
## The chosen file fills the screen.
var is_viewing: bool:
	get: return browser.is_viewing
## Watched together: his last recording is locked, and this many of so many are there.
var here: int = 0
var needed: int = 0
## Watched together by somebody without the camera: a copy of it is before their face, and this says whether it is there.
var copy: CamcorderLook
var is_copy_square: bool = false

var _view: Control
var _paper: Control
var _port: SubViewport
var _glass: Polygon2D
## Whose keys these are not (`share`).
var _circle: TapeCircle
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


## Sharp, over the game's own low picture, like the phone's screen.
static func create(parent: Node) -> CameraMenu:
	var made: CameraMenu = CameraMenu.new()
	made.name = "CameraMenu"
	made.custom_viewport = parent.get_tree().root
	parent.add_child(made, true)
	return made


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Screen"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_to_group(CutscenePlayer.HUD_GROUP)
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


## The screen is drawn small, in its own pixels.
func _build_flip_screen() -> void:
	_port = SubViewport.new()
	_port.name = "Flip"
	_port.size = SCREEN
	_port.disable_3d = true
	_port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_port)
	_paper = Control.new()
	_paper.size = SCREEN
	_paper.draw.connect(_draw_paper)
	_port.add_child(_paper)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = FLIP
	look.set_shader_parameter(&"crack_tex", CRACK)
	CamcorderLook.crack_in_its_corner(look)
	_glass = Polygon2D.new()
	_glass.name = "Glass"
	_glass.texture = _port.get_texture()
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var size_px: Vector2 = Vector2(SCREEN)
	_glass.uv = PackedVector2Array([Vector2.ZERO, Vector2(size_px.x, 0.0), size_px, Vector2(0.0, size_px.y)])
	_glass.material = look
	_glass.visible = false
	_view.add_child(_glass)


func _exit_tree() -> void:
	close()


func is_open() -> bool:
	return _open


func open(player: Player, item: WorldItem, log: TapeLog) -> void:
	_player = player
	_item = item
	_log = log
	browser.folders = CameraFiles.folders(get_tree().get_node_count_in_group(&"players"))
	browser.is_viewing = false
	browser.restore(browser.state())
	_show()
	if not player.inventory.changed.is_connected(_look_at_the_hands):
		player.inventory.changed.connect(_look_at_the_hands)
	player.input_locked = true
	log.ask_watching(true)
	TapeSounds.play_flat(self, "click", -10.0)


func _show() -> void:
	_said_left = 0.0
	_frame_of = ""
	_pressed = false
	_clock = 0.0
	_open = true
	HudCurtain.put(_view, true)
	_glass.visible = false


## The files as they all see them: `together` is moved by the circle, nobody presses anything here. `item` is the camera
## for whoever holds it, null for one who looks over their shoulder at `with_copy`.
func share(circle: TapeCircle, player: Player, item: WorldItem, with_copy: CamcorderLook, together: CameraBrowser) -> void:
	_circle = circle
	_player = player
	_item = item
	_log = TapeLog.current
	copy = with_copy
	browser = together
	_show()


## Watched together: a key was pressed on the camera, and this is what it did. `second`: how long the file runs already.
func follow(did: CameraBrowser.Did, second: float = 0.0) -> void:
	if did == CameraBrowser.Did.REFUSED:
		_say(tr(browser.folders[browser.folder_index].locked_key))
	elif did == CameraBrowser.Did.LAST_TAPE:
		_say(wait_words())
	else:
		_said_left = 0.0
		_restart_clip(second)


## "WAIT FOR THE OTHERS (2/4)".
func wait_words() -> String:
	return tr("CAM_WAIT").format({"here": here, "all": needed})


func is_locked(file: CameraFiles.Entry) -> bool:
	return _circle != null and here < needed and CameraBrowser.is_the_last(file)


func close() -> void:
	if not _open:
		return
	_open = false
	HudCurtain.put(_view, false)
	_whistle.stop()
	_sound.stop()
	if _circle != null:
		return
	if is_instance_valid(_player):
		_player.input_locked = false
		if _player.inventory.changed.is_connected(_look_at_the_hands):
			_player.inventory.changed.disconnect(_look_at_the_hands)
	if is_instance_valid(_log) and _log.is_inside_tree():
		_log.ask_watching(false)


## The chosen file, or null among the folders.
func current() -> CameraFiles.Entry:
	return browser.current()


func _files() -> Array[CameraFiles.Entry]:
	return browser.files()


## Up (-1) or down (+1).
func step(direction: int) -> void:
	_do(CameraBrowser.Press.UP if direction < 0 else CameraBrowser.Press.DOWN)


func press() -> void:
	_pressed = true


## A click opens the folder or the file, or goes back from it.
func release() -> void:
	if _pressed:
		_pressed = false
		_do(CameraBrowser.Press.OK)


## Out of the file, out of the folder, or out of the menu.
func back() -> void:
	_do(CameraBrowser.Press.BACK)


## A key of the camera, pressed by whoever holds it alone.
func _do(key: CameraBrowser.Press) -> void:
	var shown: CamcorderLook = look()
	if shown != null:
		shown.keys.tap(CamcorderLook.KEYS[key])
	match browser.press(key):
		CameraBrowser.Did.MOVED:
			_restart_clip()
			_click("cam_nav")
		CameraBrowser.Did.WENT_IN:
			_restart_clip()
			_click("cam_denied" if is_viewing and current().is_damaged() else "cam_nav")
		CameraBrowser.Did.WENT_BACK:
			_restart_clip()
			_click("cam_nav")
		CameraBrowser.Did.REFUSED:
			_say(tr(folders[folder_index].locked_key))
			_click("cam_denied")
		CameraBrowser.Did.TEAM_TAPE:
			close()
			tape_wanted.emit()
		CameraBrowser.Did.LEFT_IT:
			close()


func _say(words: String) -> void:
	_said = words
	_said_left = SAID_SECONDS


## The clip starts from its beginning; the artist's with its own sound.
func _restart_clip(second: float = 0.0) -> void:
	_clock = second
	_whistle.stop()
	_sound.stop()
	var file: CameraFiles.Entry = current()
	if is_viewing and file != null and file.is_video and not file.is_damaged() and not file.is_filmed():
		_sound.stream = ItemSounds.stream(CameraFiles.CLIP_SOUND % file.id)
		_sound.play(clampf(second, 0.0, _sound.stream.get_length()) if _sound.stream != null else 0.0)


func _click(sound: String) -> void:
	ItemSounds.play(_player, sound, -16.0, 4.0)


func _input(event: InputEvent) -> void:
	if not _open or _circle != null:
		return
	var up: bool = event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward")
	var down: bool = event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back")
	if up:
		step(-1)
	elif down:
		step(1)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_do(CameraBrowser.Press.LEFT)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_do(CameraBrowser.Press.RIGHT)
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
	if (_circle == null and not _is_in_hand()) or not is_instance_valid(_player):
		close()
		return
	var before: float = _clock
	_clock += delta
	_said_left = maxf(_said_left - delta, 0.0)
	_whistle_at_the_end(before)
	_view.size = get_tree().root.get_visible_rect().size
	_place_glass()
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
	return mini(int(_clock * file.rate()), file.frames() - 1) if is_viewing else file.preview_frame()


## The picture of a file now, and the part of it to show.
func _picture_of(file: CameraFiles.Entry) -> Texture2D:
	var number: int = frame_index(file) if file.is_filmed() else 0
	var wanted: String = "%s/%d/%s/%s" % [file.id, number, file.is_filmed(), browser.has_one_more]
	if _frame_of != wanted:
		_frame_of = wanted
		if file.id == CameraFiles.TEAM_PHOTO:
			_frame = TeamPhoto.picture(_heroes(), browser.has_one_more)
		elif not file.is_video:
			_frame = file.picture()
		else:
			_frame = ArmanReel.texture(file.record_key, number) if file.is_filmed() else file.sheet()
	return _frame


## Who is on the group picture: everybody of this game, in the same order on every machine.
func _heroes() -> Array[int]:
	var team: Array[Node] = get_tree().get_nodes_in_group(&"players").filter(func(node: Node) -> bool:
		return node is Player and node.multiplayer == multiplayer)
	team.sort_custom(func(a: Node, b: Node) -> bool: return a.get_multiplayer_authority() < b.get_multiplayer_authority())
	var heroes: Array[int] = []
	heroes.assign(team.map(func(node: Node) -> int: return (node as Player).character))
	return heroes


func _part_of(file: CameraFiles.Entry, picture: Texture2D, box: Vector2) -> Rect2:
	if not file.is_video or file.is_filmed():
		return _cover(picture.get_size(), box)
	var number: int = frame_index(file)
	var cell: Vector2 = Vector2(number % CameraFiles.SHEET_COLUMNS, number / CameraFiles.SHEET_COLUMNS)
	return Rect2(cell * CameraFiles.SHEET_FRAME, CameraFiles.SHEET_FRAME)


# ---- the flip screen in the picture of the game ----------------------------------------------------------------

## The camera before this player's face.
func look() -> CamcorderLook:
	if is_instance_valid(copy):
		return copy
	return CamcorderLook.inside(_item) if is_instance_valid(_item) else null


## The glass of the camera in the full picture, as PhoneScreen does it.
func _place_glass() -> void:
	var shown: CamcorderLook = look()
	if shown != null:
		shown.set_picture(_port.get_texture(), Vector2(SCREEN), false)
	_glass.visible = shown != null and (is_copy_square if copy != null else _player.camera_strap.is_square())
	if not _glass.visible:
		return
	var angle: float = CamcorderPose.leaf_angle(float(get_tree().root.size.y))
	var frame: SubViewportContainer = _player.camera().get_viewport().get_parent() as SubViewportContainer
	var area: Vector2 = frame.size if frame != null else _view.size
	var corners: PackedVector2Array = CamcorderPose.leaf_glass(area, angle, shown.nod())
	_glass.polygon = frame.get_global_transform() * corners if frame != null else corners
	last_glass = Rect2(_glass.polygon[0] / _view.size, (_glass.polygon[2] - _glass.polygon[0]) / _view.size)


func _hint() -> String:
	if browser.has_one_more or browser.by_itself == CameraBrowser.ByItself.SHOWS_THE_LIGHTS:
		# It goes by itself: no key does anything now.
		return ""
	if _circle != null:
		if _circle.holds(_player):
			return tr("CAM_HINT_HOLDER")
		return tr("CAM_HINT_LOOKER")
	if in_folder:
		return tr("CAM_HINT_FILE" if is_viewing else "CAM_HINT_FOLDER")
	return tr("CAM_HINT_LIST")


# ---- the screen itself, 320 x 240 -------------------------------------------------------------------------------

func _draw_paper() -> void:
	if not _open:
		return
	_paper.draw_rect(Rect2(Vector2.ZERO, SCREEN), GLASS, true)
	if is_viewing and current() != null:
		_draw_file(current())
	else:
		_draw_list()
	Pixel.text(_paper, Vector2(8.0, SCREEN.y - HINT_LINE + 1.0), _hint(), TapeDraw.DIM)
	if _said_left > 0.0:
		_draw_said()


## A word of the camera over the picture: big when it fits, else in lines.
func _draw_said() -> void:
	var big: PackedStringArray = Pixel.wrap(_said, 116)
	var scale: int = 2 if big.size() <= 2 else 1
	var lines: PackedStringArray = big if scale == 2 else Pixel.wrap(_said, 232)
	var line: float = Pixel.LINE * scale
	var box: Rect2 = Rect2(34.0, 0.0, 252.0, lines.size() * line + 22.0)
	box.position.y = roundf(SCREEN.y * 0.5 - box.size.y * 0.5)
	_paper.draw_rect(box, Color.BLACK, true)
	_paper.draw_rect(box, TapeDraw.REC_RED, false, 2.0)
	for number: int in lines.size():
		Pixel.centred(_paper, Vector2(SCREEN.x * 0.5, box.position.y + 12.0 + number * line), lines[number], TapeDraw.INK, scale)


func _draw_list() -> void:
	var rows: int = _files().size() if in_folder else browser.rows()
	var chosen: int = index if in_folder else folder_index
	_paper.draw_rect(Rect2(0.0, 0.0, SCREEN.x, 18.0), BAR, true)
	Pixel.text(_paper, Vector2(8.0, 5.0), folders[folder_index].name if in_folder else tr("CAM_TITLE"), TapeDraw.AMBER)
	Pixel.to_the_right(_paper, Vector2(312.0, 5.0), "%d/%d" % [chosen + 1, rows], TapeDraw.DIM)
	var first: int = clampi(chosen - ROWS / 2, 0, maxi(rows - ROWS, 0))
	for row: int in mini(ROWS, rows):
		var number: int = first + row
		var box: Rect2 = Rect2(4.0, LIST_TOP + row * ROW_HEIGHT, LIST_WIDTH, ROW_HEIGHT - 2)
		if number == chosen:
			box.position += _row_shake()
			_paper.draw_rect(box, CHOSEN, true)
		if in_folder:
			_draw_file_row(box, _files()[number])
		else:
			_draw_folder_row(box, number)
	if first + ROWS < rows:
		Pixel.centred(_paper, Vector2(4.0 + LIST_WIDTH * 0.5, LIST_TOP + ROWS * ROW_HEIGHT), Pixel.DOWN, TapeDraw.DIM)
	if in_folder:
		_draw_preview()
	elif folder_index < folders.size():
		_draw_folder_preview(folders[folder_index])


## How far the row under the cursor is off its place now: only where the camera itself has put it on his last recording.
func _row_shake() -> Vector2:
	return tremble(_clock) if browser.by_itself == CameraBrowser.ByItself.TREMBLES else Vector2.ZERO


static func tremble(time: float) -> Vector2:
	return Vector2(roundf(sin(time * 47.0) * TREMBLE), roundf(sin(time * 61.0 + 1.0) * TREMBLE * 0.5))


func _draw_folder_row(box: Rect2, number: int) -> void:
	var at: Vector2 = box.position + Vector2(6.0, 6.0)
	if number >= folders.size():
		Pixel.text(_paper, at, tr("CAM_TEAM_TAPE") % _log.clips().size(), TapeDraw.AMBER)
		return
	var folder: CameraFiles.Folder = folders[number]
	_paper.draw_rect(Rect2(at + Vector2(0.0, 1.0), Vector2(5.0, 2.0)), TapeDraw.AMBER, true)
	_paper.draw_rect(Rect2(at + Vector2(0.0, 2.0), Vector2(11.0, 6.0)), TapeDraw.AMBER, true)
	Pixel.text(_paper, at + Vector2(17.0, 0.0), folder.name, TapeDraw.DIM if folder.locked_key != "" else TapeDraw.INK)
	var side: String = Pixel.LOCK if folder.locked_key != "" else CameraFiles.with_weekday(folder.date).trim_suffix(folder.date.substr(5))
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
	var side: String = tr("CAM_DAMAGED_SHORT") if damaged else (Pixel.LOCK if is_locked(file) else file.time)
	Pixel.to_the_right(_paper, Vector2(box.end.x - 5.0, at.y), Pixel.cut(side, 72), TapeDraw.REC_RED if damaged else TapeDraw.DIM)


func _draw_folder_preview(folder: CameraFiles.Folder) -> void:
	_paper.draw_rect(PREVIEW, Color.BLACK, true)
	if folder.locked_key != "":
		Pixel.centred(_paper, PREVIEW.get_center() - Vector2(0.0, 12.0), Pixel.LOCK, TapeDraw.DIM, 3)
	elif not folder.files.is_empty():
		_draw_picture(PREVIEW, folder.files[0])
	Pixel.text(_paper, PREVIEW.position + Vector2(0.0, PREVIEW.size.y + 8.0), CameraFiles.with_weekday(folder.date), TapeDraw.DIM)
	if folder.locked_key == "":
		Pixel.to_the_right(_paper, PREVIEW.end + Vector2(0.0, 8.0), str(folder.files.size()), TapeDraw.DIM)


func _draw_preview() -> void:
	var file: CameraFiles.Entry = current()
	if file == null:
		return
	_draw_picture(PREVIEW, file)
	Pixel.text(_paper, PREVIEW.position + Vector2(0.0, PREVIEW.size.y + 8.0), "%s  %s" % [CameraFiles.with_weekday(file.date), file.time], TapeDraw.DIM)
	if is_locked(file):
		_paper.draw_rect(PREVIEW, Color(0.0, 0.0, 0.0, 0.72), true)
		Pixel.centred(_paper, PREVIEW.get_center() - Vector2(0.0, 12.0), Pixel.LOCK, TapeDraw.AMBER, 3)
		var at: Vector2 = Vector2(PREVIEW.position.x, PREVIEW.end.y + 22.0)
		for line: String in Pixel.wrap(wait_words(), int(PREVIEW.size.x)):
			Pixel.text(_paper, at, line, TapeDraw.AMBER)
			at.y += Pixel.LINE
		return
	_draw_note(Vector2(PREVIEW.position.x, PREVIEW.end.y + 22.0), PREVIEW.size.x, file)


func _draw_file(file: CameraFiles.Entry) -> void:
	_draw_picture(Rect2(Vector2.ZERO, SCREEN), file)
	var width: float = SCREEN.x - 8.0 - CRACKED_CORNER
	var lines: int = _note_of(file, width).size()
	var hint: float = HINT_LINE if _hint() != "" else 0.0
	# What nobody asked it to show has its day under it, big.
	var is_dated: bool = browser.by_itself == CameraBrowser.ByItself.SHOWS_THE_LIGHTS
	var strip: float = lines * Pixel.LINE + 8.0 + hint + (DATE_LINE if is_dated else 0.0)
	_paper.draw_rect(Rect2(0.0, SCREEN.y - strip, SCREEN.x, strip), Color(0.0, 0.0, 0.0, 0.96), true)
	_paper.draw_rect(Rect2(0.0, 0.0, SCREEN.x, 16.0), Color(0.0, 0.0, 0.0, 0.7), true)
	Pixel.text(_paper, Vector2(8.0, 4.0), file.id, TapeDraw.INK)
	if is_dated:
		Pixel.to_the_right(_paper, Vector2(312.0, 4.0), file.time, TapeDraw.INK)
		Pixel.text(_paper, Vector2(8.0, SCREEN.y - strip + 6.0), CameraFiles.with_weekday(file.date), TapeDraw.AMBER, 2)
	else:
		Pixel.to_the_right(_paper, Vector2(312.0, 4.0), "%s  %s" % [CameraFiles.with_weekday(file.date), file.time], TapeDraw.INK)
	if file.is_video and not file.is_damaged():
		var played: float = minf(_clock / maxf(file.seconds(), 0.01), 1.0)
		_paper.draw_rect(Rect2(0.0, SCREEN.y - strip, SCREEN.x * played, 2.0), TapeDraw.AMBER, true)
	_draw_note(Vector2(8.0, SCREEN.y - hint - lines * Pixel.LINE - 2.0), width, file)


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
