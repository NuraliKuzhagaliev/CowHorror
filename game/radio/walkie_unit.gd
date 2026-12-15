class_name WalkieUnit
extends Node3D
## The radio part of one walkie-talkie: a child "Walkie" of its `WorldItem` (docs/story/NEW_MECHANICS.md M14). It keeps the
## channel, the battery and who talks through it, saves them with the level, and owns the speaker the received voice is
## played from, so whoever stands near the holder (or near a handset lying on the ground) hears it too.
## The numbers are decided on the host (`WalkieHub`); every peer holds the same values.

const GROUP: StringName = &"walkie_units"
const NODE_NAME: String = "Walkie"
const MIN_CHANNEL: int = 1
const MAX_CHANNEL: int = 2
const SPEAKER_BUFFER_SECONDS: float = 0.4
const SPEAKER_REACH: float = 14.0

signal channel_changed(channel: int)

## 1 or 2.
var channel: int = 1
## 0 to 1; 1 = 40 minutes of talking.
var battery: float = 1.0
## The peer that talks through this handset now, 0 when nobody does.
var transmitter: int = 0
## Set by a `WalkieDock` while the handset stands in it and the dock has power (host).
var docked: bool = false
## The item this handset belongs to.
var item: WorldItem

var _speaker: AudioStreamPlayer3D
## Makes the voice sound like a walkie-talkie (level, soft clip, hiss); the Radio bus does the rest (AudioMix).
var _radio_fx: RadioVoiceFx = RadioVoiceFx.new()
var _playback: AudioStreamGeneratorPlayback
var _last_rx_msec: int = 0


## The unit of a walkie item, made on the spot if it has none. Null for anything that is not a walkie.
static func of(walkie: WorldItem) -> WalkieUnit:
	if walkie == null or not is_instance_valid(walkie) or walkie.data == null or walkie.data.tool != ItemData.Tool.WALKIE:
		return null
	var found: WalkieUnit = walkie.get_node_or_null(NODE_NAME) as WalkieUnit
	if found != null:
		return found
	var unit: WalkieUnit = WalkieUnit.new()
	unit.name = NODE_NAME
	unit.item = walkie
	walkie.add_child(unit)
	return unit


static func is_channel(value: int) -> bool:
	return value >= MIN_CHANNEL and value <= MAX_CHANNEL


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(&"stateful")
	if item == null:
		item = get_parent() as WorldItem


## True while the handset can hear and talk: charged, not thrown away, and not in the hands of the dead.
func is_live() -> bool:
	if item == null or not is_instance_valid(item) or item.state == WorldItem.State.CONSUMED or item.dormant:
		return false
	return battery > 0.0


## Whether somebody carries it (not lying on the ground or in the dock).
func is_carried() -> bool:
	return item != null and item.state == WorldItem.State.HELD


func holder_peer() -> int:
	return item.holder_id if is_carried() else 0


func set_channel(value: int) -> void:
	if not is_channel(value) or value == channel:
		return
	channel = value
	channel_changed.emit(channel)


## What a checkpoint stores: the channel and the battery. Nobody is talking after a reload.
func get_state() -> Dictionary:
	return {"channel": channel, "battery": battery}


func set_state(saved: Dictionary) -> void:
	var saved_channel: Variant = saved.get("channel", channel)
	if (saved_channel is int or saved_channel is float) and is_channel(int(saved_channel)):
		set_channel(int(saved_channel))
	var saved_battery: Variant = saved.get("battery", battery)
	if (saved_battery is int or saved_battery is float) and is_finite(float(saved_battery)):
		battery = clampf(float(saved_battery), 0.0, 1.0)
	transmitter = 0


## Plays voice that came over the radio from this handset's speaker. Frames are stereo 16-bit-derived floats.
func play_voice(frames: PackedVector2Array) -> void:
	_ensure_speaker()
	if _playback == null or frames.is_empty():
		return
	_last_rx_msec = Time.get_ticks_msec()
	var heard: PackedVector2Array = _radio_fx.process(frames, (_speaker.stream as AudioStreamGenerator).mix_rate)
	_playback.push_buffer(heard.slice(0, _playback.get_frames_available()))


## True for a moment after voice came in (the HUD lights "RX").
func is_receiving() -> bool:
	return Time.get_ticks_msec() - _last_rx_msec < 400


func _ensure_speaker() -> void:
	if _speaker != null:
		return
	WalkieHub.ensure_bus()
	var stream: AudioStreamGenerator = AudioStreamGenerator.new()
	stream.mix_rate = float(Net.steam.voice_rate) if Net != null and Net.steam != null else 24000.0
	stream.buffer_length = SPEAKER_BUFFER_SECONDS
	_speaker = AudioStreamPlayer3D.new()
	_speaker.name = "Speaker"
	_speaker.stream = stream
	_speaker.bus = WalkieHub.BUS
	_speaker.unit_size = 5.0
	_speaker.max_distance = SPEAKER_REACH
	add_child(_speaker)
	_speaker.play()
	_playback = _speaker.get_stream_playback() as AudioStreamGeneratorPlayback
