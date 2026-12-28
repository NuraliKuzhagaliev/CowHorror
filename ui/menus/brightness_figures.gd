class_name BrightnessFigures
extends Control
## The three who stand in the dark of BrightnessScreen, drawn small. The shades are those of the game's own picture before
## its last step, so they are as hard to see here as things are there.

## How bright each is (of 255): plain, hardly there, not to be seen.
const SHADES: Array[int] = [30, 14, 6]
## Where each stands: across (from the middle, in heights of the picture), its feet (a share of the height) and how tall.
const PLACES: Array[Vector3] = [Vector3(-0.42, 0.56, 0.25), Vector3(-0.04, 0.61, 0.37), Vector3(0.42, 0.71, 0.60)]
## One side of a body one metre tall, from the neck down round to the middle; the other side is its mirror.
const SIDE: Array[Vector2] = [
	Vector2(0.026, -0.87), Vector2(0.035, -0.835), Vector2(0.115, -0.80), Vector2(0.135, -0.70), Vector2(0.15, -0.55),
	Vector2(0.148, -0.40), Vector2(0.118, -0.39), Vector2(0.108, -0.55), Vector2(0.09, -0.68), Vector2(0.082, -0.48),
	Vector2(0.085, -0.25), Vector2(0.082, -0.02), Vector2(0.10, 0.0), Vector2(0.03, 0.0), Vector2(0.028, -0.25), Vector2(0.0, -0.43),
]
const HEAD: Vector2 = Vector2(0.052, 0.07)
const HEAD_AT: float = -0.925
const HEAD_CORNERS: int = 9
## The near one holds its head to one side, and it breathes: its shoulders rise by one pixel for so long (seconds).
const TILT: float = 0.32
const BREATH: float = 1.7

var _from: int = 0
var _time: float = 0.0
var _is_up: bool = false


## Only the last so many of the three are left.
func show_last(count: int) -> void:
	_from = SHADES.size() - count
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var up: bool = fmod(_time, BREATH * 2.0) > BREATH
	if up != _is_up:
		_is_up = up
		queue_redraw()


func _draw() -> void:
	# The dark itself: what lies behind a small picture without a world is grey.
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	for index: int in range(_from, SHADES.size()):
		_figure(index)


func _figure(index: int) -> void:
	var place: Vector3 = PLACES[index]
	var tall: float = place.z * size.y
	var is_near: bool = index == SHADES.size() - 1
	var feet: Vector2 = Vector2(size.x * 0.5 + place.x * size.y, place.y * size.y).round()
	var rise: Vector2 = Vector2(0.0, -1.0) if is_near and _is_up else Vector2.ZERO
	var shade: Color = Color8(SHADES[index], SHADES[index], SHADES[index])
	var body: PackedVector2Array = []
	for point: Vector2 in SIDE:
		body.append(feet + point * tall + (rise if point.y < -0.5 else Vector2.ZERO))
	for at: int in range(SIDE.size() - 2, -1, -1):
		var point: Vector2 = SIDE[at]
		body.append(feet + Vector2(-point.x, point.y) * tall + (rise if point.y < -0.5 else Vector2.ZERO))
	draw_colored_polygon(body, shade)
	var head: PackedVector2Array = []
	var tilt: float = TILT if is_near else 0.0
	var neck: Vector2 = Vector2(0.0, -0.855)
	for corner: int in HEAD_CORNERS:
		var round_it: Vector2 = Vector2.from_angle(TAU * corner / HEAD_CORNERS) * HEAD + Vector2(0.0, HEAD_AT)
		head.append(feet + (neck + (round_it - neck).rotated(tilt)) * tall + rise)
	draw_colored_polygon(head, shade)
