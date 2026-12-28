class_name DarkLantern
extends CanvasLayer
## The very end of chapter 2, over the black: the engine is gone, it is quiet, and a warm round light swings twice in the
## dark, close, while somebody whistles his tune an octave too low. In the middle of the fifth note both are cut off.
## Every peer shows it for itself. It frees itself when it is over.

const TUNE: AudioStream = preload("res://assets/audio/sfx/farmer/whistle_hers_broken.ogg")
## Since the black began: the quiet, the light, the end (seconds).
const QUIET_FROM: float = 3.4
const TUNE_FROM: float = 4.6
const LIGHT_BEFORE: float = 0.5
const LEVEL_DB: float = -5.0
## The light on a small screen of 640 pixels: its size, how far it swings and how long one swing takes.
const SIZE: float = 210.0
const SWINGS: float = 74.0
const SWING_SECONDS: float = 1.36
const WARM: Color = Color(1.0, 0.62, 0.26)

var clock: float = 0.0
var _glow: TextureRect
var _voice: AudioStreamPlayer


static func begin(level: Node, above: int) -> DarkLantern:
	var made: DarkLantern = DarkLantern.new()
	made.name = "DarkLantern"
	made.layer = above
	level.add_child(made)
	return made


static func seconds() -> float:
	return TUNE_FROM + TUNE.get_length()


func _ready() -> void:
	_glow = TextureRect.new()
	_glow.texture = LanternGlow.round_glow(WARM, 26)
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.modulate.a = 0.0
	add_child(_glow)
	_voice = AudioStreamPlayer.new()
	_voice.stream = TUNE
	_voice.volume_db = LEVEL_DB
	_voice.bus = Settings.BUS_SFX
	add_child(_voice)


func _process(delta: float) -> void:
	var before: float = clock
	clock += delta
	if before < TUNE_FROM and clock >= TUNE_FROM:
		_voice.play()
	if clock >= seconds():
		queue_free()
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var unit: float = screen.y / 360.0
	var swing: float = sin((clock - TUNE_FROM) * TAU / SWING_SECONDS)
	var size: float = SIZE * unit * (0.94 + 0.04 * sin(clock * 23.0) + 0.02 * sin(clock * 57.0))
	_glow.size = Vector2.ONE * size
	# It hangs from a hand: at the ends of the swing it is higher.
	_glow.position = screen * Vector2(0.5, 0.55) + Vector2(swing * SWINGS, -absf(swing) * 14.0) * unit - Vector2.ONE * size / 2.0
	_glow.modulate.a = smoothstep(TUNE_FROM - LIGHT_BEFORE, TUNE_FROM + 0.5, clock) * 0.85
