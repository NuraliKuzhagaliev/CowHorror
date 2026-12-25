class_name PhoneRadio
extends Node
## The walkie-talkie of the button phone (docs/story/SCRIPT_CH1_2026-12-25.md, the basic item): with the phone out and the
## radio key held, the voice comes out of the phones of all the others, however far they are, network or not. A real
## walkie-talkie in the pockets goes first (WalkieHub). Everybody hears it from their own phone only; near by the voice is
## heard as it is. The talker's phone crackles: a noise for the monsters, as with the handsets.

const NODE_NAME: String = "PhoneRadio"

var is_on_air: bool = false

## Owner: what the host was asked for last.
var _has_asked: bool = false
var _player: Player
var _speaker: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _effect: RadioVoiceFx = RadioVoiceFx.new()
var _filter_memory: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _heard_msec: int = -10000
var _crackle_msec: int = 0


static func create(of: Player, parent: Node) -> PhoneRadio:
	var made: PhoneRadio = PhoneRadio.new()
	made.name = NODE_NAME
	made._player = of
	made.set_multiplayer_authority(of.get_multiplayer_authority())
	parent.add_child(made)
	return made


func _ready() -> void:
	_rng.randomize()


## Owner: whether they could talk through the phone now.
func can_talk() -> bool:
	return _player.pocket_light.kind == PocketLight.Kind.PHONE and not _player.is_dead


## Owner: the key went down or up.
func talk(on: bool) -> void:
	# Not `is_on_air`: the host answers a moment later, and a short press must end too.
	if on != _has_asked:
		_has_asked = on
		_request_on_air.rpc_id(1, on)


## Host: who is on the air is the same for everybody, the monsters too.
@rpc("authority", "call_local", "reliable")
func _request_on_air(on: bool) -> void:
	if multiplayer.is_server() and (can_talk() or not on) and on != is_on_air:
		_apply_on_air.rpc(on)


@rpc("any_peer", "call_local", "reliable")
func _apply_on_air(on: bool) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		is_on_air = on


## Every other peer: a voice of this player has arrived. `me` is the player of this peer.
func deliver(me: Player, frames: PackedVector2Array) -> void:
	if not is_on_air or frames.is_empty() or _player.is_dead or _player.pocket_light.kind != PocketLight.Kind.PHONE:
		return
	if me == null or me.pocket_light == null:
		return
	var distance: float = _player.global_position.distance_to(me.global_position)
	if distance <= WalkieNet.FEEDBACK_DISTANCE or not WalkieNet.in_range(distance):
		return
	var voice: PackedVector2Array = WalkieNet.band_limit(frames, _filter_memory)
	me.pocket_light.radio.play_voice(WalkieNet.with_static(voice, WalkieNet.static_amount(distance), _rng))


## Host: the phone of the talker is heard close by, whoever talks (the host too).
func _process(_delta: float) -> void:
	if not is_on_air or not multiplayer.is_server() or not can_talk():
		return
	var now: int = Time.get_ticks_msec()
	if now - _crackle_msec >= int(WalkieNet.CRACKLE_EVERY * 1000.0):
		_crackle_msec = now
		NoiseSystem.report(_player.global_position, WalkieNet.CRACKLE_RADIUS, NoiseSystem.Kind.ITEM, _player.get_multiplayer_authority())


## This player's own phone speaks.
func play_voice(frames: PackedVector2Array) -> void:
	_ensure_speaker()
	if _playback == null or frames.is_empty():
		return
	_heard_msec = Time.get_ticks_msec()
	var heard: PackedVector2Array = _effect.process(frames, (_speaker.stream as AudioStreamGenerator).mix_rate)
	_playback.push_buffer(heard.slice(0, _playback.get_frames_available()))


func is_receiving() -> bool:
	return Time.get_ticks_msec() - _heard_msec < 400


func _ensure_speaker() -> void:
	if _speaker != null:
		return
	WalkieHub.ensure_bus()
	var stream: AudioStreamGenerator = AudioStreamGenerator.new()
	stream.mix_rate = float(Net.steam.voice_rate) if Net != null and Net.steam != null else 24000.0
	stream.buffer_length = WalkieUnit.SPEAKER_BUFFER_SECONDS
	_speaker = AudioStreamPlayer.new()
	_speaker.name = "Speaker"
	_speaker.stream = stream
	_speaker.bus = WalkieHub.BUS
	add_child(_speaker)
	_speaker.play()
	_playback = _speaker.get_stream_playback() as AudioStreamGeneratorPlayback
