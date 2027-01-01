class_name LobbyVoice
extends Node
## The friends hear each other before the game has begun. The same microphone, talk key and settings as in the game
## (`VoiceChat`), but there are no bodies yet: everybody is heard equally loud. Whoever is muted here is muted for this
## player only, and only in the lobby.

const PACKET_SOUND: float = VoiceChat.MAX_PACKET_SOUND
const HEARD_FOR_MSEC: int = 300

## True from when the lobby opens until the game starts.
var is_open: bool = false
var is_talking: bool = false
var muted: Dictionary[int, bool] = {}
## Where the sound comes from and what makes it one again; a test has neither a microphone nor Steam.
var read_microphone: Callable = func() -> PackedByteArray: return Net.steam.read_voice()
var unpack: Callable = func(data: PackedByteArray) -> PackedByteArray: return Net.steam.decode_voice(data)
var is_key_down: Callable = func() -> bool: return Input.is_action_pressed(VoiceChat.ACTION)

var _is_recording: bool = false
var _tail: float = 0.0
var _gate_open: float = 0.0
var _speakers: Dictionary[int, AudioStreamPlayer] = {}
var _heard_until: Dictionary[int, int] = {}
var _measures: Dictionary[int, Measure] = {}


## How much one friend has sent in the last second: more than a voice needs is thrown away.
class Measure:
	var since: int = -1000
	var packets: int = 0
	var bytes: int = 0

	func takes_one(now: int) -> bool:
		if now - since >= 1000:
			since = now
			packets = 0
			bytes = 0
		packets += 1
		return packets <= VoiceChat.MAX_PACKETS_PER_SECOND

	## 16-bit mono at `rate`.
	func cut(sound: PackedByteArray, rate: int) -> PackedByteArray:
		var room: int = maxi(int(rate * VoiceChat.MAX_SOUND_PER_SECOND) * 2 - bytes, 0)
		var kept: PackedByteArray = sound.slice(0, mini(int(rate * PACKET_SOUND) * 2, room))
		bytes += kept.size()
		return kept


func open() -> void:
	is_open = true
	muted.clear()


func close() -> void:
	is_open = false
	_stop()
	for peer_id: int in _speakers.keys():
		forget(peer_id)
	_measures.clear()
	_heard_until.clear()


## A friend has left.
func forget(peer_id: int) -> void:
	if _speakers.has(peer_id):
		_speakers[peer_id].queue_free()
		_speakers.erase(peer_id)
	muted.erase(peer_id)
	_measures.erase(peer_id)
	_heard_until.erase(peer_id)


func is_speaking(peer_id: int) -> bool:
	if peer_id == multiplayer.get_unique_id():
		return is_talking
	return GameClock.msec() < int(_heard_until.get(peer_id, 0))


func toggle_mute(peer_id: int) -> void:
	if muted.has(peer_id):
		muted.erase(peer_id)
		return
	muted[peer_id] = true
	_heard_until.erase(peer_id)
	if _speakers.has(peer_id):
		_speakers[peer_id].queue_free()
		_speakers.erase(peer_id)


func _exit_tree() -> void:
	_stop()


func _process(delta: float) -> void:
	if not is_open:
		return
	var is_wanted: bool = _wants_to_record()
	if is_wanted and not _is_recording:
		_is_recording = true
		Net.steam.set_recording(true)
	if not _is_recording:
		return
	_tail = VoiceChat.TAIL_SECONDS if is_wanted else _tail - delta
	_gate_open -= delta
	_send()
	if _tail <= 0.0:
		_stop()


func _wants_to_record() -> bool:
	if multiplayer.get_peers().is_empty() or not Net.registry.entries.has(multiplayer.get_unique_id()):
		return false
	match Settings.voice_mode:
		Settings.VoiceMode.OPEN_MIC:
			return true
		Settings.VoiceMode.PUSH_TO_TALK:
			return bool(is_key_down.call())
	return false


func _stop() -> void:
	is_talking = false
	if _is_recording:
		_is_recording = false
		VoiceChat.own_level = 0.0
		Net.steam.set_recording(false)


func _send() -> void:
	var data: PackedByteArray = read_microphone.call() as PackedByteArray
	if data.is_empty() or data.size() > VoiceChat.MAX_PACKET:
		is_talking = is_talking and _gate_open > 0.0
		return
	VoiceChat.own_level = VoiceChat.loudness(unpack.call(data) as PackedByteArray)
	if Settings.voice_mode != Settings.VoiceMode.OPEN_MIC or VoiceChat.own_level >= Settings.voice_gate:
		_gate_open = VoiceChat.TAIL_SECONDS
	is_talking = _gate_open > 0.0
	if is_talking:
		_receive.rpc(data)


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _receive(data: PackedByteArray) -> void:
	hear(multiplayer.get_remote_sender_id(), data)


## Something a friend has said. Only who sits in this lobby is heard.
func hear(peer_id: int, data: PackedByteArray) -> void:
	if not is_open or data.size() > VoiceChat.MAX_PACKET or not Net.registry.entries.has(peer_id):
		return
	if not _measures.has(peer_id):
		_measures[peer_id] = Measure.new()
	if not _measures[peer_id].takes_one(GameClock.msec()) or muted.has(peer_id):
		return
	var sound: PackedByteArray = _measures[peer_id].cut(unpack.call(data) as PackedByteArray, Net.steam.voice_rate)
	if sound.is_empty():
		return
	_heard_until[peer_id] = GameClock.msec() + HEARD_FOR_MSEC
	var playback: AudioStreamGeneratorPlayback = _speaker_of(peer_id).get_stream_playback() as AudioStreamGeneratorPlayback
	if playback != null:
		var frames: PackedVector2Array = VoiceChat.pcm_to_frames(sound)
		playback.push_buffer(frames.slice(0, playback.get_frames_available()))


func _speaker_of(peer_id: int) -> AudioStreamPlayer:
	if not _speakers.has(peer_id):
		var made: AudioStreamPlayer = AudioStreamPlayer.new()
		made.stream = LiveVoice.stream(VoiceChat.BUFFER_SECONDS)
		made.bus = Settings.BUS_VOICE
		add_child(made)
		made.play()
		_speakers[peer_id] = made
	return _speakers[peer_id]
