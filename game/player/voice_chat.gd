class_name VoiceChat
extends Node3D
## A player's voice: the owner records (talk key or open mic), everyone else hears it from the
## character's mouth, fading with distance. The host also works out how far a monster hears it.

## Host only: this player was heard this far away, in metres. NoiseSystem will use it (Stage 4).
signal heard(radius: float)
## Host only: this player spoke this loudly (0 to 1), whatever their mic detection setting: a voice wakes a sleeper.
signal spoke(level: float)

const ACTION: StringName = &"push_to_talk"
## The walkie-talkie key (B): talks through the handset in any slot (docs/story/NEW_MECHANICS.md M14).
const WALKIE_ACTION: StringName = &"walkie_talkie"
## Full volume up to here, silent from MAX_DISTANCE.
const NEAR_DISTANCE: float = 10.0
const MAX_DISTANCE: float = 30.0
## Voice packets are small; anything bigger is not one.
const MAX_PACKET: int = 8192
const BUFFER_SECONDS: float = 0.5
## Keep reading for a moment after the key is let go, so the last word is not cut.
const TAIL_SECONDS: float = 0.3
## Loudness (0 to 1) of normal talk and of a shout, and how far each carries.
const TALK_LOUDNESS: float = 0.08
const SHOUT_LOUDNESS: float = 0.35
const TALK_RADIUS: float = 4.0
const SHOUT_RADIUS: float = 12.0
## "Reduced" mic detection: monsters hear a voice from half as far.
const REDUCED_SCALE: float = 0.5
## More packets than this from one player in a second are dropped.
const MAX_PACKETS_PER_SECOND: int = 40
## So much sound of one speaker is worked on: of one packet, and of all that come within a second (s).
const MAX_PACKET_SOUND: float = 0.4
const MAX_SOUND_PER_SECOND: float = 2.0

## The viewer's own microphone level, for the meter (0 to 1).
static var own_level: float = 0.0
## Set while the viewer sleeps (DreamDirector): their microphone is shut, and what the others say goes to this function
## (peer, frames, where they stand) instead of their mouths.
static var is_asleep: bool = false
static var sleeping_ears: Callable = Callable()

## True while this player's voice is coming in or going out.
var is_talking: bool = false

var _is_recording: bool = false
var _heard_until: int = 0
var _tail: float = 0.0
## Open mic: how much longer to keep sending after the voice drops below the gate.
var _gate_open: float = 0.0
var _speaker: AudioStreamPlayer3D
var _window_start: int = 0
var _window_packets: int = 0
var _window_bytes: int = 0
var _walkie_down: bool = false


func _ready() -> void:
	heard.connect(_on_heard)
	WalkieHub.ensure(get_tree())
	if is_multiplayer_authority():
		var display: WalkieHud = WalkieHud.new()
		display.name = "WalkieHud"
		add_child(display)
		return
	set_process(false)
	_speaker = AudioStreamPlayer3D.new()
	_speaker.stream = LiveVoice.stream(BUFFER_SECONDS)
	_speaker.unit_size = NEAR_DISTANCE
	_speaker.max_distance = MAX_DISTANCE
	_speaker.bus = Settings.BUS_VOICE
	add_child(_speaker)
	_speaker.play()


## True while voice is going out or coming in, for a moment longer than the last packet.
func is_speaking() -> bool:
	return is_talking or Time.get_ticks_msec() < _heard_until


func _exit_tree() -> void:
	_stop()


## A loading screen stops processing: the microphone must not stay on through it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_stop()


func _process(delta: float) -> void:
	_follow_walkie_key()
	var wanted: bool = _wants_to_record()
	if wanted and not _is_recording:
		_is_recording = true
		Net.steam.set_recording(true)
	if not _is_recording:
		return
	_tail = TAIL_SECONDS if wanted else _tail - delta
	_gate_open -= delta
	_send()
	if _tail <= 0.0:
		_stop()


## One stereo frame for each 16-bit mono sample.
static func pcm_to_frames(sound: PackedByteArray) -> PackedVector2Array:
	var frames: PackedVector2Array = PackedVector2Array()
	frames.resize(sound.size() / 2)
	for index: int in frames.size():
		var value: float = sound.decode_s16(index * 2) / 32768.0
		frames[index] = Vector2(value, value)
	return frames


## The living never hear the dead; the dead hear everybody (docs/TECH_ARCHITECTURE.md section 9).
static func can_hear(speaker_is_dead: bool, listener_is_dead: bool) -> bool:
	return listener_is_dead or not speaker_is_dead


## Root mean square of 16-bit mono sound, from 0 to 1.
static func loudness(sound: PackedByteArray) -> float:
	var count: int = sound.size() / 2
	if count == 0:
		return 0.0
	var sum: float = 0.0
	for index: int in count:
		var value: float = sound.decode_s16(index * 2) / 32768.0
		sum += value * value
	return sqrt(sum / count)


## How much of the voice's radius a monster hears with this mic detection setting (GDD section 9.8).
## An unknown value counts as the default, Reduced.
static func detection_scale(mode: int) -> float:
	match mode:
		Settings.MicDetection.OFF:
			return 0.0
		Settings.MicDetection.FULL:
			return 1.0
	return REDUCED_SCALE


## How far a monster hears a voice this loud (docs/MOVEMENT_CONTROLS.md section 6).
static func noise_radius(level: float) -> float:
	if level <= 0.0:
		return 0.0
	if level <= TALK_LOUDNESS:
		return TALK_RADIUS * level / TALK_LOUDNESS
	var shout: float = clampf(inverse_lerp(TALK_LOUDNESS, SHOUT_LOUDNESS, level), 0.0, 1.0)
	return lerpf(TALK_RADIUS, SHOUT_RADIUS, shout)


func _local_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null


func _on_heard(radius: float) -> void:
	if (get_parent() as Player).is_dead:
		return
	var hiding: HideController = (get_parent() as Player).hiding
	if hiding.is_hidden():
		# Holding the breath keeps a hidden player quiet; talking gives the spot away.
		if hiding.holding_breath:
			return
		hiding.has_cue = true
	NoiseSystem.report(global_position, radius, NoiseSystem.Kind.VOICE, get_multiplayer_authority())


## B went down or up: the host is asked to open or close the handset (it keeps the battery and the crackle noise).
func _follow_walkie_key() -> void:
	var down: bool = Input.is_action_pressed(WALKIE_ACTION) and _can_use_walkie()
	if down == _walkie_down:
		return
	_walkie_down = down
	var phone: PhoneRadio = _phone()
	var has_handset: bool = WalkieHub.handset_of(get_tree(), get_multiplayer_authority()) != null
	if phone != null:
		phone.talk(down and not has_handset)
	if has_handset or not down:
		WalkieHub.ensure(get_tree()).ask_transmit(down)


## Whether this player has a handset or the phone out to talk through, and a mic to talk with.
func _can_use_walkie() -> bool:
	var me: Player = get_parent() as Player
	if me == null or me.is_dead or me.key_owner is PhoneScreen or multiplayer.get_peers().is_empty() or Settings.voice_mode == Settings.VoiceMode.OFF:
		return false
	var phone: PhoneRadio = _phone()
	return WalkieHub.handset_of(get_tree(), get_multiplayer_authority()) != null or (phone != null and phone.can_talk())


func _phone() -> PhoneRadio:
	var me: Player = get_parent() as Player
	return me.pocket_light.radio if me != null and me.pocket_light != null else null


func _wants_to_record() -> bool:
	# Alone there is nobody to talk to, so the microphone stays off.
	if multiplayer.get_peers().is_empty() or is_asleep:
		return false
	if _walkie_down:
		return true
	match Settings.voice_mode:
		Settings.VoiceMode.OPEN_MIC:
			return true
		Settings.VoiceMode.PUSH_TO_TALK:
			return Input.is_action_pressed(ACTION) and not (get_parent() as Player != null and (get_parent() as Player).key_owner is PhoneScreen)
	return false


func _is_flooding() -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _window_start >= 1000:
		_window_start = now
		_window_packets = 0
		_window_bytes = 0
	_window_packets += 1
	return _window_packets > MAX_PACKETS_PER_SECOND


## A small packet can unpack into seconds of sound, and every sample costs time here. 16-bit mono at `rate`.
func _within_measure(sound: PackedByteArray, rate: int) -> PackedByteArray:
	var room: int = maxi(int(rate * MAX_SOUND_PER_SECOND) * 2 - _window_bytes, 0)
	var cut: PackedByteArray = sound.slice(0, mini(int(rate * MAX_PACKET_SOUND) * 2, room))
	_window_bytes += cut.size()
	return cut


func _stop() -> void:
	if _is_recording:
		_is_recording = false
		is_talking = false
		own_level = 0.0
		Net.steam.set_recording(false)


func _send() -> void:
	var data: PackedByteArray = Net.steam.read_voice()
	if data.is_empty() or data.size() > MAX_PACKET or multiplayer.get_peers().is_empty():
		is_talking = is_talking and _gate_open > 0.0
		return
	own_level = loudness(Net.steam.decode_voice(data))
	if Settings.voice_mode == Settings.VoiceMode.OPEN_MIC:
		if own_level >= Settings.voice_gate:
			_gate_open = TAIL_SECONDS
		if _gate_open <= 0.0:
			is_talking = false
			return
	else:
		_gate_open = TAIL_SECONDS
	is_talking = true
	_receive.rpc(data, int(Settings.mic_detection))
	if multiplayer.is_server():
		spoke.emit(own_level)
	if multiplayer.is_server() and Settings.mic_detection != Settings.MicDetection.OFF:
		heard.emit(noise_radius(own_level) * detection_scale(Settings.mic_detection))


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive(data: PackedByteArray, detection: int) -> void:
	if data.size() > MAX_PACKET or _speaker == null or _is_flooding():
		return
	var me: Player = _local_player()
	if me != null and not can_hear((get_parent() as Player).is_dead, me.is_dead):
		return
	_heard_until = Time.get_ticks_msec() + int(TAIL_SECONDS * 1000.0)
	var sound: PackedByteArray = _within_measure(Net.steam.decode_voice(data), Net.steam.voice_rate)
	var playback: AudioStreamGeneratorPlayback = (
		_speaker.get_stream_playback() as AudioStreamGeneratorPlayback
	)
	var frames: PackedVector2Array = pcm_to_frames(sound)
	if sleeping_ears.is_valid():
		sleeping_ears.call(get_multiplayer_authority(), frames, global_position)
	elif playback != null and not frames.is_empty():
		playback.push_buffer(frames.slice(0, playback.get_frames_available()))
	if not frames.is_empty():
		WalkieHub.ensure(get_tree()).deliver_voice(get_multiplayer_authority(), global_position, frames)
		var phone: PhoneRadio = _phone()
		if phone != null and not sleeping_ears.is_valid():
			phone.deliver(me, frames)
	if multiplayer.is_server() and not frames.is_empty():
		spoke.emit(loudness(sound))
	if multiplayer.is_server() and detection != Settings.MicDetection.OFF and not frames.is_empty():
		heard.emit(noise_radius(loudness(sound)) * detection_scale(detection))
