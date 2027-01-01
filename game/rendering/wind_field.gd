class_name WindField
extends Node
## The wind of the open-air maps: one strength curve (slow gusts over a steady breeze) that moves the grass, corn and
## trees (assets/shaders/psx_foliage.gdshader reads the global parameters this node sets every frame) and the gust
## layer of the wind sound (RiversideAmbience). The clouds do not follow it: they creep at a speed of their own. Cosmetic: every peer runs its own, nothing
## is sent. The curve depends on the clock only, so the picture and the sound always agree.

## The way the wind blows (x, z on the map), a gentle cross wind over the road along the river.
const DIRECTION: Vector2 = Vector2(0.94, 0.34)
## The breeze that is always there, and how strong the strongest gust gets (0..1 of the full wind).
const BREEZE: float = 0.4
const PEAK: float = 1.0
## How fast the waves run over the plants: in the breeze, and what the full wind adds (radians a second).
const WAVE_SPEED: float = 0.9
const WAVE_GAIN: float = 1.3
## After this long without a frame (a loading screen) the waves go on from where they were.
const LONGEST_STEP: float = 0.25

## The distance the waves have gone and the clock it was summed up to.
static var _travel: float = 0.0
static var _summed_to: float = -1.0


## The wind strength (0..1) at `seconds` on the clock: a breeze with a gust every 8 to 20 seconds.
static func strength_at(seconds: float) -> float:
	var swell: float = 0.6 * sin(seconds * 0.23) + 0.4 * sin(seconds * 0.113 + 2.0) + 0.3
	var gust: float = pow(clampf(swell, 0.0, 1.0), 2.0)
	var flutter: float = 0.04 * sin(seconds * 1.9)
	return clampf(BREEZE + (PEAK - BREEZE) * gust + flutter, 0.0, 1.0)


## The same on the clock of the game: in a pause it stands still, as the shaders' TIME does, and the gust goes on where it was.
static func strength_now() -> float:
	return strength_at(GameClock.msec() * 0.001)


## How far the waves have run until now. Summed step by step, so a gust speeds them up and never throws them.
static func travel_now() -> float:
	var now: float = GameClock.msec() * 0.001
	if _summed_to >= 0.0:
		_travel += clampf(now - _summed_to, 0.0, LONGEST_STEP) * wave_speed(strength_at(now))
	_summed_to = now
	return _travel


static func wave_speed(strength: float) -> float:
	return WAVE_SPEED + WAVE_GAIN * strength


func _ready() -> void:
	name = "WindDriver"
	_push()


func _process(_delta: float) -> void:
	# Behind the main menu and in the lobby (FramePace) no grass is seen, and each push would have the picture drawn again.
	if not OS.low_processor_usage_mode:
		_push()


func _push() -> void:
	Settings.set_wind(strength_now(), DIRECTION, travel_now())
