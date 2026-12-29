class_name TreeHum
extends Node3D
## Arman behind the lone tree while the others mend their bikes: he hums, a little out of tune, and it is a comfort. Once
## something in the bushes draws a breath, and the humming stops for a moment and goes on. Near the end of the work it is cut in the middle of a phrase, and nobody says so: only the pump is heard.
##
## The host says when (`begin`, `breathe`, `cut`); every peer plays the same.

const NODE_NAME: String = "Hum"
const TUNE: String = "arman_hum"
const BREATH: String = "breath_huge"
const TUNE_DB: float = 0.0
const TUNE_UNIT: float = 9.0
const REACH: float = 60.0
## Between two tunes he is silent for so long (seconds).
const RESTS: Vector2 = Vector2(0.9, 2.2)
## He falls silent so long after its beginning, and goes on after so long.
const HUSHED: Vector2 = Vector2(0.3, 2.9)

enum State { BEFORE, HUMS, CUT }

var state: State = State.BEFORE
## Seconds of humming, and of the breath (INF: not drawn).
var hummed: float = 0.0
var breath: float = INF
var has_breathed: bool = false
## Towards the bushes (the world, flat).
var on: Vector3 = Vector3.FORWARD

var _voice: AudioStreamPlayer3D
var _rest: float = 0.0
## He says something meanwhile: he does not hum with his mouth full of words (seconds).
var _speaks: float = 0.0


static func create(parent: Node3D, at: Vector3, towards_the_bushes: Vector3) -> TreeHum:
	var made: TreeHum = TreeHum.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made.on = towards_the_bushes
	made.top_level = true
	parent.add_child(made)
	made.global_position = at + Vector3.UP * 1.5
	return made


func _ready() -> void:
	set_process(false)


# ---- the host -------------------------------------------------------------------------------------------------------

func begin() -> void:
	if multiplayer.is_server() and state == State.BEFORE:
		_apply_hum.rpc(State.HUMS)


## Once: whatever is there draws a breath.
func breathe() -> void:
	if multiplayer.is_server() and state == State.HUMS and not has_breathed:
		_apply_breath.rpc()


## From one moment to the next.
func cut() -> void:
	if multiplayer.is_server() and state == State.HUMS:
		_apply_hum.rpc(State.CUT)


## They have heard him hum, and hear him no more.
func is_missed() -> bool:
	return state == State.CUT


func send_state(peer_id: int) -> void:
	if state != State.BEFORE:
		_apply_hum.rpc_id(peer_id, state)


# ---- every peer -----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_hum(next: State) -> void:
	state = next
	if state == State.HUMS:
		_rest = 0.0
		set_process(true)
	elif _voice != null:
		_voice.stop()


@rpc("authority", "call_local", "reliable")
func _apply_breath() -> void:
	has_breathed = true
	breath = 0.0
	set_process(true)
	AiSfx.play_at(self, BREATH, global_position + on * 3.0 + Vector3.DOWN * 0.4, 6.0, REACH)


## Every peer: a line is said. While it is his, he does not hum.
func on_said(speaker: String, text_key: String) -> void:
	if speaker == Conversation.FRIEND:
		_speaks = SpeechVoice.seconds(speaker, tr(text_key), SpeechVoice.mood_of(text_key)) + 0.4


func _process(delta: float) -> void:
	_speaks = maxf(_speaks - delta, 0.0)
	if state == State.HUMS:
		hummed += delta
		_hum(delta)
	if breath < HUSHED.y:
		breath += delta
	elif state != State.HUMS:
		set_process(false)


func _hum(delta: float) -> void:
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.name = "Voice"
		_voice.volume_db = TUNE_DB
		_voice.unit_size = TUNE_UNIT
		_voice.max_distance = REACH
		_voice.bus = Settings.BUS_VOICE
		_voice.finished.connect(func() -> void: _rest = randf_range(RESTS.x, RESTS.y))
		add_child(_voice)
	_voice.stream_paused = is_hushed()
	if _voice.playing or _voice.stream_paused:
		return
	_rest -= delta
	if _rest <= 0.0:
		_voice.stream = AiSfx.stream(TUNE)
		_voice.play()


## He holds his own breath for this one, or speaks.
func is_hushed() -> bool:
	return _speaks > 0.0 or (breath >= HUSHED.x and breath < HUSHED.y)
