class_name CameraPanel
extends Control
## The menu of Arman's camcorder on its flip screen (`MenuStage.GLASS`): a bar with a title and pages of lines (`CameraRow`).
## The same screen and letters as his files have in the game (`CameraMenu`), only that every line is a real button, and that
## the camcorder is ill: blood under the words, snow on the tape, red where it was blue.

## As large as the glass is in the picture.
const SIZE: Vector2 = MenuStage.GLASS.size * MenuStage.PIXEL
const BAR_HEIGHT: float = 32.0
const FONT_SIZE: int = 16
## Less important words; still easy to read on the glass.
const QUIET: Color = Color(0.62, 0.68, 0.72)
const OFF: Color = Color(0.54, 0.58, 0.64)
const GLASS: Color = Color(0.025, 0.02, 0.026)
const BAR: Color = Color(0.13, 0.03, 0.035)
## Under the chosen line: a stroke of blood, nowhere lighter than this, so that amber words stand out on it too.
const CHOSEN: Color = Color(0.42, 0.06, 0.06)
## Words on that bar that are quiet elsewhere.
const QUIET_CHOSEN: Color = Color(0.86, 0.89, 0.92)
const FIELD: Color = Color(0.09, 0.045, 0.05)
const CRACK: String = "res://assets/menu/crack.png"
const CRACK_LIGHT: float = 0.19
const STROKE: String = "res://assets/menu/stroke.png"
const ILL: Shader = preload("res://assets/shaders/ill_glass.gdshader")
## The stripes of a tear in the tape: how many, how high, and how dark.
const TEARS: int = 5
const TEAR_HIGH: Vector2 = Vector2(4.0, 22.0)
const TEAR: Color = Color(0.52, 0.46, 0.45)
## The date the tape has stopped at; it blinks (seconds seen, seconds gone).
const DATE: String = "18.08.2006"
const DATE_BLINKS: Vector2 = Vector2(1.6, 0.6)

var title: Label
var corner: Label
var page: String = ""

var _pages: Dictionary[String, Control] = {}
## Which line had the keys when a page was left.
var _left_at: Dictionary[String, Control] = {}
var _ill: ShaderMaterial
var _tear: Control
var _blink: Tween


static func create(stage: MenuStage) -> CameraPanel:
	var made: CameraPanel = CameraPanel.new()
	made.name = "Camera"
	stage.add_child(made)
	stage.laid_out.connect(made._follow.bind(stage))
	made._follow(stage)
	made._stain(MenuPlace.glass(stage.place))
	stage.moved_on.connect(func(moment: int) -> void: made._ill.set_shader_parameter(&"moment", float(moment)))
	stage.tape_tore.connect(made.tear)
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
	glass.color = GLASS
	_ill = ShaderMaterial.new()
	_ill.shader = ILL
	_ill.set_shader_parameter(&"glass", GLASS)
	glass.material = _ill
	glass.size = SIZE
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glass)
	var bar: ColorRect = ColorRect.new()
	bar.color = BAR
	bar.size = Vector2(SIZE.x, BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	title = _word(TapeDraw.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	corner = _word(TapeDraw.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	corner.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tear = Control.new()
	_tear.size = SIZE
	_tear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tear.visible = false
	_tear.z_index = 1
	_tear.draw.connect(_draw_tear)
	add_child(_tear)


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
	_lay_on_glass(load(CRACK) as Texture2D).modulate.a = CRACK_LIGHT


## It lies on the glass, but every word shines through it.
func _stain(blood: Texture2D) -> void:
	_lay_on_glass(blood)


func _lay_on_glass(picture: Texture2D) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = picture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.size = SIZE
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	# Over the glass and its bar, under every word.
	move_child(made, title.get_index())
	return made


## The date of the night the tape stopped, in the corner of the bar.
func show_the_date() -> void:
	corner.text = DATE
	_blink = create_tween().set_loops()
	_blink.tween_callback(func() -> void: corner.modulate.a = 1.0)
	_blink.tween_interval(DATE_BLINKS.x)
	_blink.tween_callback(func() -> void: corner.modulate.a = 1.0 if Settings.soft_scares() else 0.0)
	_blink.tween_interval(DATE_BLINKS.y)


## The tape tears: stripes without a picture, for so long (seconds).
func tear(seconds: float) -> void:
	_tear.visible = true
	_tear.queue_redraw()
	create_tween().tween_callback(func() -> void: _tear.visible = false).set_delay(seconds)


func _draw_tear() -> void:
	for stripe: int in TEARS:
		var high: float = snappedf(randf_range(TEAR_HIGH.x, TEAR_HIGH.y), MenuStage.PIXEL)
		var top: float = snappedf(randf_range(0.0, SIZE.y - high), MenuStage.PIXEL)
		_tear.draw_rect(Rect2(0.0, top, SIZE.x, high), Color(0.03, 0.028, 0.03))
		for speck: int in int(high * 5.0):
			var at: Vector2 = Vector2(randf() * SIZE.x, top + randf() * (high - MenuStage.PIXEL)).snappedf(MenuStage.PIXEL)
			_tear.draw_rect(Rect2(at, Vector2(randf_range(2.0, 18.0), MenuStage.PIXEL)), Color(TEAR, randf_range(0.3, 1.0)))


func _theme() -> Theme:
	var made: Theme = Theme.new()
	made.default_font = Pixel.FONT
	made.default_font_size = FONT_SIZE
	var plain: StyleBoxFlat = _box(Color(GLASS, 0.0))
	for style: StringName in [&"normal", &"disabled", &"hover"] as Array[StringName]:
		made.set_stylebox(style, &"Button", plain)
	made.set_stylebox(&"pressed", &"Button", _stroke(Color(1.0, 0.72, 0.66)))
	made.set_stylebox(&"focus", &"Button", _stroke(Color.WHITE))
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


## A finger has drawn it along the line.
static func _stroke(tint: Color) -> StyleBoxTexture:
	var made: StyleBoxTexture = StyleBoxTexture.new()
	made.texture = load(STROKE) as Texture2D
	made.modulate_color = tint
	_keep_room(made)
	return made


static func _box(colour: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = colour
	_keep_room(made)
	return made


static func _keep_room(made: StyleBox) -> void:
	made.content_margin_left = CameraRow.TEXT_AT
	made.content_margin_right = 8.0
	made.content_margin_top = 4.0
	made.content_margin_bottom = 2.0
