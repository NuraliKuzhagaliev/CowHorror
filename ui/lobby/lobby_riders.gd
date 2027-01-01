class_name LobbyRiders
extends RefCounted
## The friends in the lobby's picture: each rolls up to a place of their own under the bridge on their own bike, rings,
## stands there, and lifts a hand when they are ready. Pictures only (`RiderSheets`), painted by `MenuStage.painter`.

enum State { AWAY, ROLLS, STANDS, WAVES }

## The pictures were taken so many a second.
const RATE: float = 10.0
## The farther ones first.
const ORDER: Array[int] = [3, 1, 2, 0]
## They ring while the bike still rolls (seconds before it stands).
const RINGS_BEFORE: float = 0.5
const HAND_DOWN: float = 0.3

## Somebody has rung their bell.
signal rang(hero: int)

var sheets: RiderSheets
var states: Array[State] = [State.AWAY, State.AWAY, State.AWAY, State.AWAY]

var _pictures: Array[Texture2D] = []
var _clock: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _has_rung: Array[bool] = [false, false, false, false]


func _init() -> void:
	sheets = load(RiderSheets.PATH) as RiderSheets
	for hero: int in PlayerRegistry.CHARACTERS.size():
		_pictures.append(load(RiderSheets.SHEET % hero) as Texture2D)


func roll_up(hero: int) -> void:
	_go(hero, State.ROLLS)


## Was here before we came.
func stand(hero: int) -> void:
	_go(hero, State.STANDS)


func go_away(hero: int) -> void:
	_go(hero, State.AWAY)


## Ready: a hand goes up, and the bell. Whoever is still rolling rings anyway.
func say_ready(hero: int) -> void:
	if states[hero] in [State.STANDS, State.WAVES]:
		_go(hero, State.WAVES)
		rang.emit(hero)


func is_here(hero: int) -> bool:
	return states[hero] in [State.STANDS, State.WAVES]


## True when the picture has changed.
func advance(delta: float) -> bool:
	var has_changed: bool = false
	for hero: int in states.size():
		if states[hero] not in [State.ROLLS, State.WAVES]:
			continue
		var before: int = _picture_of(hero)
		_clock[hero] += delta
		if states[hero] == State.ROLLS:
			var takes: float = sheets.rolls[hero] / RATE
			if not _has_rung[hero] and _clock[hero] >= takes - RINGS_BEFORE:
				_has_rung[hero] = true
				rang.emit(hero)
			if _clock[hero] >= takes:
				states[hero] = State.STANDS
		elif _clock[hero] >= sheets.waves(hero) / RATE:
			states[hero] = State.STANDS
		has_changed = has_changed or _picture_of(hero) != before
	return has_changed


func paint(canvas: CanvasItem) -> void:
	for hero: int in ORDER:
		if states[hero] == State.AWAY:
			continue
		var picture: int = _picture_of(hero)
		var region: Rect2i = sheets.regions(hero)[picture]
		canvas.draw_texture_rect_region(_pictures[hero], Rect2(sheets.places(hero)[picture], region.size), region)


func _go(hero: int, state: State) -> void:
	states[hero] = state
	_clock[hero] = 0.0
	_has_rung[hero] = false


func _picture_of(hero: int) -> int:
	var rolls: int = sheets.rolls[hero]
	match states[hero]:
		State.ROLLS:
			return mini(int(_clock[hero] * RATE), rolls - 1)
		State.WAVES:
			return rolls + 1 + mini(int(_clock[hero] * RATE), sheets.waves(hero) - 1)
	return rolls
