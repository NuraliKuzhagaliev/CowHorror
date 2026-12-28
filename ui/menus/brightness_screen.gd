class_name BrightnessScreen
extends CanvasLayer
## The very first picture of the game: black, and three figures standing in it. One is plain, one hardly there, and the
## third should not be seen at all: whoever turns the slider too far finds out how near it stands. One line of text and one
## slider; what is chosen is seen at once, because the figures go through the same last step of the picture as the game.
## Shown once before the first menu (Main), later from the settings. Each player sets their own screen.

signal closed

const POST: Shader = preload("res://assets/shaders/psx_post.gdshader")
const TEXT: String = "BRIGHT_TITLE"
const BUTTON_FIRST: String = "BRIGHT_OK"
const BUTTON_AGAIN: String = "UI_BACK"
## Over every other screen.
const LAYER: int = 90
const STEP: float = 0.05
const SLIDER_WIDTH: float = 420.0
const BOTTOM_MARGIN: int = 36
## The words are dim, so that they do not spoil the eyes for the dark, and still read well on black.
const WORDS: Color = Color(0.62, 0.62, 0.6)
const FONT_SIZE: int = 21
## One figure after the other is gone when the button is pressed (seconds each); the near one is the last.
const GOES_OUT: float = 0.14

var _figures: BrightnessFigures
var _slider: HSlider
var _button: Button
var _is_first: bool = true
var _was: float = 1.0
var _is_closing: bool = false
## What had the keys before, and the menu this was opened from.
var _focus_before: Control
var _behind: Control


## `behind` is the menu it was opened from: it closes with it. Without one it is the first start.
static func open(parent: Node, behind: Control = null) -> BrightnessScreen:
	var screen: BrightnessScreen = BrightnessScreen.new()
	screen.name = "BrightnessScreen"
	screen._behind = behind
	screen._is_first = behind == null
	parent.add_child(screen)
	return screen


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was = Settings.brightness
	_focus_before = get_viewport().gui_get_focus_owner()
	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	add_child(_picture())
	add_child(_controls())
	_slider.grab_focus()


## The chain of core/main.gd: few pixels, twice as large, and the last step of the look over them.
func _picture() -> SubViewportContainer:
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.stretch = true
	screen.stretch_shrink = Settings.render_shrink()
	var post: ShaderMaterial = ShaderMaterial.new()
	post.shader = POST
	screen.material = post
	var world: SubViewport = SubViewport.new()
	world.disable_3d = true
	world.gui_disable_input = true
	screen.add_child(world)
	_figures = BrightnessFigures.new()
	_figures.set_anchors_preset(Control.PRESET_FULL_RECT)
	world.add_child(_figures)
	return screen


func _controls() -> Control:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_bottom", BOTTOM_MARGIN)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 16)
	margin.add_child(box)
	var line: Label = Label.new()
	line.text = TEXT
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override(&"font_size", FONT_SIZE)
	line.add_theme_color_override(&"font_color", WORDS)
	box.add_child(line)
	_slider = HSlider.new()
	_slider.min_value = Settings.BRIGHTNESS.x
	_slider.max_value = Settings.BRIGHTNESS.y
	_slider.step = STEP
	_slider.value = Settings.brightness
	_slider.custom_minimum_size = Vector2(SLIDER_WIDTH, 28.0)
	_slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_slider.modulate = Color(WORDS, 0.85)
	_slider.value_changed.connect(Settings.set_brightness)
	box.add_child(_slider)
	_button = Button.new()
	_button.text = BUTTON_FIRST if _is_first else BUTTON_AGAIN
	_button.custom_minimum_size = Vector2(220.0, 44.0)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.add_theme_color_override(&"font_color", WORDS)
	_button.pressed.connect(accept)
	box.add_child(_button)
	_keep_the_keys.call_deferred()
	return margin


## The arrows and Tab go between these two and never to the menu behind.
func _keep_the_keys() -> void:
	for pair: Array[Control] in [[_slider, _button] as Array[Control], [_button, _slider] as Array[Control]] as Array[Array]:
		var other: NodePath = pair[0].get_path_to(pair[1])
		pair[0].focus_neighbor_top = other
		pair[0].focus_neighbor_bottom = other
		pair[0].focus_next = other
		pair[0].focus_previous = other
	_button.focus_neighbor_left = ^"."
	_button.focus_neighbor_right = ^"."


## The menu behind has gone (a cut, a reload): so does this.
func _process(_delta: float) -> void:
	if _behind != null and (not is_instance_valid(_behind) or not _behind.is_visible_in_tree()):
		_finish()


## One key is enough: Esc leaves the brightness as it was, Enter keeps what is set.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		accept()


## As it was before; it does not ask again.
func skip() -> void:
	if _is_closing:
		return
	Settings.set_brightness(_was)
	_finish()


func accept() -> void:
	if _is_closing:
		return
	_is_closing = true
	_remember()
	if _is_first:
		for left: int in [2, 1] as Array[int]:
			_figures.show_last(left)
			await get_tree().create_timer(GOES_OUT).timeout
			if not is_inside_tree():
				return
	_finish()


func _remember() -> void:
	Settings.brightness_seen = true
	Settings.save()


func _finish() -> void:
	_is_closing = true
	set_process(false)
	_remember()
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	closed.emit()
	queue_free()
