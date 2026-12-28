extends AudioStreamPlayer
## The player's own breathing: louder as stamina runs low, but only once the player is winded (Stamina.is_winded: 7 s
## of sprinting without a break). It replaces a stamina bar.
## Two generated loops per voice (AiSfx: a boy's or a girl's, from the character): heavy breathing that grows with the
## effort, and ragged gasping that comes in on top of it as stamina runs out.

## Breathing is silent above this share of stamina.
const AUDIBLE_BELOW: float = 0.7
const QUIETEST_DB: float = -24.0
const LOUDEST_DB: float = -4.0
## The gasping layer starts at this effort and is at full level when exhausted.
const GASP_FROM: float = 0.55
## The gasping layer's level when it starts (dB): low enough that it fades in rather than jumps.
const GASP_START_DB: float = -40.0
const SILENT_DB: float = -60.0
## Characters with a girl's voice (indexes into PlayerRegistry.CHARACTERS: Alina, Kira).
const GIRLS: Array[int] = [1, 3]

## A breath held over some work is let out after it: for so long, and so hard at first (effort).
const LETS_OUT: float = 1.6
const LET_OUT: float = 0.6
## Somebody stands before the hiding place and listens: now one hears oneself, more when he is nearly sure.
const LISTENED_TO: Vector2 = Vector2(0.3, 0.6)

@export var stamina: Stamina
@export var hiding: HideController

var _gasp: AudioStreamPlayer
var _voice: String = ""
var _held_out: float = 0.0
@onready var _hand: Interactor = hiding.get_node_or_null(^"%Interactor") as Interactor


func _ready() -> void:
	_gasp = AudioStreamPlayer.new()
	_gasp.name = "Gasp"
	_gasp.bus = bus
	_gasp.volume_db = SILENT_DB
	add_child(_gasp)


## The loudness of the two layers (dB) at an effort from 0 (rested) to 1 (exhausted).
static func levels(effort: float) -> Vector2:
	var heavy: float = lerpf(QUIETEST_DB, LOUDEST_DB, effort)
	var share: float = clampf((effort - GASP_FROM) / (1.0 - GASP_FROM), 0.0, 1.0)
	var gasp: float = SILENT_DB if is_zero_approx(share) else lerpf(GASP_START_DB, LOUDEST_DB, share)
	return Vector2(heavy, gasp)


## How hard the player breathes (0 to 1) at a share of stamina: nothing until winded, all-out when spent.
static func effort_of(share: float, winded: bool, exhausted: bool) -> float:
	if not winded:
		return 0.0
	if exhausted:
		return 1.0
	# Winded from the first moment: at least a little audible, louder as the pool empties.
	return clampf(1.0 - share / AUDIBLE_BELOW, 0.15, 1.0)


## "male" or "female" for a character index.
static func voice_of(character: int) -> String:
	return "female" if GIRLS.has(character) else "male"


func _process(delta: float) -> void:
	if hiding.holding_breath:
		_stop_all()
		return
	if _hand != null and _hand.holds_breath():
		_held_out = LETS_OUT
		_stop_all()
		return
	_held_out = maxf(_held_out - delta, 0.0)
	var effort: float = maxf(
		effort_of(stamina.value / Stamina.MAXIMUM, stamina.is_winded, stamina.is_exhausted), LET_OUT * _held_out / LETS_OUT
	)
	if hiding.is_listened_to:
		effort = maxf(effort, lerpf(LISTENED_TO.x, LISTENED_TO.y, hiding.doubt))
	if is_zero_approx(effort):
		_stop_all()
		return
	_pick_voice()
	var level: Vector2 = levels(effort) + Vector2.ONE * linear_to_db(maxf(stamina.breath_factor(), 0.01))
	volume_db = level.x
	_gasp.volume_db = level.y
	if not playing:
		play()
	if level.y > SILENT_DB and not _gasp.playing:
		_gasp.play()
	elif level.y <= SILENT_DB and _gasp.playing:
		_gasp.stop()


## One gasp: the breath held over a heavy lift is let out, a knee has given, a fall or a fright is over.
func let_out() -> void:
	_held_out = LETS_OUT


## The streams follow the character (it can be picked after this node is ready).
func _pick_voice() -> void:
	var body: Node = get_parent()
	var character: Variant = body.get(&"character") if body != null else null
	var index: int = int(character) if character is int else 0
	var voice: String = voice_of(index)
	if voice == _voice:
		return
	_voice = voice
	stream = AiSfx.loop("breath_%s_heavy" % voice)
	_gasp.stream = AiSfx.loop("breath_%s_exhausted" % voice)


func _stop_all() -> void:
	stop()
	if _gasp != null:
		_gasp.stop()
