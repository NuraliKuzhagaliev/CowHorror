class_name TapeViewfinder
extends CanvasLayer
## The camcorder's viewfinder (docs/story/NEW_MECHANICS.md M2.5), its own layer above the HUD. The player's camera
## is already zoomed (`TapeLog` sets `fov_override`); this draws the 4:3 frame, REC, timecode, battery, zoom bar,
## NightShot, LOW LIGHT and the autofocus brackets that lock (turn solid) when a subject in frame films well.

const LAYER_INDEX: int = 6
const LOCK_QUALITY: float = 0.5
const PREVIEW_STEP: float = 0.2

var _view: Control
var _preview_clock: float = 0.0
var _locked: bool = false
var _dark: bool = false
var _last_forward: Vector3 = Vector3.ZERO
var _omega: float = 0.0
var _night_tint: ColorRect


func _ready() -> void:
	layer = LAYER_INDEX
	_view = Control.new()
	_view.name = "Frame"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_to_group(CutscenePlayer.HUD_GROUP)
	_view.draw.connect(_draw_view)
	add_child(_view)
	_night_tint = ColorRect.new()
	_night_tint.name = "NightTint"
	_night_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_tint.color = Color.WHITE
	_night_tint.material = _grain_material()
	_night_tint.visible = false
	_night_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_child(_night_tint)


func _process(delta: float) -> void:
	var log: TapeLog = TapeLog.current
	var up: bool = log != null and log.view_is_up()
	if not up:
		_night_tint.visible = false
		if _view.visible:
			_view.queue_redraw()
		return
	_night_tint.visible = log.camera.night_shot
	var frame: Rect2 = TapeDraw.frame_43(_view.size)
	_night_tint.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_night_tint.position = frame.position
	_night_tint.size = frame.size
	_preview_clock += delta
	if _preview_clock >= PREVIEW_STEP:
		_update_preview(log, _preview_clock)
		_preview_clock = 0.0
	_view.queue_redraw()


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
		"exclude": [player.get_rid()], "now": Time.get_ticks_msec() / 1000.0,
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
	var frame: Rect2 = TapeDraw.frame_43(area)
	var ink: Color = TapeDraw.LOCK_GREEN if log.camera.night_shot else TapeDraw.INK
	# Black bars either side of the 4:3 picture.
	_view.draw_rect(Rect2(0.0, 0.0, frame.position.x, area.y), Color.BLACK, true)
	_view.draw_rect(Rect2(frame.end.x, 0.0, area.x - frame.end.x, area.y), Color.BLACK, true)
	_draw_corners(frame, ink)
	var margin: float = frame.size.y * 0.06
	var size: int = int(frame.size.y * 0.04)
	_draw_rec(log, frame, margin, size)
	_draw_battery(log, frame, margin, size, ink)
	_draw_zoom(log, frame, margin, size, ink)
	if log.camera.night_shot:
		TapeDraw.text(_view, frame.position + Vector2(margin, frame.size.y - margin), tr("TAPE_UI_NIGHTSHOT"), size, TapeDraw.LOCK_GREEN)
	if _dark and int(Time.get_ticks_msec() / 400) % 2 == 0:
		TapeDraw.text(_view, Vector2(frame.get_center().x, frame.position.y + frame.size.y * 0.78), tr("TAPE_UI_LOW_LIGHT"), size, TapeDraw.AMBER, HORIZONTAL_ALIGNMENT_CENTER, 400.0)
	_draw_focus(frame)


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
		var seconds: float = (Time.get_ticks_msec() - log.rec_started_msec) / 1000.0
		if int(Time.get_ticks_msec() / 500) % 2 == 0:
			_view.draw_circle(base + Vector2(size * 0.4, -size * 0.35), size * 0.35, TapeDraw.REC_RED)
		TapeDraw.text(_view, base + Vector2(size * 1.1, 0.0), "%s %s" % [tr("TAPE_UI_REC"), TapeDraw.clock(seconds)], size, TapeDraw.REC_RED)
	else:
		TapeDraw.text(_view, base, tr("TAPE_UI_STBY"), size, TapeDraw.INK)


func _draw_battery(log: TapeLog, frame: Rect2, margin: float, size: int, ink: Color) -> void:
	var level: float = log.camera.battery
	var width: float = size * 2.4
	var box: Rect2 = Rect2(frame.end.x - margin - width, frame.position.y + margin + size * 0.1, width, size * 0.9)
	var colour: Color = TapeDraw.REC_RED if level < 0.15 and int(Time.get_ticks_msec() / 400) % 2 == 0 else ink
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


## NightShot: the picture below is read back, brightened four times and turned green, with film grain.
func _grain_material() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = "shader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear;\nfloat h(vec2 p){return fract(sin(dot(p, vec2(12.9898,78.233)))*43758.5453);}\nvoid fragment(){ vec3 c = texture(screen_tex, SCREEN_UV).rgb; float l = dot(c, vec3(0.3,0.59,0.11)); float g = h(FRAGCOORD.xy + vec2(TIME*91.0, TIME*37.0)); float v = clamp(l*4.0 + 0.06, 0.0, 1.0) * (0.8 + 0.4*g); COLOR = vec4(vec3(0.15,1.0,0.3) * v, 1.0); }\n"
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material
