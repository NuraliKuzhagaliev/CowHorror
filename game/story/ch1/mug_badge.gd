class_name MugBadge
extends CanvasLayer
## Arman's mug in the lower left corner while the player on this machine has it: from the saddle one does not see one's own
## handlebar. It is drawn into the small picture of the world and swings as the real one does.

## In a picture 360 high; the player may have set a coarser one.
const AT: Vector2 = Vector2(48.0, 284.0)
const HEIGHT: float = 360.0
const STRING: float = 9.0
const BODY: Vector2 = Vector2(20.0, 21.0)
const EAR: float = 6.0
## How far it leans for each radian of the real one's swing, and how big it jumps when it is hung.
const LEAN: float = 0.8
const SIZE: float = 1.6
const POP: float = 2.6
const POP_SECONDS: float = 0.35

var _drawn: Node2D
var _pop: float = 0.0


func _ready() -> void:
	layer = 1
	visible = false
	_drawn = Node2D.new()
	_drawn.draw.connect(_draw_it)
	add_child(_drawn)


## Each frame: whether it is ours, and how the real one swings (radians).
func show_it(is_mine: bool, swing: float, delta: float) -> void:
	if is_mine and not visible:
		_pop = 1.0
	visible = is_mine
	if not visible:
		return
	_pop = maxf(_pop - delta / POP_SECONDS, 0.0)
	_drawn.rotation = swing * LEAN
	var share: float = get_viewport().get_visible_rect().size.y / HEIGHT
	_drawn.position = AT * share
	_drawn.scale = Vector2.ONE * lerpf(SIZE, POP, _pop * _pop) * share


## It hangs by its ear, as the mesh does, only upright: at this size a mug lying on its side is a white patch.
func _draw_it() -> void:
	var body: Rect2 = Rect2(Vector2(-BODY.x * 0.5, STRING), BODY)
	_drawn.draw_line(Vector2.ZERO, Vector2(0.0, STRING), MugLook.CORD, 1.0)
	_drawn.draw_rect(body.grow(1.0), Color(0.03, 0.03, 0.05))
	_drawn.draw_rect(body, MugLook.ENAMEL)
	_drawn.draw_rect(Rect2(body.position + Vector2(BODY.x * 0.72, 3.0), Vector2(BODY.x * 0.28, BODY.y - 3.0)), MugLook.ENAMEL.darkened(0.28))
	_drawn.draw_rect(Rect2(body.position + Vector2(4.0, 11.0), Vector2(3.0, 4.0)), MugLook.RUST)
	_drawn.draw_rect(Rect2(body.position - Vector2(1.0, 0.0), Vector2(BODY.x + 2.0, 3.0)), MugLook.RIM)
	_drawn.draw_arc(Vector2(body.end.x, body.get_center().y), EAR, -PI * 0.5, PI * 0.5, 8, MugLook.RIM, 2.0)
