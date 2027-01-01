class_name TapeViewfinder
extends CanvasLayer
## The camcorder's viewfinder (docs/story/NEW_MECHANICS.md M2.5), its own layer above the HUD. The player's camera
## is already zoomed (`TapeLog` sets `fov_override`); this draws the picture of the camera over the whole screen
## (viewfinder.gdshader: video by day, green NightShot, the cracked lens) with REC, timecode, battery, zoom bar, what is
## left of NightShot, LOW LIGHT and the autofocus brackets that lock (turn solid) when a subject in frame films well.
## The video phone of the later chapters keeps its plain 4:3 frame.

const LAYER_INDEX: int = 6
const LENS_LAYER: int = 0
const LOCK_QUALITY: float = 0.5
const PREVIEW_STEP: float = 0.2
const PICTURE: Shader = preload("res://assets/shaders/viewfinder.gdshader")
const CRACK: Texture2D = preload("res://assets/items/textures/tex_cam_crack_view.png")
## The picture of the camera has so many lines.
const PICTURE_LINES: float = 360.0
const NIGHT_LOW: float = 0.25

var _view: Control
var _preview_clock: float = 0.0
var _locked: bool = false
var _dark: bool = false
var _last_forward: Vector3 = Vector3.ZERO
var _omega: float = 0.0
## The picture is under the interface: what is said and what is to be done stays as sharp as it was.
var _lens: CanvasLayer
var _picture: ColorRect
var _look: ShaderMaterial
var _has_drawn: bool = false


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Frame"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_to_group(CutscenePlayer.HUD_GROUP)
	_view.draw.connect(_draw_view)
	add_child(_view)
	_look = ShaderMaterial.new()
	_look.shader = PICTURE
	_look.set_shader_parameter(&"crack_tex", CRACK)
	_picture = ColorRect.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.material = _look
	_picture.visible = false
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lens = CanvasLayer.new()
	_lens.name = "Lens"
	_lens.layer = LENS_LAYER
	add_child(_lens)
	_lens.add_child(_picture)
	# A scene that hides the interface hides it too.
	_view.visibility_changed.connect(func() -> void: _lens.visible = _view.visible)


func _process(delta: float) -> void:
	var log: TapeLog = TapeLog.current
	var player: Player = log.local_player() if log != null else null
	_show_picture(log, player)
	if log == null or not log.view_is_up():
		# Wiped once: an empty finder that is drawn for ever keeps the whole picture of the menu from resting.
		if _has_drawn:
			_has_drawn = false
			_view.queue_redraw()
		return
	_has_drawn = true
	_preview_clock += delta
	if _preview_clock >= PREVIEW_STEP:
		_update_preview(log, _preview_clock)
		_preview_clock = 0.0
	_view.queue_redraw()


func _show_picture(log: TapeLog, player: Player) -> void:
	var strap: CameraStrap = player.camera_strap if player != null else null
	_picture.visible = strap != null and strap.view_amount > 0.0
	if not _picture.visible:
		return
	var night: float = strap.night_amount()
	_look.set_shader_parameter(&"amount", strap.view_amount)
	_look.set_shader_parameter(&"night", night)
	_look.set_shader_parameter(&"dying", smoothstep(0.25, 0.0, log.camera.night_charge) * night)
	_look.set_shader_parameter(&"glitch", clampf(strap.interference + (1.0 - strap.view_amount) * 0.6, 0.0, 1.0))
	_look.set_shader_parameter(&"pixel", maxf(1.0, floorf(_view.size.y / PICTURE_LINES)))
	var item: WorldItem = strap.camera()
	var body: CamcorderLook = CamcorderLook.inside(item)
	_look.set_shader_parameter(&"crack", 1.0 if body != null and body.cracked else 0.0)


## A local copy of what the host will score, only to light the autofocus brackets (no number is ever shown).
func _update_preview(log: TapeLog, step: float) -> void:
	var player: Player = log.local_player()
	if player == null:
		return
	var view: Transform3D = player.view_transform()
	var forward: Vector3 = -view.basis.z
	_omega = rad_to_deg(_last_forward.angle_to(forward)) / step if _last_forward != Vector3.ZERO else 0.0
	_last_forward = forward
	var phone: bool = TapeLog.held_tool(player) == TapeLog.PHONE_TOOL
	var zoom: float = 1.0 if phone else log.camera.zoom()
	var found: Dictionary[int, Dictionary] = TapeSampler.sample(get_tree(), view, {
		"hfov": ClipScorer.hfov(ClipScorer.PHONE_HFOV if phone else ClipScorer.CAMCORDER_HFOV, zoom), "zoom": zoom,
		"night": log.camera.night_shot and not phone, "phone": phone, "omega": _omega,
		"walking": Vector2(player.velocity.x, player.velocity.z).length() > 0.8, "vehicle": player.vehicle != null,
		"exclude": [player.get_rid()], "now": GameClock.msec() / 1000.0,
	})
	_locked = false
	_dark = false
	var nearest: float = 999.0
	for category: int in found:
		var entry: Dictionary = found[category]
		if float(entry["q"]) >= LOCK_QUALITY:
			_locked = true
		if float(entry["angle"]) < nearest:
			nearest = float(entry["angle"])
			_dark = not bool(entry["lit"]) and not log.camera.night_shot
	if found.is_empty():
		_dark = false


func _draw_view() -> void:
	var log: TapeLog = TapeLog.current
	if log == null or not log.view_is_up():
		return
	var area: Vector2 = _view.size
	var on_phone: bool = TapeLog.held_tool(log.local_player()) == TapeLog.PHONE_TOOL
	var frame: Rect2 = TapeDraw.frame_43(area) if on_phone else Rect2(Vector2.ZERO, area)
	var ink: Color = TapeDraw.LOCK_GREEN if log.camera.night_shot else TapeDraw.INK
	if on_phone:
		# Black bars either side of the 4:3 picture.
		_view.draw_rect(Rect2(0.0, 0.0, frame.position.x, area.y), Color.BLACK, true)
		_view.draw_rect(Rect2(frame.end.x, 0.0, area.x - frame.end.x, area.y), Color.BLACK, true)
	_draw_corners(frame, ink)
	var margin: float = frame.size.y * 0.06
	var size: int = int(frame.size.y * 0.04)
	_draw_rec(log, frame, margin, size)
	_draw_battery(log, frame, margin, size, ink)
	_draw_zoom(log, frame, margin, size, ink)
	if not on_phone:
		_draw_night(log, frame, margin, size)
	if _dark and int(GameClock.msec() / 400) % 2 == 0:
		TapeDraw.text(_view, Vector2(frame.get_center().x, frame.position.y + frame.size.y * 0.78), tr("TAPE_UI_LOW_LIGHT"), size, TapeDraw.AMBER, HORIZONTAL_ALIGNMENT_CENTER, 400.0)
	_draw_focus(frame)


## What is left of NightShot, under the clock of the recording (below, the fear is written there): its key and a bar; it
## blinks near its end and says so while it rests.
func _draw_night(log: TapeLog, frame: Rect2, margin: float, size: int) -> void:
	var camera: CamState = log.camera
	var at: Vector2 = frame.position + Vector2(margin, margin + size * 2.6)
	var rests: bool = camera.night_rest > 0.0
	var blinks: bool = int(GameClock.msec() / 250) % 2 == 0
	var ink: Color = TapeDraw.DIM
	if rests or (camera.night_shot and camera.night_charge < NIGHT_LOW and blinks):
		ink = TapeDraw.REC_RED
	elif camera.night_shot:
		ink = TapeDraw.LOCK_GREEN
	if rests:
		TapeDraw.text(_view, at, tr("CAM_UI_NIGHT_RESTS") % ceili(camera.night_rest), size, ink)
		return
	TapeDraw.text(_view, at, "%s [%s]" % [tr("TAPE_UI_NIGHTSHOT"), ControlBindings.label_of(&"camera_mode")], size, ink)
	var bar: Rect2 = Rect2(at + Vector2(0.0, size * 0.5), Vector2(size * 7.0, size * 0.45))
	_view.draw_rect(bar, Color(0.0, 0.0, 0.0, 0.5), true)
	_view.draw_rect(Rect2(bar.position, Vector2(bar.size.x * camera.night_charge, bar.size.y)), ink, true)


func _draw_corners(frame: Rect2, colour: Color) -> void:
	var inset: float = frame.size.y * 0.035
	var arm: float = frame.size.y * 0.07
	var rect: Rect2 = frame.grow(-inset)
	for corner: int in 4:
		var origin: Vector2 = rect.position + Vector2(rect.size.x if corner % 2 == 1 else 0.0, rect.size.y if corner >= 2 else 0.0)
		var sx: float = -1.0 if corner % 2 == 1 else 1.0
		var sy: float = -1.0 if corner >= 2 else 1.0
		_view.draw_line(origin, origin + Vector2(arm * sx, 0.0), colour, 2.0)
		_view.draw_line(origin, origin + Vector2(0.0, arm * sy), colour, 2.0)


func _draw_rec(log: TapeLog, frame: Rect2, margin: float, size: int) -> void:
	var local: bool = log.is_recording() and log.recording_peer == multiplayer.get_unique_id()
	var phone_rec: bool = log.is_phone_recording(multiplayer.get_unique_id())
	var base: Vector2 = frame.position + Vector2(margin, margin + size)
	if local or phone_rec:
		var seconds: float = (GameClock.msec() - log.rec_started_msec) / 1000.0
		if int(GameClock.msec() / 500) % 2 == 0:
			_view.draw_circle(base + Vector2(size * 0.4, -size * 0.35), size * 0.35, TapeDraw.REC_RED)
		TapeDraw.text(_view, base + Vector2(size * 1.1, 0.0), "%s %s" % [tr("TAPE_UI_REC"), TapeDraw.clock(seconds)], size, TapeDraw.REC_RED)
	else:
		TapeDraw.text(_view, base, tr("TAPE_UI_STBY"), size, TapeDraw.INK)


func _draw_battery(log: TapeLog, frame: Rect2, margin: float, size: int, ink: Color) -> void:
	var level: float = log.camera.battery
	var width: float = size * 2.4
	var box: Rect2 = Rect2(frame.end.x - margin - width, frame.position.y + margin + size * 0.1, width, size * 0.9)
	var colour: Color = TapeDraw.REC_RED if level < 0.15 and int(GameClock.msec() / 400) % 2 == 0 else ink
	_view.draw_rect(box, colour, false, 2.0)
	_view.draw_rect(Rect2(box.end.x, box.position.y + box.size.y * 0.3, size * 0.15, box.size.y * 0.4), colour, true)
	_view.draw_rect(box.grow(-3.0).intersection(Rect2(box.position + Vector2(3, 3), Vector2((box.size.x - 6.0) * level, box.size.y - 6.0))), colour, true)


func _draw_zoom(log: TapeLog, frame: Rect2, margin: float, size: int, ink: Color) -> void:
	var steps: int = ClipScorer.ZOOM_STEPS.size()
	var bar_width: float = frame.size.x * 0.34
	var left: float = frame.get_center().x - bar_width / 2.0
	var y: float = frame.end.y - margin - size * 0.2
	_view.draw_line(Vector2(left, y), Vector2(left + bar_width, y), TapeDraw.DIM, 2.0)
	for index: int in steps:
		var x: float = left + bar_width * float(index) / float(steps - 1)
		_view.draw_line(Vector2(x, y - 5.0), Vector2(x, y + 5.0), ink if index <= log.camera.zoom_index else TapeDraw.DIM, 2.0)
	var label: String = "x%.1f" % log.camera.zoom()
	TapeDraw.text(_view, Vector2(frame.get_center().x, y - size * 0.5), label, size, ink, HORIZONTAL_ALIGNMENT_CENTER, 200.0)


func _draw_focus(frame: Rect2) -> void:
	var half: float = frame.size.y * 0.09
	var centre: Vector2 = frame.get_center()
	var rect: Rect2 = Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0)
	if _locked:
		_view.draw_rect(rect, TapeDraw.LOCK_GREEN, false, 3.0)
		return
	var arm: float = half * 0.5
	for corner: int in 4:
		var origin: Vector2 = rect.position + Vector2(rect.size.x if corner % 2 == 1 else 0.0, rect.size.y if corner >= 2 else 0.0)
		var sx: float = -1.0 if corner % 2 == 1 else 1.0
		var sy: float = -1.0 if corner >= 2 else 1.0
		_view.draw_line(origin, origin + Vector2(arm * sx, 0.0), TapeDraw.INK, 2.0)
		_view.draw_line(origin, origin + Vector2(0.0, arm * sy), TapeDraw.INK, 2.0)
