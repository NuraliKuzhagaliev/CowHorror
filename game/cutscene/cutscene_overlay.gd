class_name CutsceneOverlay
extends CanvasLayer
## What a cutscene draws over the world: the black cover (fades), the typed card text, the subtitle
## line and the "hold to skip" hint. It sits above the HUD, which is hidden while a scene plays.

const LAYER_ABOVE_HUD: int = 100
const SUBTITLE_SIZE: int = 26
const TITLE_SIZE: int = 30

var cover_alpha: float = 0.0
var title_text: String = ""
var subtitle_text: String = ""
var hint_text: String = ""

var _cover: ColorRect
var _title: Label
var _subtitle: Label
var _hint: Label
var _cover_tween: Tween
var _title_tween: Tween
var _subtitle_left: float = 0.0


func _ready() -> void:
	layer = LAYER_ABOVE_HUD
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.modulate.a = cover_alpha
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_title = _make_label(TITLE_SIZE, Control.PRESET_CENTER)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subtitle = _make_label(SUBTITLE_SIZE, Control.PRESET_CENTER_BOTTOM)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.anchor_left = 0.1
	_subtitle.anchor_right = 0.9
	# Long lines grow upwards from this line, so they never run under the hint.
	_subtitle.anchor_top = 0.92
	_subtitle.anchor_bottom = 0.92
	_subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_subtitle.offset_left = 0.0
	_subtitle.offset_right = 0.0
	_subtitle.offset_top = 0.0
	_subtitle.offset_bottom = 0.0
	_subtitle.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_subtitle.add_theme_constant_override(&"outline_size", 8)
	# In the top corner: the subtitles are at the bottom.
	_hint = _make_label(18, Control.PRESET_TOP_RIGHT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.anchor_left = 0.2
	_hint.anchor_right = 0.98
	_hint.anchor_top = 0.02
	_hint.anchor_bottom = 0.02
	_hint.grow_vertical = Control.GROW_DIRECTION_END
	_hint.offset_left = 0.0
	_hint.offset_right = 0.0
	_hint.offset_top = 0.0
	_hint.offset_bottom = 0.0
	_hint.add_theme_color_override(&"font_color", Color(0.75, 0.75, 0.75, 0.8))


func _make_label(font_size: int, preset: Control.LayoutPreset) -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	return label


func _process(delta: float) -> void:
	_subtitle_left = maxf(_subtitle_left - delta, 0.0)
	if _subtitle != null and _subtitle_left <= 0.0 and subtitle_text != "":
		subtitle_text = ""
		_subtitle.text = ""


## The cover goes to `alpha` over `seconds` (0 = at once).
func fade_to(alpha: float, seconds: float) -> void:
	if _cover_tween != null:
		_cover_tween.kill()
	if seconds <= 0.0:
		cover_alpha = alpha
		_cover.modulate.a = alpha
		return
	_cover_tween = create_tween()
	_cover_tween.tween_method(_set_cover, cover_alpha, alpha, seconds)


func _set_cover(alpha: float) -> void:
	cover_alpha = alpha
	_cover.modulate.a = alpha


## Types `text` (already translated) out over `type_seconds`; "" clears the card.
func type_title(text: String, type_seconds: float) -> void:
	if _title_tween != null:
		_title_tween.kill()
	title_text = text
	_title.text = text
	if text == "" or type_seconds <= 0.0:
		_title.visible_ratio = 1.0
		return
	_title.visible_ratio = 0.0
	_title_tween = create_tween()
	_title_tween.tween_property(_title, "visible_ratio", 1.0, type_seconds)


## A subtitle (already translated), shown for `seconds`; hidden when the player turned subtitles off.
func show_subtitle(speaker: String, text: String, seconds: float, colour: Color, enabled: bool) -> void:
	subtitle_text = "%s: %s" % [speaker, text] if speaker != "" else text
	_subtitle_left = maxf(seconds, 0.1)
	_subtitle.text = subtitle_text if enabled else ""
	_subtitle.add_theme_color_override(&"font_color", colour)


func show_hint(text: String) -> void:
	hint_text = text
	_hint.text = text
