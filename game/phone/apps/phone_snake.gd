class_name PhoneSnake
extends PhoneApp
## Snake: a field of 30 x 32 cells. Every seventh meal brings a star for a moment.

const FIELD: Vector2i = Vector2i(30, 32)
const CELL: float = 4.0
const AT: Vector2 = Vector2(4.0, 16.0)
const FIRST_STEP: float = 0.17
const LAST_STEP: float = 0.075
const FASTER: float = 0.0022
const STAR_EVERY: int = 7
const STAR_SECONDS: float = 6.0
const STAR_POINTS: int = 5
const FLASH_SECONDS: float = 1.2
const NOWHERE: Vector2i = Vector2i(-1, -1)
const GRASS: Color = Color("9ec46a")
const DARK: Color = Color("16280a")
const WAYS: Dictionary[StringName, Vector2i] = {
	&"up": Vector2i.UP, &"2": Vector2i.UP, &"down": Vector2i.DOWN, &"8": Vector2i.DOWN,
	&"left": Vector2i.LEFT, &"4": Vector2i.LEFT, &"right": Vector2i.RIGHT, &"6": Vector2i.RIGHT,
}

var body: Array[Vector2i] = []
var way: Vector2i = Vector2i.RIGHT
var food: Vector2i = Vector2i.ZERO
var star: Vector2i = NOWHERE
var score: int = 0
var is_dead: bool = false
var is_paused: bool = true

## The turns asked for since the last step: two quick ones are both taken.
var _turns: Array[Vector2i] = []
var _star_left: float = 0.0
var _clock: float = 0.0
var _flash: float = 0.0
var _is_best: bool = false


func _init() -> void:
	_start()


func _start() -> void:
	body = [Vector2i(8, 16), Vector2i(7, 16), Vector2i(6, 16), Vector2i(5, 16)]
	way = Vector2i.RIGHT
	food = Vector2i(20, 16)
	star = NOWHERE
	score = 0
	is_dead = false
	is_paused = true
	_turns = []
	_is_best = false


func key(name: StringName) -> void:
	if name == &"soft_r":
		ui.back()
	elif is_dead:
		if name in [&"ok", &"soft_l", &"5"]:
			_start()
	elif WAYS.has(name):
		is_paused = false
		var last: Vector2i = _turns.back() if not _turns.is_empty() else way
		if WAYS[name] + last != Vector2i.ZERO and WAYS[name] != last and _turns.size() < 2:
			_turns.append(WAYS[name])
	elif name in [&"ok", &"soft_l", &"5"]:
		is_paused = not is_paused


func tick(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	if is_dead or is_paused:
		return
	if star != NOWHERE:
		_star_left -= delta
		if _star_left <= 0.0:
			star = NOWHERE
	_clock += delta
	if _clock >= maxf(LAST_STEP, FIRST_STEP - score * FASTER):
		_clock = 0.0
		step()


## One cell on.
func step() -> void:
	if not _turns.is_empty():
		way = _turns.pop_front()
	var head: Vector2i = body[0] + way
	if not Rect2i(Vector2i.ZERO, FIELD).has_point(head) or body.slice(0, -1).has(head):
		_die()
		return
	body.push_front(head)
	if head == food:
		score += 1
		ui.beeped.emit("snake_eat")
		food = _free_cell()
		if score % STAR_EVERY == 0:
			star = _free_cell()
			_star_left = STAR_SECONDS
	elif head == star:
		score += STAR_POINTS
		star = NOWHERE
		ui.beeped.emit("snake_big")
	else:
		body.pop_back()


func _die() -> void:
	is_dead = true
	_flash = FLASH_SECONDS
	_is_best = score > ui.memory.snake_best
	ui.memory.snake_best = maxi(ui.memory.snake_best, score)
	ui.beeped.emit("snake_die")


func _free_cell() -> Vector2i:
	for _try: int in 200:
		var cell: Vector2i = Vector2i(randi_range(1, FIELD.x - 2), randi_range(1, FIELD.y - 2))
		if not body.has(cell) and cell != food:
			return cell
	return Vector2i(1, 1)


func draw() -> void:
	var is_turned: bool = _flash > 0.0 and ui.blink(0.24, 0.12)
	var ground: Color = DARK if is_turned else GRASS
	var ink: Color = GRASS if is_turned else DARK
	ui.draw_rect(Rect2(0.0, 0.0, W, H), ground)
	Pixel.text(ui, Vector2(4.0, 3.0), "%s %d" % [ui.tr("PHONE_SCORE"), score], ink)
	Pixel.to_the_right(ui, Vector2(W - 4.0, 3.0), "%s %d" % [ui.tr("PHONE_BEST"), ui.memory.snake_best], ink)
	ui.draw_rect(Rect2(AT - Vector2(1.0, 1.0), Vector2(FIELD) * CELL + Vector2(2.0, 2.0)), ink, false, 2.0)
	for index: int in body.size():
		ui.draw_rect(Rect2(AT + Vector2(body[index]) * CELL, Vector2.ONE * (CELL if index == 0 else CELL - 1.0)), ink)
	ui.draw_rect(Rect2(AT + Vector2(body[0]) * CELL + Vector2.ONE, Vector2.ONE), ground)
	var meal: Vector2 = AT + Vector2(food) * CELL
	ui.draw_rect(Rect2(meal + Vector2(1.0, 0.0), Vector2(2.0, 4.0)), ink)
	ui.draw_rect(Rect2(meal + Vector2(0.0, 1.0), Vector2(4.0, 2.0)), ink)
	if star != NOWHERE and ui.blink(0.4, 0.28):
		Pixel.text(ui, AT + Vector2(star) * CELL - Vector2(2.0, 2.0), Pixel.STAR, ink)
	if is_paused and not is_dead:
		_note([ui.tr("PHONE_SNAKE"), "2 4 6 8"], ground, ink)
	elif is_dead and _flash <= 0.0:
		_note([ui.tr("PHONE_GAME_OVER"), "%s %d" % [ui.tr("PHONE_NEW_BEST" if _is_best else "PHONE_SCORE"), score], ui.tr("PHONE_AGAIN")], ground, ink)


func _note(lines: Array[String], ground: Color, ink: Color) -> void:
	var box: Rect2 = Rect2(12.5, 60.5, W - 25.0, 10.0 + lines.size() * 12.0)
	ui.draw_rect(box, ground)
	ui.draw_rect(box, ink, false, 1.0)
	for index: int in lines.size():
		Pixel.centred(ui, Vector2(W * 0.5, 67.0 + index * 12.0), lines[index], ink)
