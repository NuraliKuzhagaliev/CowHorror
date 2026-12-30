class_name TapeGallery
extends CanvasLayer
## The camcorder's flip screen (docs/story/NEW_MECHANICS.md M4.2): the clips of the team one by one, their stills
## cycling every 0.8 s, the headline category and 0-5 stars. A/D or the arrow keys go to the previous / next clip
## (the mouse wheel would change the item in the hands), a tap of the left button or Esc closes, holding the left
## button 1 s asks "Delete?" and holding it again 1 s deletes (the host decides).

const LAYER_INDEX: int = 7
const STILL_SECONDS: float = 0.8
const HOLD_SECONDS: float = 1.0
const MAX_STARS: int = 5

var index: int = 0
var armed: bool = false

var _view: Control
var _log: TapeLog
var _player: Player
var _item: WorldItem
var _clips: Array[Dictionary] = []
var _open: bool = false
var _clock: float = 0.0
var _hold: float = 0.0
var _holding: bool = false
var _triggered: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Screen"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_to_group(CutscenePlayer.HUD_GROUP)
	_view.draw.connect(_draw_screen)
	add_child(_view)
	_view.visible = false


func is_open() -> bool:
	return _open


## Opens the flip screen on the newest clip.
func open(player: Player, item: WorldItem, log: TapeLog) -> void:
	_player = player
	_item = item
	_log = log
	_clips = log.clips()
	index = maxi(_clips.size() - 1, 0)
	armed = false
	_clock = 0.0
	_open = true
	HudCurtain.put(_view, true)
	if not player.inventory.changed.is_connected(_look_at_the_hands):
		player.inventory.changed.connect(_look_at_the_hands)
	player.input_locked = true
	log.ask_watching(true)
	TapeSounds.play_flat(self, "click", -10.0)


func close() -> void:
	if not _open:
		return
	_open = false
	_holding = false
	armed = false
	HudCurtain.put(_view, false)
	if is_instance_valid(_player):
		_player.input_locked = false
		if _player.inventory.changed.is_connected(_look_at_the_hands):
			_player.inventory.changed.disconnect(_look_at_the_hands)
	if is_instance_valid(_log) and _log.is_inside_tree():
		_log.ask_watching(false)


func clip_count() -> int:
	return _clips.size()


func current_clip() -> Dictionary:
	return _clips[index] if index >= 0 and index < _clips.size() else {}


## Previous (-1) or next (+1) clip; stays at the ends.
func step(direction: int) -> void:
	if _clips.is_empty():
		return
	index = clampi(index + direction, 0, _clips.size() - 1)
	armed = false
	_clock = 0.0


## The left button went down.
func press() -> void:
	_holding = true
	_triggered = false
	_hold = 0.0


## The left button came up: a short tap closes (or cancels "Delete?").
func release() -> void:
	if _holding and not _triggered:
		if armed:
			armed = false
		else:
			close()
	_holding = false


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		step(-1)
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		step(1)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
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
	_clock += delta
	if _holding and not _triggered:
		_hold += delta
		if _hold >= HOLD_SECONDS:
			_triggered = true
			_hold = 0.0
			_on_hold_done()
	# The list follows the tape (a clip added or deleted meanwhile).
	var fresh: Array[Dictionary] = _log.clips()
	if fresh.size() != _clips.size():
		_clips = fresh
		index = clampi(index, 0, maxi(_clips.size() - 1, 0))
	_view.queue_redraw()


func _on_hold_done() -> void:
	var clip: Dictionary = current_clip()
	if clip.is_empty() or str(clip.get("by")) == "arman":
		return
	if armed:
		armed = false
		_log.ask_delete(str(clip["uid"]))
		TapeSounds.play_flat(self, "click", -8.0)
	else:
		armed = true


## How many of the 5 stars a quality earns (quality / 20, rounded up when above 0).
static func stars_for(quality: int) -> int:
	return clampi(ceili(float(quality) / 20.0), 0, MAX_STARS)


func _draw_screen() -> void:
	if not _open:
		return
	var area: Vector2 = _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, area), Color(0, 0, 0, 0.6), true)
	var screen: Rect2 = TapeDraw.frame_43(area * 0.62)
	screen.position += area * 0.19 + Vector2(0.0, area.y * 0.02)
	_view.draw_rect(screen.grow(14.0), Color(0.06, 0.06, 0.07), true)
	_view.draw_rect(screen.grow(14.0), Color(0.3, 0.3, 0.32), false, 3.0)
	var size: int = maxi(int(screen.size.y * 0.055), 12)
	if _clips.is_empty():
		_view.draw_rect(screen, Color(0.04, 0.05, 0.05), true)
		TapeDraw.text(_view, screen.get_center(), tr("TAPE_GALLERY_EMPTY"), size, TapeDraw.DIM, HORIZONTAL_ALIGNMENT_CENTER, screen.size.x)
	else:
		_draw_clip(screen, size)
	var hint: String = tr("TAPE_GALLERY_CONFIRM") if armed else tr("TAPE_GALLERY_HINT")
	TapeDraw.text(_view, Vector2(screen.get_center().x, screen.end.y + size * 2.4), hint, size, TapeDraw.AMBER if armed else TapeDraw.DIM, HORIZONTAL_ALIGNMENT_CENTER, screen.size.x * 1.4)


func _draw_clip(screen: Rect2, size: int) -> void:
	var clip: Dictionary = current_clip()
	var uid: String = str(clip["uid"])
	var slots: Array[int] = []
	for slot: int in TapeStills.SLOTS:
		if _log.still_texture(uid, slot) != null:
			slots.append(slot)
	if slots.is_empty():
		_draw_no_signal(screen)
	else:
		var slot: int = slots[int(_clock / STILL_SECONDS) % slots.size()]
		_view.draw_texture_rect(_log.still_texture(uid, slot), screen, false)
	# Scanlines.
	for row: int in range(0, int(screen.size.y), 4):
		_view.draw_line(screen.position + Vector2(0, row), screen.position + Vector2(screen.size.x, row), Color(0, 0, 0, 0.22), 1.0)
	var pad: float = size * 0.5
	TapeDraw.text(_view, screen.position + Vector2(pad, size + pad), "%s %d/%d" % [tr("TAPE_UI_CLIP"), index + 1, _clips.size()], size)
	var device: String = tr("TAPE_UI_PHONE") if str(clip.get("device")) == "phone" else tr("TAPE_UI_CAM")
	TapeDraw.text(_view, screen.position + Vector2(screen.size.x - pad, size + pad), device, size, TapeDraw.INK, HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
	var caption: String = "%s  %s %d" % [tr("TAPE_CAT_" + str(clip.get("best", ""))), tr("TAPE_UI_CHAPTER"), int(clip.get("chapter", 1))]
	TapeDraw.text(_view, screen.position + Vector2(pad, screen.size.y - size * 1.9), caption, size)
	TapeDraw.text(_view, screen.position + Vector2(pad, screen.size.y - pad), TapeDraw.clock(float(clip.get("duration", 0.0))), size, TapeDraw.DIM)
	var earned: int = TapeGallery.stars_for(int(clip.get("quality", 0)))
	for star: int in MAX_STARS:
		var centre: Vector2 = screen.position + Vector2(screen.size.x - pad - size * 0.7 - star * size * 1.35, screen.size.y - pad - size * 0.5)
		TapeDraw.star(_view, centre, size * 0.6, TapeDraw.AMBER, star < earned)


func _draw_no_signal(screen: Rect2) -> void:
	_rng.seed = int(_clock * 12.0)
	TapeDraw.static_noise(_view, screen, _rng, maxf(screen.size.x / 80.0, 4.0), 0.55)
	TapeDraw.text(_view, screen.get_center(), tr("TAPE_UI_NO_SIGNAL"), int(screen.size.y * 0.07), TapeDraw.INK, HORIZONTAL_ALIGNMENT_CENTER, screen.size.x)
