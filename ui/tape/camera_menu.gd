class_name CameraMenu
extends CanvasLayer
## The files on Arman's camcorder, on its own flip screen: a list (newest first) with a small picture of the chosen file,
## and the file itself full screen. W/S or the arrows choose, a click opens it, A/D go to its neighbours, a click or Esc
## goes back. The first row after the files is the team's own tape (`TapeGallery`). Local to the player who holds the
## camcorder; the host only hears that they are watching (`TapeLog.ask_watching`), so that no heart gives out meanwhile.

signal tape_wanted

const LAYER_INDEX: int = 7
const ROWS: int = 9
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)
const CASE: Color = Color(0.06, 0.06, 0.07)
const CASE_EDGE: Color = Color(0.3, 0.3, 0.32)
const GLASS: Color = Color(0.03, 0.045, 0.055)
const CHOSEN: Color = Color(0.92, 0.95, 0.9, 0.16)
## The end of his last recording: the tune somebody whistles over the fallen camera.
const WHISTLE: AudioStream = preload("res://assets/audio/sfx/whistle.wav")
const WHISTLE_BEFORE_END: float = 2.6
const WHISTLE_DB: float = -14.0

var files: Array[CameraFiles.Entry] = []
var index: int = 0
## The chosen file fills the screen.
var is_viewing: bool = false

var _view: Control
var _log: TapeLog
var _player: Player
var _item: WorldItem
var _open: bool = false
var _pressed: bool = false
var _clock: float = 0.0
var _whistle: AudioStreamPlayer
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
	_whistle = AudioStreamPlayer.new()
	_whistle.stream = WHISTLE
	_whistle.volume_db = WHISTLE_DB
	_whistle.bus = Settings.BUS_SFX
	add_child(_whistle)


func _exit_tree() -> void:
	close()


func is_open() -> bool:
	return _open


func open(player: Player, item: WorldItem, log: TapeLog) -> void:
	_player = player
	_item = item
	_log = log
	files = CameraFiles.all(get_tree().get_node_count_in_group(&"players"))
	index = clampi(index, 0, files.size())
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
	if is_instance_valid(_player):
		_player.input_locked = false
		if _player.inventory.changed.is_connected(_look_at_the_hands):
			_player.inventory.changed.disconnect(_look_at_the_hands)
	if is_instance_valid(_log) and _log.is_inside_tree():
		_log.ask_watching(false)


## The chosen file, or null on the row of the team's tape.
func current() -> CameraFiles.Entry:
	return files[index] if index >= 0 and index < files.size() else null


## Up (-1) or down (+1) the list; full screen it stays among the files.
func step(direction: int) -> void:
	var last: int = files.size() - 1 if is_viewing else files.size()
	var next: int = clampi(index + direction, 0, maxi(last, 0))
	if next != index:
		index = next
		_restart_clip()
		TapeSounds.play_flat(self, "click", -18.0)


func press() -> void:
	_pressed = true


## A click opens the file, or goes back to the list.
func release() -> void:
	if not _pressed:
		return
	_pressed = false
	if is_viewing:
		back()
	elif current() == null:
		close()
		tape_wanted.emit()
	else:
		is_viewing = true
		_restart_clip()
		TapeSounds.play_flat(self, "click", -10.0)


## Out of the file, or out of the menu.
func back() -> void:
	if is_viewing:
		is_viewing = false
		_restart_clip()
	else:
		close()


func _restart_clip() -> void:
	_clock = 0.0
	_whistle.stop()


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
	_whistle_at_the_end(before)
	_view.queue_redraw()


func _whistle_at_the_end(before: float) -> void:
	var file: CameraFiles.Entry = current()
	if not is_viewing or file == null or file.record_key != ArmanReel.BEHIND_THE_TREE or file.is_damaged():
		return
	var at: float = maxf(file.seconds() - WHISTLE_BEFORE_END, 0.0)
	if before <= at and _clock > at:
		_whistle.play()


## Which frame of a recording is on now: it stops at its last one.
func frame_index(file: CameraFiles.Entry) -> int:
	return mini(int(_clock * CameraFiles.FRAMES_PER_SECOND), ArmanReel.count(file.record_key) - 1) if is_viewing else 0


func _picture_of(file: CameraFiles.Entry) -> Texture2D:
	var number: int = frame_index(file) if file.is_video else 0
	var wanted: String = "%s/%d" % [file.id, number]
	if _frame_of != wanted:
		_frame_of = wanted
		_frame = ArmanReel.texture(file.record_key, number) if file.is_video else file.picture()
	return _frame


# ---- the screen -----------------------------------------------------------------------------------------------

func _draw_screen() -> void:
	if not _open:
		return
	var area: Vector2 = _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, area), SHADE, true)
	var screen: Rect2 = TapeDraw.frame_43(area * 0.7)
	screen.position += area * 0.15 - Vector2(0.0, area.y * 0.055)
	_view.draw_rect(screen.grow(14.0), CASE, true)
	_view.draw_rect(screen.grow(14.0), CASE_EDGE, false, 3.0)
	_view.draw_rect(screen, GLASS, true)
	var size: int = maxi(int(screen.size.y * 0.042), 12)
	if is_viewing and current() != null:
		_draw_file(screen, current(), size)
	else:
		_draw_list(screen, size)
	for row: int in range(0, int(screen.size.y), 4):
		_view.draw_line(screen.position + Vector2(0, row), screen.position + Vector2(screen.size.x, row), Color(0, 0, 0, 0.18), 1.0)
	var hint: String = tr("CAM_HINT_FILE") if is_viewing else tr("CAM_HINT_LIST")
	TapeDraw.text(_view, Vector2(screen.get_center().x, screen.end.y + size * 2.4), hint, size, TapeDraw.DIM, HORIZONTAL_ALIGNMENT_CENTER, area.x * 0.95)


func _draw_list(screen: Rect2, size: int) -> void:
	var pad: float = size * 0.8
	TapeDraw.text(_view, screen.position + Vector2(pad, size * 1.7), tr("CAM_TITLE"), size, TapeDraw.AMBER)
	TapeDraw.text(_view, Vector2(screen.end.x - pad, screen.position.y + size * 1.7), "%d/%d" % [index + 1, files.size() + 1], size, TapeDraw.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
	var line: float = (screen.size.y - size * 3.0) / ROWS
	var width: float = screen.size.x * 0.52
	var first: int = clampi(index - ROWS / 2, 0, maxi(files.size() + 1 - ROWS, 0))
	for row: int in mini(ROWS, files.size() + 1):
		var number: int = first + row
		var box: Rect2 = Rect2(screen.position + Vector2(pad * 0.5, size * 2.5 + row * line), Vector2(width, line * 0.92))
		if number == index:
			_view.draw_rect(box, CHOSEN, true)
			_view.draw_rect(box, TapeDraw.AMBER, false, 1.5)
		_draw_row(box, number, size)
	_draw_preview(Rect2(screen.position + Vector2(width + pad * 1.5, size * 2.5), Vector2(screen.size.x - width - pad * 2.5, screen.size.y - size * 4.0)), size)


func _draw_row(box: Rect2, number: int, size: int) -> void:
	var at: Vector2 = box.position + Vector2(size * 0.6, box.size.y * 0.5 + size * 0.36)
	if number >= files.size():
		TapeDraw.text(_view, at, tr("CAM_TEAM_TAPE") % _log.clips().size(), size)
		return
	var file: CameraFiles.Entry = files[number]
	var damaged: bool = file.is_damaged()
	_draw_kind(at + Vector2(size * 0.4, -size * 0.36), size * 0.42, file.is_video, TapeDraw.DIM if damaged else TapeDraw.INK)
	TapeDraw.text(_view, at + Vector2(size * 1.4, 0.0), file.id, size, TapeDraw.DIM if damaged else TapeDraw.INK)
	var side: String = tr("CAM_DAMAGED_SHORT") if damaged else file.time
	TapeDraw.text(_view, Vector2(box.end.x - size * 0.5, at.y), side, size, TapeDraw.REC_RED if damaged else TapeDraw.DIM, HORIZONTAL_ALIGNMENT_RIGHT, box.size.x * 0.5)


## A triangle for a recording, a small frame for a photo.
func _draw_kind(centre: Vector2, radius: float, is_video: bool, colour: Color) -> void:
	if is_video:
		_view.draw_colored_polygon(PackedVector2Array([centre + Vector2(-radius, -radius), centre + Vector2(radius, 0.0), centre + Vector2(-radius, radius)]), colour)
	else:
		_view.draw_rect(Rect2(centre - Vector2(radius, radius * 0.8), Vector2(radius * 2.0, radius * 1.6)), colour, false, 2.0)


func _draw_preview(area: Rect2, size: int) -> void:
	var file: CameraFiles.Entry = current()
	if file == null:
		return
	var box: Rect2 = TapeDraw.frame_43(area.size)
	box.position = area.position
	_draw_picture(box, file, size)
	var small: int = maxi(int(size * 0.85), 11)
	TapeDraw.text(_view, Vector2(box.position.x, box.end.y + small * 1.8), "%s  %s" % [file.date, file.time], small, TapeDraw.DIM)
	_draw_note(Rect2(Vector2(box.position.x, box.end.y + small * 2.6), Vector2(area.size.x, small * 6.0)), file, small)


func _draw_file(screen: Rect2, file: CameraFiles.Entry, size: int) -> void:
	_draw_picture(screen, file, size)
	var pad: float = size * 0.7
	var strip: float = size * 3.4
	_view.draw_rect(Rect2(Vector2(screen.position.x, screen.end.y - strip), Vector2(screen.size.x, strip)), Color(0, 0, 0, 0.55), true)
	_view.draw_rect(Rect2(screen.position, Vector2(screen.size.x, size * 2.0)), Color(0, 0, 0, 0.45), true)
	TapeDraw.text(_view, screen.position + Vector2(pad, size * 1.4), file.id, size)
	TapeDraw.text(_view, Vector2(screen.end.x - pad, screen.position.y + size * 1.4), "%s  %s" % [file.date, file.time], size, TapeDraw.INK, HORIZONTAL_ALIGNMENT_RIGHT, screen.size.x * 0.7)
	if file.is_video and not file.is_damaged():
		var played: float = minf(_clock, file.seconds())
		_view.draw_rect(Rect2(Vector2(screen.position.x, screen.end.y - strip), Vector2(screen.size.x * played / maxf(file.seconds(), 0.01), 3.0)), TapeDraw.AMBER, true)
	_draw_note(Rect2(Vector2(screen.position.x + pad, screen.end.y - strip + size * 0.4), Vector2(screen.size.x - pad * 2.0, strip)), file, size)


func _draw_note(area: Rect2, file: CameraFiles.Entry, size: int) -> void:
	var damaged: bool = file.is_damaged()
	var note: String = tr("CAM_DAMAGED") if damaged else tr(file.note_key())
	var font: Font = ThemeDB.fallback_font
	_view.draw_multiline_string(font, area.position + Vector2(0.0, size), note, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, size, 4, TapeDraw.REC_RED.lightened(0.35) if damaged else TapeDraw.INK)


## The picture itself in 4:3 (cut to fit); a damaged file shows what is left of it, or noise.
func _draw_picture(box: Rect2, file: CameraFiles.Entry, size: int) -> void:
	var picture: Texture2D = _picture_of(file)
	if picture != null:
		_view.draw_texture_rect_region(picture, box, _cover(picture.get_size(), box.size))
	if file.is_damaged():
		_rng.seed = int(_clock * 10.0)
		TapeDraw.static_noise(_view, box, _rng, maxf(box.size.x / 44.0, 4.0), 0.5 if picture == null else 0.16)
		TapeDraw.text(_view, box.get_center(), tr("CAM_DAMAGED_SHORT"), int(size * 1.2), TapeDraw.INK, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)


## The part of a picture that fills a box of another shape.
static func _cover(picture: Vector2, box: Vector2) -> Rect2:
	var scale: float = minf(picture.x / maxf(box.x, 1.0), picture.y / maxf(box.y, 1.0))
	var part: Vector2 = box * scale
	return Rect2((picture - part) * 0.5, part)
