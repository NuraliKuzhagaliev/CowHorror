class_name PhoneCursor
extends Control
## The big pixel cursor over the phone when it is used with the mouse: a white arrow with a pink and blue shadow, a hand over
## a key, with a spark beside it. The system's own cursor is never shown; this one is moved by `PhoneScreen`.

const ARROW: PackedStringArray = [
	"#...........", "##..........", "#o#.........", "#oo#........", "#ooo#.......", "#oooo#......", "#ooooo#.....", "#oooooo#....",
	"#ooooooo#...", "#oooooooo#..", "#ooooo#####.", "#oo#oo#.....", "#o#.#oo#....", "##..#oo#....", "#....#oo#...", ".....#oo#...", "......##....",
]
const HAND: PackedStringArray = [
	"....##.......", "...#oo#......", "...#oo#......", "...#oo#......", "...#oo###....", "...#oo#oo##..", ".###oo#oo#o#.", "#oo#oooooooo#",
	"#ooooooooooo#", ".#oooooooooo#", "..#ooooooooo#", "..#oooooooo#.", "...#ooooooo#.", "....#ooooo#..", "....#######..",
]
## The tip of the finger in the hand's picture.
const FINGER: Vector2 = Vector2(4.5, 0.0)
const SHADOW_HIGH: Color = Color("ff4ab8")
const SHADOW_LOW: Color = Color("3ad8ff")
const SHADE: Color = Color("cfe4ff")
const SPARK: Color = Color("fff27a")
## One pixel of the cursor for so many pixels of the window's height.
const PIXEL_OF: float = 270.0

## Over a key, and with the button down.
var is_over: bool = false
var is_down: bool = false


func _init() -> void:
	name = "Cursor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `at`: where it points (pixels of the window).
func show_at(at: Vector2, over: bool, down: bool) -> void:
	visible = true
	position = at
	is_over = over
	is_down = down
	queue_redraw()


func _draw() -> void:
	var pixel: float = maxf(roundf(get_tree().root.get_visible_rect().size.y / PIXEL_OF), 2.0)
	var art: PackedStringArray = HAND if is_over else ARROW
	var from: Vector2 = -(FINGER if is_over else Vector2.ZERO) * pixel + (Vector2.ONE * pixel if is_down else Vector2.ZERO)
	if not is_down:
		_stamp(art, from + Vector2.ONE * pixel * 2.0, pixel, true)
	_stamp(art, from, pixel, false)
	if is_over:
		_spark(from + Vector2(art[0].length() + 1.0, -2.0) * pixel, pixel)


func _stamp(art: PackedStringArray, from: Vector2, pixel: float, is_shadow: bool) -> void:
	for y: int in art.size():
		for x: int in art[y].length():
			var sign: String = art[y][x]
			if sign == ".":
				continue
			var ink: Color = Color.BLACK if sign == "#" else (Color.WHITE if x + y < art.size() else SHADE)
			if is_shadow:
				ink = SHADOW_HIGH if y < art.size() / 2 else SHADOW_LOW
			draw_rect(Rect2(from + Vector2(x, y) * pixel, Vector2.ONE * pixel), ink)


func _spark(at: Vector2, pixel: float) -> void:
	var far: float = 1.0 + float(int(Time.get_ticks_msec() / 160.0) % 2)
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_rect(Rect2(at + way * pixel * far, Vector2.ONE * pixel), SPARK)
	draw_rect(Rect2(at, Vector2.ONE * pixel), Color.WHITE)
