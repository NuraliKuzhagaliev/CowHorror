---
name: gd-audio-system
description: "Audio in Godot 4.7 for a 3D horror game - bus layout and settings sliders, AudioStreamPlayer3D spatial sound and attenuation, pooled one-shot SFX, footsteps per surface, reverb zones, adaptive music layers, 3D voice chat via AudioStreamGenerator, and the 4.7 area_mask default change. Use when adding or mixing sound, music or voice."
---

# Audio system (Godot 4.7, 3D)

Project context: buses SFX / Voice / Music are created at runtime by `Settings`; `game/audio/sfx.gd` plays named one-shots (doors, impacts, glass, flashlight clicks, engines that follow speed, generator hum, monster snarl, death grunt); `MusicDirector` fades a chase layer in with the local player's tension; `RoomReverb` adds reverb on the SFX bus while the barn exists; Steam voice is played in 3D from the character (10 m to 30 m). Noise for monsters comes from the **gameplay noise system**, not from audio playback. Related skills: gd-event-bus, gd-resource-pattern, gd-save-load, gd-tween-animation, gd-multiplayer-basics.

## 1. Nodes
| Node | Use |
|---|---|
| `AudioStreamPlayer` | non-positional: music, UI, stingers, own heartbeat/breath |
| `AudioStreamPlayer3D` | everything in the world: footsteps, doors, monsters, voices |
| `AudioListener3D` | only if the listener must differ from the camera (`make_current()`) |
By default the current `Camera3D` is the listener. In this project the world renders inside a `SubViewport`: enable `audio_listener_enable_3d = true` on that SubViewport or 3D sound is silent (the project's architecture notes this). With several viewports only one listener per viewport is active.

`AudioStreamPlayer3D` properties (4.7 defaults): `unit_size` 10.0 (distance for 0 dB at inverse-distance model), `max_db` 3.0, `max_distance` 0.0 (0 = no cutoff; set it for cheap culling), `attenuation_model` inverse distance (also INVERSE_SQUARE, LOGARITHMIC, DISABLED), `panning_strength` 1.0, `attenuation_filter_cutoff_hz` 5000 and `attenuation_filter_db` -24 (distance low-pass), `max_polyphony` 1, `doppler_tracking` off, `emission_angle_enabled` false, `volume_db` / `volume_linear`, `pitch_scale`, `bus`, `autoplay`, `area_mask`. `play(from_position = 0.0)` starts on the next physics frame; signal `finished`.
- **4.7 change:** the default `area_mask` is 0 (disabled). `Area3D.audio_bus_override` reverb/muffle zones no longer affect players left at the default: set `area_mask = 1` (layer 1) on players that should react (and give the `Area3D` its layer).
- Tune `unit_size` per sound class: footsteps ~3, doors ~6, monster ~12, gunshots/bangs ~20, with `max_distance` ~ 3-4x unit size so far sounds are free.
- Use mono files for 3D sources (stereo does not spatialise). Keep SFX 16-bit 44.1/48 kHz WAV (short) and OGG for music/long ambience; set loop in the **import** settings of the stream, not on the player. MP3 has encoder padding; avoid for timing-critical SFX.

## 2. Buses and settings
Layout: `Master` -> `Music`, `SFX`, `Voice` (and optionally `Ambience`, `UI`). Effects: `Compressor`/`HardLimiter` on Master (the old `Limiter` is deprecated), `Reverb` on SFX (zone dependent), `LowPassFilter` for muffling (hiding in a locker, behind doors, underwater), `AudioEffectCapture` on a muted bus for microphone input.
```gdscript
func set_bus_volume(bus_name: StringName, linear: float) -> void:
    var idx := AudioServer.get_bus_index(bus_name)      # -1 if missing
    if idx < 0:
        return
    AudioServer.set_bus_volume_linear(idx, clampf(linear, 0.0, 1.0))   # linear sliders; 0 = silent
    AudioServer.set_bus_mute(idx, linear <= 0.001)

func create_bus(bus_name: StringName, send_to: StringName = &"Master") -> int:
    var idx := AudioServer.get_bus_index(bus_name)
    if idx >= 0:
        return idx
    AudioServer.add_bus()
    idx = AudioServer.bus_count - 1
    AudioServer.set_bus_name(idx, bus_name)
    AudioServer.set_bus_send(idx, send_to)
    return idx
```
- `AudioServer.set_bus_volume_linear` / `get_bus_volume_linear` exist (4.x) and avoid dB conversion bugs; otherwise `linear_to_db()` (never give it 0: -inf).
- A misspelled bus name on a player silently falls back to `Master`. Keep bus names in constants.
- Persist volumes and the mic mode in `user://settings.cfg` (`ConfigFile`), apply at startup. Settings sliders apply immediately.
- Effects: `AudioServer.add_bus_effect(idx, effect)`, `get_bus_effect(idx, i)`, `set_bus_effect_enabled(idx, i, bool)`. Muffle by enabling a low-pass and tweening its `cutoff_hz` (see gd-tween-animation) rather than switching abruptly.
- Compressing the mix: duck Music by 6-10 dB when a monster is near or dialogue plays (tween the bus volume), not by lowering individual streams.

## 3. One-shot SFX with a pool
Creating a node per sound churns; keep a pool of `AudioStreamPlayer3D`s and reuse the first free one.
```gdscript
class_name Sfx extends Node3D

const POOL_SIZE: int = 24
var _players: Array[AudioStreamPlayer3D] = []
var _next: int = 0

func _ready() -> void:
    for i in POOL_SIZE:
        var p := AudioStreamPlayer3D.new()
        p.bus = &"SFX"
        p.area_mask = 1                 # 4.7: default is 0
        add_child(p)
        _players.append(p)

func play_at(stream: AudioStream, pos: Vector3, unit_size: float = 4.0, pitch_variation: float = 0.05) -> void:
    var p := _players[_next]
    _next = (_next + 1) % POOL_SIZE     # steals the oldest if all busy
    p.stream = stream
    p.global_position = pos
    p.unit_size = unit_size
    p.max_distance = unit_size * 4.0
    p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
    p.play()
```
- Vary pitch (+-5 %) and pick a random variant from an array to avoid machine-gun repetition; `AudioStreamRandomizer` does both in a resource (`add_stream`, `random_pitch`, `random_volume_offset_db`) and `AudioStreamPolyphonic` plays many streams on one player (`get_stream_playback()` -> `play_stream`).
- Load streams via `preload`/a registry keyed by name; a test should check every name has a file (the project does).
- Sounds attached to moving things (monster, car) are children of that node so the position follows; fire-and-forget sounds use the pool at a world position.

## 4. Multiplayer audio
- Audio is local presentation: the host or acting peer sends one event ("door X opened", "bottle shattered at P") and every peer plays it locally. Never stream audio by RPC except voice.
- Noise that wakes monsters is emitted separately on the host (`NoiseSystem.noise_made`), with radii from the design table; do not derive it from audio volume.
- Footsteps: each peer plays steps for remote bodies from replicated movement (speed > threshold, on a footstep timer driven by distance travelled), surface from the floor's `surface` metadata or a physics material lookup; crouch steps are quieter and shorter in range.
- Dead players hear everyone; living players do not hear the dead (route by listener state).
- Voice: capture on the owner, send compressed packets by RPC (Steam Voice via GodotSteam in this project), decode and push into an `AudioStreamGenerator`:
```gdscript
var _playback: AudioStreamGeneratorPlayback

func _ready() -> void:
    var gen := AudioStreamGenerator.new()
    gen.mix_rate = 24000.0              # match the decoded voice sample rate
    gen.buffer_length = 0.2             # seconds; larger = more latency, fewer underruns
    stream = gen
    play()                              # AudioStreamPlayer3D
    _playback = get_stream_playback()

func push_pcm(frames: PackedVector2Array) -> void:    # stereo frames, x = left, y = right
    if _playback.can_push_buffer(frames.size()):
        _playback.push_buffer(frames)
```
  Use the host-measured loudness only for monster hearing, keep `VoiceChat` out of the SFX bus (own `Voice` bus with its own slider), and apply distance attenuation through the 3D player (10 m to 30 m). Underruns (crackles) mean `buffer_length` is too small or packets arrive late: add a small jitter buffer.

## 5. Adaptive music
- Layers: `AudioStreamSynchronized` (stems that play in sync; set each stem's volume to fade layers in, e.g. drone, tension, chase), `AudioStreamInteractive` (clips with beat-aligned transitions between states), `AudioStreamPlaylist` (sequences/shuffles).
- The project fades a chase layer in from the local player's tension (distance to monster, hunting states) per peer from replicated monster state; each peer decides alone, nothing is synchronised.
- Rules: fade with tweens over 0.5-2 s, never cut; keep layers phase-locked (same length and tempo, loop points set in import); leave silence on purpose (horror needs it).
- 4.7: `AudioStreamInteractive` supports resuming the destination clip from its previous position on a transition (`TRANSITION_TO_TIME_PREVIOUS_POSITION`).
- Music lives on a persistent node (child of `Main`, or an autoload) so level swaps do not restart it.

## 6. Reverb and zones
- A reverb/room effect on the SFX bus enabled while the player is in an interior (the project's `RoomReverb`). Use `Area3D` with `audio_bus_override = true` and `audio_bus_name` for local zones (needs players' `area_mask` set, see above).
- Muffled hiding: enable low-pass on SFX/Voice while hidden; cheap and effective.

## 7. Pitfalls
| Symptom | Fix |
|---|---|
| No 3D sound at all | SubViewport has no audio listener; no current camera/listener |
| Zones do nothing | 4.7 `area_mask` default 0 |
| Sound plays on the wrong bus | Misspelled bus name falls back to Master |
| Clicks and pops | No fade at sample edges; start/stop abruptly; use short fades |
| Footsteps in sync with nothing | Drive from distance travelled, not a fixed timer; ignore when not on floor |
| Everything is quiet far away | `unit_size`/`max_distance` too small; use inverse-distance with sensible values |
| Voice crackles | `AudioStreamGenerator.buffer_length` too small / dropped packets |
| Many identical sounds stack | `max_polyphony`, pool size, per-sound cooldowns (the bark limiter does one per 8 s per character) |
| Loop seam audible | Set loop offsets in import; export loop with zero-crossing edges |
