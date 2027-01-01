class_name CameraRow
extends Button
## A line on the flip screen that can be pressed: an arrow and a stroke of blood while the keys are on it, and a word at its end.

const HEIGHT: float = 34.0
const TEXT_AT: float = 24.0
const SCALE: int = 2

## What stands at the right end.
var side: String = "":
	set(value):
		if side != value:
			side = value
			queue_redraw()
var side_colour: Color = CameraPanel.QUIET:
	set(value):
		side_colour = value
		queue_redraw()
## A stripe before the text, in the colour of a bike; transparent: none.
var mark: Color = Color.TRANSPARENT:
	set(value):
		mark = value
		queue_redraw()


static func create(key: String, action: Callable) -> CameraRow:
	var made: CameraRow = CameraRow.new()
	made.text = key
	made.pressed.connect(action)
	return made


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	clip_text = true
	# One bar on the screen, whichever moves it: the keys, the pad or the mouse.
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus())
	# A line that cannot be pressed now is still read when the keys are on it.
	focus_entered.connect(add_theme_color_override.bind(&"font_disabled_color", CameraPanel.QUIET_CHOSEN))
	focus_exited.connect(remove_theme_color_override.bind(&"font_disabled_color"))


func _draw() -> void:
	var top: float = roundf((size.y - Pixel.SIZE * SCALE) * 0.5) + 1.0
	if has_focus():
		Pixel.text(self, Vector2(6.0, top), Pixel.RIGHT, TapeDraw.AMBER, SCALE)
	if mark.a > 0.0:
		draw_rect(Rect2(0.0, 6.0, 4.0, size.y - 12.0), mark, true)
	if side != "":
		Pixel.to_the_right(self, Vector2(size.x - 8.0, top), side, CameraPanel.QUIET_CHOSEN if has_focus() and side_colour == CameraPanel.QUIET else side_colour, SCALE)
