class_name HoldRing
extends Control
## The ring in the middle of the picture while something is held for: how far it has come. Loud work, that a hunter can
## hear, has small waves beside the ring.

const RADIUS: float = 20.0
const WIDTH: float = 3.5
const PAPER: Color = Color(0.93, 0.89, 0.78, 0.95)
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.5)
const LOUD: Color = Color(0.92, 0.5, 0.3, 0.95)
const WAVES: int = 3
const WAVE_STEP: float = 6.0
const WAVE_HALF: float = 0.55
const POINTS: int = 40

## How far (0 to 1).
var value: float = 0.0:
	set(share):
		value = share
		queue_redraw()
## Somebody may hear it.
var is_loud: bool = false:
	set(on):
		is_loud = on
		queue_redraw()

var _clock: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_loud:
		return
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size / 2.0
	draw_arc(middle, RADIUS, 0.0, TAU, POINTS, SHADE, WIDTH + 2.0, true)
	draw_arc(middle, RADIUS, -PI / 2.0, -PI / 2.0 + TAU * clampf(value, 0.0, 1.0), POINTS, PAPER, WIDTH, true)
	if not is_loud:
		return
	for index: int in WAVES:
		var colour: Color = LOUD
		colour.a *= 0.35 + 0.65 * maxf(sin(_clock * 6.0 - index * 1.1), 0.0)
		var radius: float = RADIUS + WAVE_STEP * (index + 1.3)
		draw_arc(middle, radius, -WAVE_HALF, WAVE_HALF, 10, colour, 2.0, true)
		draw_arc(middle, radius, PI - WAVE_HALF, PI + WAVE_HALF, 10, colour, 2.0, true)
