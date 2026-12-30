class_name CameraOpening
extends CameraMenu
## The game begins inside Arman's camcorder: a black screen, a beep, the list of its files with the newest on top. The
## cursor stands on the topmost, trembles, and then runs down to the very first one, which plays. Who holds the camera, and
## what is in the one they did not dare to open, nobody says. Every peer shows it by itself (BridgeIntro says when); there is
## nothing to press.

## Seconds: the list comes up, the cursor trembles until, it is on the first file, that one is opened, and it is over.
const LIST_AT: float = 0.35
const RUNS_AT: float = 2.3
const RUNS_FOR: float = 0.75
const PLAY_AT: float = 3.35
const OVER_AT: float = 4.0
## How far the row under the cursor shakes (pixels of the flip screen).
const TREMBLE: float = 1.6
const CLICK_DB: float = -14.0
const BEEP_DB: float = -10.0
const BEEP: AudioStream = preload("res://assets/audio/map_v15/camera_beep_stop.wav")

var _time: float = 0.0
var _beep: AudioStreamPlayer


static func show_on(parent: Node, from: float = 0.0) -> CameraOpening:
	var made: CameraOpening = CameraOpening.new()
	made.name = "CameraOpening"
	made.custom_viewport = parent.get_tree().root
	parent.add_child(made)
	made._begin(from)
	return made


func _begin(from: float) -> void:
	browser = CameraBrowser.of(1)
	browser.has_team_tape = false
	browser.go_in()
	_beep = AudioStreamPlayer.new()
	_beep.stream = BEEP
	_beep.volume_db = BEEP_DB
	_beep.bus = Settings.BUS_SFX
	add_child(_beep)
	_beep.play()
	_show()
	_time = from
	_glass.visible = true


## It plays by itself.
func _input(_event: InputEvent) -> void:
	pass


## Where the cursor is at a moment: on the topmost, then faster and faster down to the last.
static func row_at(time: float, rows: int) -> int:
	var ran: float = clampf((time - RUNS_AT) / RUNS_FOR, 0.0, 1.0)
	return mini(int(ran * ran * 0.35 * rows + ran * 0.65 * rows), rows - 1)


func _process(delta: float) -> void:
	if not _open:
		return
	_time += delta
	_clock += delta
	_paper.visible = _time >= LIST_AT
	while browser.index < row_at(_time, browser.files().size()):
		browser.step(1)
		_tick("cam_nav")
	if _time >= PLAY_AT and not is_viewing:
		browser.go_in()
		_clock = 0.0
		_tick("cam_nav")
	if _time >= OVER_AT:
		_open = false
		queue_free()
		return
	_view.size = get_tree().root.get_visible_rect().size
	_place_glass()
	_view.queue_redraw()
	_paper.queue_redraw()


func _tick(sound: String) -> void:
	var click: AudioStreamPlayer = AudioStreamPlayer.new()
	click.stream = ItemSounds.stream(sound)
	click.volume_db = CLICK_DB
	click.bus = Settings.BUS_SFX
	add_child(click)
	click.play()


## The flip screen fills the height of the picture: one is looking into it.
func _place_glass() -> void:
	var area: Vector2 = _view.size
	var size_px: Vector2 = Vector2(SCREEN) * area.y / SCREEN.y
	var corner: Vector2 = (area - size_px) * 0.5
	_glass.polygon = PackedVector2Array([
		corner, corner + Vector2(size_px.x, 0.0), corner + size_px, corner + Vector2(0.0, size_px.y)])


## Nothing but black round it, and no hint of a key.
func _draw_screen() -> void:
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color.BLACK, true)


## What is in a file one sees only when it plays.
func _draw_preview() -> void:
	_paper.draw_rect(PREVIEW, Color.BLACK, true)
	Pixel.centred(_paper, PREVIEW.get_center() - Vector2(0.0, 12.0), Pixel.RIGHT, TapeDraw.DIM, 3)


func _draw_note(_at: Vector2, _width: float, _file: CameraFiles.Entry) -> void:
	pass


## The row under the cursor trembles as long as nobody dares.
func _row_shake() -> Vector2:
	if _time < LIST_AT or _time >= RUNS_AT:
		return Vector2.ZERO
	return Vector2(roundf(sin(_time * 47.0) * TREMBLE), roundf(sin(_time * 61.0 + 1.0) * TREMBLE * 0.5))
