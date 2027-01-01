class_name TapePlaybackView
extends CanvasLayer
## The picture of the team playback (docs/story/NEW_MECHANICS.md M5.3): a VHS-looking full-screen TV with the stills
## of the chosen clips, a caption and a timecode. Driven by its own clock from `begin`; `TapePlayback` frees it
## when the cutscene ends. A still that was never captured shows static ("no signal"), never an invented picture.

const LAYER_INDEX: int = 8
const WIPE_SECONDS: float = 0.18
## The colours run a little to both sides (pixels, and how much of it): a tape, and still nobody is seen twice.
const BLEEDS: float = 2.0
const BLEED: float = 0.1
const LINES: Color = Color(0.0, 0.0, 0.0, 0.1)
const EDGE: Color = Color(0.0, 0.0, 0.0, 0.14)

var uids: Array[String] = []
var clock: float = 0.0

var _view: Control
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_still: Vector2i = Vector2i(-2, -1)


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Tv"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_draw_tv)
	add_child(_view)


func begin(clip_uids: Array[String]) -> void:
	uids = clip_uids
	clock = 0.0
	TapeSounds.play_flat(self, "click", -8.0)


func _process(delta: float) -> void:
	clock += delta
	var frame: Dictionary = TapePlayback.frame_at(clock, uids.size())
	var key: Vector2i = Vector2i(int(frame["clip"]), int(frame["into"] / 1.25) if int(frame["clip"]) >= 0 else 0)
	if key != _last_still:
		_last_still = key
		TapeSounds.play_flat(self, "static", -14.0)
	_view.queue_redraw()


func _draw_tv() -> void:
	var area: Vector2 = _view.size
	var frame: Dictionary = TapePlayback.frame_at(clock, uids.size())
	var clip_index: int = int(frame["clip"])
	var tv: Rect2 = Rect2(Vector2.ZERO, area)
	_view.draw_rect(tv, Color.BLACK, true)
	var picture: Rect2 = TapeDraw.frame_43(area)
	var size: int = maxi(int(area.y * 0.04), 14)
	_rng.seed = int(clock * 24.0)
	if clip_index < 0 or clip_index >= uids.size():
		TapeDraw.static_noise(_view, picture, _rng, maxf(picture.size.x / 120.0, 4.0), 0.5)
		var label: String = tr("TAPE_PLAY_START") if clip_index < 0 else tr("TAPE_PLAY_END")
		TapeDraw.text(_view, picture.get_center(), label, size * 2, TapeDraw.INK, HORIZONTAL_ALIGNMENT_CENTER, picture.size.x)
	else:
		_draw_still(picture, frame, clip_index, size)
	_draw_vhs(picture)


func _draw_still(picture: Rect2, frame: Dictionary, clip_index: int, size: int) -> void:
	var uid: String = uids[clip_index]
	var log: TapeLog = TapeLog.current
	# The stills that exist share the 5 s equally (a clip whose middle stills were never taken still plays through).
	var held: Array[int] = []
	for slot: int in TapeStills.SLOTS:
		if log != null and log.still_texture(uid, slot) != null:
			held.append(slot)
	var inside: float = clock - TapePlayback.INTRO_SECONDS - clip_index * TapePlayback.CLIP_SECONDS
	var share: float = TapePlayback.CLIP_SECONDS / maxf(held.size(), 1.0)
	var pick: int = clampi(int(inside / share), 0, maxi(held.size() - 1, 0))
	var texture: Texture2D = log.still_texture(uid, held[pick]) if not held.is_empty() else null
	frame = frame.duplicate()
	frame["into"] = inside - pick * share
	if texture == null:
		TapeDraw.static_noise(_view, picture, _rng, maxf(picture.size.x / 100.0, 4.0), 0.55)
		TapeDraw.text(_view, picture.get_center(), tr("TAPE_UI_NO_SIGNAL"), size * 2, TapeDraw.INK, HORIZONTAL_ALIGNMENT_CENTER, picture.size.x)
	else:
		_view.draw_texture_rect(texture, picture, false, Color(0.94, 0.97, 0.95))
		_view.draw_texture_rect(texture, Rect2(picture.position + Vector2(BLEEDS, 0), picture.size), false, Color(1.0, 0.2, 0.2, BLEED))
		_view.draw_texture_rect(texture, Rect2(picture.position - Vector2(BLEEDS, 0), picture.size), false, Color(0.2, 0.9, 1.0, BLEED))
	if float(frame["into"]) < WIPE_SECONDS:
		var strength: float = 1.0 - float(frame["into"]) / WIPE_SECONDS
		TapeDraw.static_noise(_view, picture, _rng, maxf(picture.size.x / 90.0, 4.0), 0.9 * strength)
	var clip: Dictionary = log.clip_of(uid) if log != null else {}
	var pad: float = size * 0.7
	var category: String = str(clip.get("best", ""))
	var caption: String = "%s  %d/%d" % [tr("TAPE_CAT_" + category) if category != "" else tr("TAPE_UI_NO_SIGNAL"), clip_index + 1, uids.size()]
	TapeDraw.text(_view, picture.position + Vector2(pad, picture.size.y - pad), caption, size)
	var local: float = clock - TapePlayback.INTRO_SECONDS - clip_index * TapePlayback.CLIP_SECONDS
	TapeDraw.text(_view, picture.position + Vector2(pad, pad + size), "PLAY  " + TapeDraw.clock(float(clip.get("duration", 0.0)) * local / TapePlayback.CLIP_SECONDS), size, TapeDraw.INK)


## Scanlines, a rolling tracking band and a dark vignette over the picture.
func _draw_vhs(picture: Rect2) -> void:
	for row: int in range(0, int(picture.size.y), 3):
		_view.draw_line(picture.position + Vector2(0, row), picture.position + Vector2(picture.size.x, row), LINES, 1.0)
	var band_y: float = fmod(clock * picture.size.y * 0.35, picture.size.y)
	_view.draw_rect(Rect2(picture.position + Vector2(0, band_y), Vector2(picture.size.x, picture.size.y * 0.04)), Color(1, 1, 1, 0.05), true)
	var edge: float = picture.size.y * 0.12
	_view.draw_rect(Rect2(picture.position, Vector2(picture.size.x, edge)), EDGE, true)
	_view.draw_rect(Rect2(picture.position + Vector2(0, picture.size.y - edge), Vector2(picture.size.x, edge)), EDGE, true)
