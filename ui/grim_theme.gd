class_name GrimTheme
extends RefCounted
## One look for every menu of the game: soot, worn edges, old blood, the letters of Arman's camcorder, and a stroke of blood
## under whatever has the keys. The colours of the camcorder's own screen are in `CameraPanel`; the pictures are painted by
## tools/menu/make_menu_art.py.

const FONT_SIZE: int = 16
const TITLE_SIZE: int = 32
## Words, quieter words, and what stands over them. Each has a contrast of 4.5 or more on `SOOT`.
const INK: Color = Color(0.89, 0.86, 0.80)
const QUIET: Color = Color(0.66, 0.62, 0.58)
const TITLE: Color = Color(0.91, 0.32, 0.27)
const AMBER: Color = Color(1.0, 0.78, 0.25)
const OFF: Color = Color(0.56, 0.52, 0.50)
## The darkest and the lightest of what words stand on here.
const SOOT: Color = Color(0.06, 0.045, 0.048)
const PLATE: Color = Color(0.105, 0.07, 0.074)
const HOVER: Color = Color(0.17, 0.075, 0.075)
const CHOSEN: Color = CameraPanel.CHOSEN
const RIM: Color = Color(0.30, 0.13, 0.12)
## A title over the other words of a panel.
const TITLE_LABEL: StringName = &"GrimTitle"
const QUIET_LABEL: StringName = &"GrimQuiet"

const PLAIN: FontFile = preload("res://assets/fonts/pt_sans/PT_Sans-Web-Regular.ttf")
const PANEL: Texture2D = preload("res://assets/menu/panel.png")
const STROKE: Texture2D = preload("res://assets/menu/stroke.png")
const GRIP: Texture2D = preload("res://assets/menu/grip.png")
const CARD: Texture2D = preload("res://assets/menu/card.png")
## The corners of the panel's picture that are never stretched, and the room inside its edge.
const CORNER: float = 20.0
const ROOM: float = 20.0
## Behind a menu that lies over the game: a share of the light is taken, and blood runs down the upper edge.
const OVER_THE_GAME: float = 0.55

static var _made: Theme


## This screen and everything in it look like that from now on.
static func wear(screen: Control) -> void:
	if _made == null:
		_made = _make()
	screen.theme = _made
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func as_title(label: Label) -> Label:
	label.theme_type_variation = TITLE_LABEL
	return label


## What has run down over the whole screen; `share`: how much of it is seen.
static func stain(share: float = 1.0) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.name = "Stain"
	made.texture = CARD
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	made.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.modulate.a = share
	return made


## A darker game behind a menu, with the stain on it. It takes no clicks.
static func shade() -> Control:
	var made: ColorRect = ColorRect.new()
	made.name = "Shade"
	made.color = Color(0.0, 0.0, 0.0, OVER_THE_GAME)
	made.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(stain())
	return made


static func _make() -> Theme:
	var made: Theme = Theme.new()
	# The few signs those letters do not have come from a plain font.
	var letters: FontVariation = FontVariation.new()
	letters.base_font = Pixel.FONT
	letters.fallbacks = [PLAIN]
	made.default_font = letters
	made.default_font_size = FONT_SIZE
	var panel: StyleBoxTexture = StyleBoxTexture.new()
	panel.texture = PANEL
	panel.set_texture_margin_all(CORNER)
	panel.set_content_margin_all(ROOM)
	made.set_stylebox(&"panel", &"PanelContainer", panel)
	made.set_stylebox(&"panel", &"PopupMenu", _plate(SOOT, 8.0))
	made.set_stylebox(&"hover", &"PopupMenu", _stroke())
	for colour: Array in [[&"font_color", INK], [&"font_hover_color", INK], [&"font_disabled_color", OFF]]:
		made.set_color(colour[0] as StringName, &"PopupMenu", colour[1] as Color)
	_dress_buttons(made)
	_dress_words(made)
	_dress_bars(made)
	return made


static func _dress_buttons(made: Theme) -> void:
	# OptionButton takes none of Button's looks by itself.
	for kind: StringName in [&"Button", &"OptionButton"] as Array[StringName]:
		made.set_stylebox(&"normal", kind, _plate(PLATE))
		made.set_stylebox(&"hover", kind, _plate(HOVER))
		made.set_stylebox(&"disabled", kind, _plate(SOOT))
		made.set_stylebox(&"pressed", kind, _plate(HOVER))
		made.set_stylebox(&"hover_pressed", kind, _plate(HOVER))
		# Drawn over the others, under the words.
		made.set_stylebox(&"focus", kind, _stroke())
		for colour: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"] as Array[StringName]:
			made.set_color(colour, kind, INK)
		made.set_color(&"font_disabled_color", kind, OFF)


static func _dress_words(made: Theme) -> void:
	made.set_color(&"font_color", &"Label", INK)
	made.set_color(&"default_color", &"RichTextLabel", INK)
	made.set_type_variation(TITLE_LABEL, &"Label")
	made.set_font_size(&"font_size", TITLE_LABEL, TITLE_SIZE)
	made.set_color(&"font_color", TITLE_LABEL, TITLE)
	made.set_type_variation(QUIET_LABEL, &"Label")
	made.set_color(&"font_color", QUIET_LABEL, QUIET)


static func _dress_bars(made: Theme) -> void:
	made.set_stylebox(&"slider", &"HSlider", _bar(Color(0.20, 0.15, 0.15), 3.0))
	made.set_stylebox(&"grabber_area", &"HSlider", _bar(Color(0.50, 0.09, 0.08), 3.0))
	made.set_stylebox(&"grabber_area_highlight", &"HSlider", _bar(Color(0.72, 0.15, 0.12), 3.0))
	for icon: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"] as Array[StringName]:
		made.set_icon(icon, &"HSlider", GRIP)
	made.set_stylebox(&"scroll", &"VScrollBar", _bar(Color(0.10, 0.07, 0.07), 4.0))
	made.set_stylebox(&"grabber", &"VScrollBar", _bar(Color(0.42, 0.10, 0.09), 4.0))
	made.set_stylebox(&"grabber_highlight", &"VScrollBar", _bar(Color(0.60, 0.15, 0.13), 4.0))
	made.set_stylebox(&"grabber_pressed", &"VScrollBar", _bar(Color(0.72, 0.18, 0.15), 4.0))


static func _plate(colour: Color, room: float = 4.0) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = colour
	made.border_color = RIM
	made.border_width_bottom = 2
	made.content_margin_left = 12.0
	made.content_margin_right = 12.0
	made.content_margin_top = room + 2.0
	made.content_margin_bottom = room
	return made


static func _stroke() -> StyleBoxTexture:
	var made: StyleBoxTexture = StyleBoxTexture.new()
	made.texture = STROKE
	return made


## A bar as thick as twice this.
static func _bar(colour: Color, half: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = colour
	made.content_margin_top = half
	made.content_margin_bottom = half
	made.content_margin_left = half
	made.content_margin_right = half
	return made
