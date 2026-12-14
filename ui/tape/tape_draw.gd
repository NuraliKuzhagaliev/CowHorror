class_name TapeDraw
extends RefCounted
## Small drawing helpers shared by the tape screens (viewfinder, gallery, playback, upload): text, stars, static.

const INK: Color = Color(0.92, 0.95, 0.9)
const DIM: Color = Color(0.92, 0.95, 0.9, 0.55)
const REC_RED: Color = Color(0.95, 0.12, 0.1)
const LOCK_GREEN: Color = Color(0.45, 1.0, 0.5)
const AMBER: Color = Color(1.0, 0.78, 0.25)


static func text(canvas: CanvasItem, at: Vector2, content: String, size: int, colour: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	# `width` is the box the alignment works in: the point given is its middle (centre) or its right edge.
	if width > 0.0 and align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width / 2.0
	elif width > 0.0 and align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	canvas.draw_string_outline(font, at, content, align as HorizontalAlignment, width, size, maxi(size / 6, 2), Color(0, 0, 0, 0.8))
	canvas.draw_string(font, at, content, align as HorizontalAlignment, width, size, colour)


## A five-pointed star, filled or only its outline.
static func star(canvas: CanvasItem, centre: Vector2, radius: float, colour: Color, filled: bool) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in 10:
		var r: float = radius if index % 2 == 0 else radius * 0.42
		var angle: float = -PI / 2.0 + index * PI / 5.0
		points.append(centre + Vector2(cos(angle), sin(angle)) * r)
	if filled:
		canvas.draw_colored_polygon(points, colour)
	else:
		points.append(points[0])
		canvas.draw_polyline(points, colour, 1.5)


## Grey static: random light and dark blocks over `rect`.
static func static_noise(canvas: CanvasItem, rect: Rect2, rng: RandomNumberGenerator, block: float = 6.0, strength: float = 0.5) -> void:
	canvas.draw_rect(rect, Color(0.08, 0.08, 0.09), true)
	var columns: int = int(rect.size.x / block)
	var rows: int = int(rect.size.y / block)
	for row: int in rows:
		for column: int in columns:
			var value: float = rng.randf()
			canvas.draw_rect(Rect2(rect.position + Vector2(column, row) * block, Vector2(block, block)), Color(value, value, value, strength), true)


## The largest 4:3 rectangle centred in `area`.
static func frame_43(area: Vector2) -> Rect2:
	var width: float = minf(area.x, area.y * 4.0 / 3.0)
	var height: float = width * 0.75
	return Rect2((area - Vector2(width, height)) / 2.0, Vector2(width, height))


## "m:ss" of a number of seconds.
static func clock(seconds: float) -> String:
	var whole: int = maxi(int(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]
