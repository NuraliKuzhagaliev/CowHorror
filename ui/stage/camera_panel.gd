class_name CameraPanel
extends Control
## The menu of Arman's camcorder on its flip screen (`MenuStage.GLASS`): a bar with a title and pages of lines (`CameraRow`).
## The same screen, letters and colours as his files have in the game (`CameraMenu`), only that every line is a real button.

## As large as the glass is in the picture.
const SIZE: Vector2 = MenuStage.GLASS.size * MenuStage.PIXEL
const BAR_HEIGHT: float = 32.0
const FONT_SIZE: int = 16
## Less important words; still easy to read on the glass.
const QUIET: Color = Color(0.62, 0.68, 0.72)
const OFF: Color = Color(0.52, 0.56, 0.62)
## Under the chosen line: a shade darker than on his files, so that amber words stand out on it too.
const CHOSEN: Color = Color(0.17, 0.30, 0.58)
## Words on that bar that are quiet elsewhere.
const QUIET_CHOSEN: Color = Color(0.86, 0.89, 0.92)
const FIELD: Color = Color(0.07, 0.10, 0.18)
const CRACK: String = "res://assets/menu/crack.png"
const CRACK_LIGHT: float = 0.30

var title: Label
var corner: Label
var page: String = ""

var _pages: Dictionary[String, Control] = {}
## Which line had the keys when a page was left.
var _left_at: Dictionary[String, Control] = {}


static func create(stage: MenuStage) -> CameraPanel:
	var made: CameraPanel = CameraPanel.new()
	made.name = "Camera"
	stage.add_child(made)
	stage.laid_out.connect(made._follow.bind(stage))
	made._follow(stage)
	if MenuPlace.is_cracked(stage.place):
		made._crack()
	return made


## Words of the camera anywhere else on the picture: on a dark strip, whatever is behind.
static func make_strip(colour: Color) -> Label:
	var made: Label = Label.new()
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.add_theme_font_override(&"font", Pixel.FONT)
	made.add_theme_font_size_override(&"font_size", FONT_SIZE)
	made.add_theme_color_override(&"font_color", colour)
	var dark: StyleBoxFlat = _box(Color(0.02, 0.02, 0.035, 0.86))
	dark.content_margin_left = 8.0
	dark.content_margin_right = 8.0
	dark.content_margin_top = 5.0
	dark.content_margin_bottom = 3.0
	made.add_theme_stylebox_override(&"normal", dark)
	return made


func _init() -> void:
	size = SIZE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = _theme()
	var glass: ColorRect = ColorRect.new()
	glass.color = CameraMenu.GLASS
	glass.size = SIZE
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glass)
	var bar: ColorRect = ColorRect.new()
	bar.color = CameraMenu.BAR
	bar.size = Vector2(SIZE.x, BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	title = _word(TapeDraw.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	corner = _word(TapeDraw.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	corner.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _word(colour: Color, side: HorizontalAlignment) -> Label:
	var made: Label = Label.new()
	made.position = Vector2(12.0, 0.0)
	made.size = Vector2(SIZE.x - 24.0, BAR_HEIGHT)
	made.horizontal_alignment = side
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.add_theme_color_override(&"font_color", colour)
	add_child(made)
	return made


## A line that is only read.
static func make_note(key: String = "") -> Label:
	var made: Label = Label.new()
	made.text = key
	made.theme_type_variation = &"QuietLabel"
	return made


## A page of lines; `head` is the key of its title.
func add_page(called: String, head: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = called
	scroll.position = Vector2(4.0, BAR_HEIGHT + 2.0)
	scroll.size = Vector2(SIZE.x - 8.0, SIZE.y - BAR_HEIGHT - 4.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.set_meta(&"head", head)
	scroll.visible = false
	add_child(scroll)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override(&"separation", 0)
	scroll.add_child(lines)
	_pages[called] = scroll
	return lines


## A page that is about something else every time it is turned to; `head` is the key of its title.
func retitle(called: String, head: String) -> void:
	_pages[called].set_meta(&"head", head)
	if page == called:
		title.text = head


## Turns to a page. The keys go to the line that had them there last, or to the first that can be pressed.
func turn_to(called: String) -> void:
	var held: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if _pages.has(page) and held != null and _pages[page].is_ancestor_of(held):
		_left_at[page] = held
	for other: String in _pages:
		_pages[other].visible = other == called
	page = called
	title.text = String(_pages[called].get_meta(&"head"))
	take_the_keys()


func take_the_keys() -> void:
	if not is_visible_in_tree() or not _pages.has(page):
		return
	var line: Control = _left_at.get(page) if is_instance_valid(_left_at.get(page)) else null
	if line == null or not _can_hold(line):
		line = first_line(_pages[page])
	if line != null:
		line.grab_focus()


## The first thing in there that the keys can be on.
static func first_line(root: Node) -> Control:
	for node: Node in root.find_children("*", "Control", true, false):
		if _can_hold(node as Control):
			return node as Control
	return null


static func _can_hold(control: Control) -> bool:
	var button: BaseButton = control as BaseButton
	return control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree() and (button == null or not button.disabled)


func _follow(stage: MenuStage) -> void:
	position = stage.on_screen(MenuStage.GLASS).position


func _crack() -> void:
	var lines: TextureRect = TextureRect.new()
	lines.texture = load(CRACK) as Texture2D
	lines.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lines.size = SIZE
	lines.modulate.a = CRACK_LIGHT
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)


func _theme() -> Theme:
	var made: Theme = Theme.new()
	made.default_font = Pixel.FONT
	made.default_font_size = FONT_SIZE
	var plain: StyleBoxFlat = _box(Color(CameraMenu.GLASS, 0.0))
	for style: StringName in [&"normal", &"disabled", &"hover"] as Array[StringName]:
		made.set_stylebox(style, &"Button", plain)
	made.set_stylebox(&"pressed", &"Button", _box(CHOSEN.lightened(0.15)))
	made.set_stylebox(&"focus", &"Button", _box(CHOSEN))
	for colour: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"] as Array[StringName]:
		made.set_color(colour, &"Button", TapeDraw.INK)
	made.set_color(&"font_disabled_color", &"Button", OFF)
	made.set_color(&"font_color", &"Label", TapeDraw.INK)
	# Words that are no line of their own stand where the lines begin.
	made.set_stylebox(&"normal", &"QuietLabel", plain)
	made.set_type_variation(&"QuietLabel", &"Label")
	made.set_color(&"font_color", &"QuietLabel", QUIET)
	var field: StyleBoxFlat = _box(FIELD)
	field.border_color = QUIET
	field.set_border_width_all(2)
	var held: StyleBoxFlat = field.duplicate() as StyleBoxFlat
	held.border_color = TapeDraw.AMBER
	made.set_stylebox(&"normal", &"LineEdit", field)
	made.set_stylebox(&"focus", &"LineEdit", held)
	made.set_color(&"font_color", &"LineEdit", TapeDraw.INK)
	made.set_color(&"font_placeholder_color", &"LineEdit", QUIET)
	made.set_color(&"caret_color", &"LineEdit", TapeDraw.AMBER)
	made.set_color(&"selection_color", &"LineEdit", CHOSEN)
	return made


static func _box(colour: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = colour
	made.content_margin_left = CameraRow.TEXT_AT
	made.content_margin_right = 8.0
	made.content_margin_top = 4.0
	made.content_margin_bottom = 2.0
	return made
