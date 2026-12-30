class_name TapeUploadPanel
extends CanvasLayer
## The selection screen of the forestry PC (docs/story/NEW_MECHANICS.md M6.2): the tape as a list, tick up to 4
## clips, "Send". W/S (or the arrows) move, Space or E ticks, Enter sends, Esc closes. The mouse is free while it is
## open. "Send" stays disabled with nothing ticked.

signal send_requested(uids: Array[String])

const LAYER_INDEX: int = 9
const ROW_COUNT_MAX: int = 8

var ticked: Array[String] = []
var cursor: int = 0

var _view: Control
var _log: TapeLog
var _screen: TapeScreen
var _clips: Array[Dictionary] = []
var _open: bool = false
var _player: Player


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Pc"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_to_group(CutscenePlayer.HUD_GROUP)
	_view.draw.connect(_draw_panel)
	add_child(_view)
	_view.visible = false


func is_open() -> bool:
	return _open


func open(log: TapeLog, screen: TapeScreen) -> void:
	_log = log
	_screen = screen
	_clips = log.clips()
	ticked.clear()
	cursor = 0
	_open = true
	HudCurtain.put(_view, true)
	_player = log.local_player()
	if _player != null:
		_player.input_locked = true


func close() -> void:
	_open = false
	HudCurtain.put(_view, false)
	if is_instance_valid(_player):
		_player.input_locked = false


## Ticks or un-ticks the clip under the cursor; at most 4 are allowed.
func toggle(row: int) -> bool:
	if row < 0 or row >= _clips.size():
		return false
	var uid: String = str(_clips[row]["uid"])
	if ticked.has(uid):
		ticked.erase(uid)
		return true
	if ticked.size() >= TapeScreen.MAX_UPLOAD_CLIPS:
		return false
	ticked.append(uid)
	return true


func can_send() -> bool:
	return not ticked.is_empty() and _screen != null and not _screen.is_busy()


## Sends the ticked clips (the panel closes). False while nothing is ticked.
func send() -> bool:
	if not can_send():
		return false
	var chosen: Array[String] = ticked.duplicate()
	close()
	send_requested.emit(chosen)
	return true


func _input(event: InputEvent) -> void:
	if not _open:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_W, KEY_UP:
			cursor = maxi(cursor - 1, 0)
		KEY_S, KEY_DOWN:
			cursor = mini(cursor + 1, maxi(_clips.size() - 1, 0))
		KEY_SPACE, KEY_E:
			toggle(cursor)
		KEY_ENTER, KEY_KP_ENTER:
			send()
		KEY_ESCAPE:
			close()
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _open:
		return
	if not is_instance_valid(_player) or _player.is_dead:
		close()
		return
	_view.queue_redraw()


func _draw_panel() -> void:
	if not _open:
		return
	var area: Vector2 = _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, area), Color(0, 0, 0, 0.55), true)
	var box: Rect2 = Rect2(area * Vector2(0.2, 0.14), area * Vector2(0.6, 0.72))
	_view.draw_rect(box, Color(0.02, 0.08, 0.04), true)
	_view.draw_rect(box, Color(0.3, 0.8, 0.4), false, 3.0)
	var size: int = maxi(int(box.size.y * 0.045), 13)
	var green: Color = Color(0.45, 1.0, 0.55)
	TapeDraw.text(_view, box.position + Vector2(size, size * 2), tr("TAPE_UPLOAD_TITLE"), int(size * 1.3), green)
	TapeDraw.text(_view, box.position + Vector2(size, size * 3.6), tr("TAPE_UPLOAD_HELP") % TapeScreen.MAX_UPLOAD_CLIPS, size, TapeDraw.DIM)
	var first: int = clampi(cursor - ROW_COUNT_MAX + 1, 0, maxi(_clips.size() - ROW_COUNT_MAX, 0))
	for row: int in range(first, mini(first + ROW_COUNT_MAX, _clips.size())):
		_draw_row(box, row, row - first, size, green)
	if _clips.is_empty():
		TapeDraw.text(_view, box.get_center(), tr("TAPE_GALLERY_EMPTY"), size, TapeDraw.DIM, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	var length: float = _screen.upload_length(maxi(ticked.size(), 1)) if _screen != null else 0.0
	var foot: String = tr("TAPE_UPLOAD_SEND") % [ticked.size(), int(length)] if can_send() else tr("TAPE_UPLOAD_NONE")
	TapeDraw.text(_view, box.position + Vector2(size, box.size.y - size), foot, size, green if can_send() else TapeDraw.DIM)


func _draw_row(box: Rect2, row: int, line: int, size: int, green: Color) -> void:
	var clip: Dictionary = _clips[row]
	var y: float = box.position.y + size * 5.6 + line * size * 2.0
	if row == cursor:
		_view.draw_rect(Rect2(box.position.x + size * 0.5, y - size * 1.3, box.size.x - size, size * 1.8), Color(0.2, 0.5, 0.25, 0.4), true)
	var mark: Rect2 = Rect2(box.position + Vector2(size, y - box.position.y - size), Vector2(size, size))
	_view.draw_rect(mark, green, str(clip["uid"]) in ticked)
	_view.draw_rect(mark, green, false, 2.0)
	var label: String = "%s   %s %d   %s   %s" % [tr("TAPE_CAT_" + str(clip.get("best", ""))), tr("TAPE_UI_CHAPTER"), int(clip.get("chapter", 1)), TapeDraw.clock(float(clip.get("duration", 0.0))), "*".repeat(TapeGallery.stars_for(int(clip.get("quality", 0))))]
	TapeDraw.text(_view, Vector2(box.position.x + size * 3.0, y), label, size, green if row == cursor else TapeDraw.INK)
