# Audio pass (branch `feat/audio-pass`, 2026-12-16)

The developer's complaints: sounds and voice effects sound strange and unnatural, footsteps are too loud, the bicycle
sounds like a motorcycle. This pass audits every sound source, replaces the footsteps and the bicycle, fixes the
radio and voice chain, sets up the bus mix and adds the cow monster's sounds (`CowSfx`, not wired in yet).

**Nobody has heard any of this yet.** Claude cannot hear: everything below was checked with loudness numbers,
spectrograms and tests. Section 8 lists what the developer should listen to.

How the numbers were made: `python tools/audio_measure.py assets/audio` (ffmpeg + NumPy). **M.max** = the loudest
400 ms window, K-weighted as in ITU-R BS.1770, in LUFS (short one-shots are measured whole); **TP** = true peak, dBTP.
Pictures: `python tools/audio_spectrogram.py OUT.png FILES...`. Everything new is rebuilt by
`python tools/make_audio_pass.py` (steps, bike, cow, level) from the CC0 sources in `audio_source/cc0/` (gitignored;
where to get them is in `assets/audio/CREDITS.md`).

## 1. Audit: every sound source (before this pass)

Level = the file's M.max plus the `volume_db` in code. "3D" = `unit_size` / `max_distance` in metres (inverse distance;
the default `max_db` is +3 dB, so anything closer than `unit_size` was boosted up to +3 dB).

| Source (code) | File(s) | File M.max / TP | Code dB | Bus | 3D | What was wrong |
|---|---|---|---|---|---|---|
| Footsteps (`footstep_emitter.gd`) | `sfx/step_*.wav`, 1 per surface | -13.6 (gravel) to -22.6 (wood) / -2.4 to -4.4 | linear_to_db(radius/5): crouch -12, sprint +6; own -12 | SFX | 3 / 25 | Synthetic white-noise bursts (22 kHz, energy flat to 12 kHz: hiss, not steps); one file per surface so every step identical; ±12 % pitch (chipmunk spread); sprint +6 dB; as loud as monster snarls; heard 25 m away |
| Bicycle (`vehicle.gd` → `Sfx.make_loop("engine_bike")`) | `sfx/lib/engine_bike.ogg` (CC0 "motor sound effect", 0.69 s loop) | -16.3 / -4.4 | -6, pitch 0.75-1.9 with speed | SFX | 5 / 45 | It is a motor. A bicycle has none |
| Car engine (same) | `sfx/lib/engine_car.ogg` (CC0 racing-car loop, 0.44 s) | -13.9 / -4.4 | -6, pitch 0.75-1.9 | SFX | 5 / 45 | Pitch 1.9 at top speed screams; no tyre sound |
| Vehicle one-shots (`VehSfx`) | `sfx/vehicles/*.wav` (own synth) | jack -7.7, crank -9.6, glug -10.1, slurp -14.4; `dry_click` TP **+0.2 (clips)** | 0 | SFX | 4 / 10-40 | Up to 14 dB hotter than everything else; one file clipped |
| Walkie voice (`walkie_unit.gd`) | Steam voice PCM pushed raw | (live) | 0 | Radio → Voice | 5 / 14 | Only HP 380 / LP 3400 Hz, 6 dB/oct, resonance 0.5 (a peaky "tin can"); no level control: loud talkers hit the generator at full scale; no compression, no hiss; Voice bus had no limiter, Master none either → clipping |
| Radio one-shots (`WalkieSfx`, `walkie_hub.gd`) | `sfx/radio/*.wav` (own synth) | squelch -14.6/-16.0, static_burst -13.5, trip_buzz -11.9 (TP -0.1) | -4 to -14 | Radio / SFX | 4 / 8-60 | Squelch and static ~8 dB louder than the voice they frame; `trip_buzz` at 0 dBTP |
| Voice chat (`voice_chat.gd`) | Steam voice | (live) | 0 | Voice | 10 / 30 | No effects on the Voice bus: rumble, uneven level, clipping possible (3D `max_db` +3) |
| Dialogue (`dialogue_director.gd`) | `assets/audio/voice/` (does not exist) | - | - | Voice | 4 / - | Nothing plays yet (subtitles only) |
| Music drone / chase (`music_director.gd`) | `music/lib/*.ogg` (CC0) | -21.4 / -22.7 | ×0.5 / ×0.7 | Music | flat | Fine; Music bus had no base level under SFX |
| Barn ambience (same) | `ambience_hall.ogg` | -19.9 | ×0.6 × hall | **SFX** | flat | On the effects bus: the effects slider moved it, and RoomReverb reverberated a bed that already has room in it |
| Monster snarl (`zorka.gd`, others) | `sfx/lib/monster_snarl_*` (CC0 Ogrebane) | -14.8 to -20.1 | -2, pitch 0.55 | SFX | 4 / 45 | Fine as a layer; not a signature sound |
| Cow / farmer slots (`zorka.gd`, `farmer.gd`, `herd_cow.gd`) | `cow_*.wav`, `farmer_hum.wav` (own synth) | -10.1 to -18.4 | varies | SFX | 6-8 / 45-50 | Math-made tones; not scary (replaced by `CowSfx` once wired in) |
| Doors, hits, glass, bangs, clicks (`Sfx.play_at`) | `sfx/lib/*.ogg` (CC0) | -18 to -30 | -10 to +6 | SFX | 4 / 12-90 | Usable; slams quiet (-22 to -24) and compensated in code |
| Lamp buzz (`flickering_lamp.gd`) | `sfx/synth/lamp/*` (own) | -36 | +4 | SFX | per lamp | Fine |
| Own breathing (`breathing.gd`) | `breathing_placeholder.wav` | -15.7 | -24 to -4 | SFX | flat | Placeholder noise (player code, not this pass) |
| Radio set static (`radio_set.gd`) | `SynthSounds` static | (generated) | -26 to -14 | SFX | 3 / 18 | Placeholder (story code, not this pass) |

## 2. Footsteps

- **Files:** `assets/audio/sfx/steps/step_<surface>_<1..6>.wav`, 7 surfaces × 6 variants, mono 48 kHz. Built from real CC0
  recordings: Kenney "Impact Sounds" (`footstep_concrete/wood/grass/snow/carpet`, tin and metal impacts) and TinyWorlds'
  steps (wood, stone, leaves, gravel, mud), layered per surface (gravel = heel + crunch + gravel grit; metal = heel +
  tin ring; water = soft step + mud + own synthesised splash and bubbles; hay = carpet thud + dull crunch + leaves).
  Levelled to -24 LUFS (metal -22.5, grass -25.5, hay -26).
- **`FootstepBank`** (`game/audio/footstep_bank.gd`) holds the rules: a variant never twice in a row; ±5 % pitch and
  ±1.5 dB per step; gait offsets crouch -9, walk -2, sprint +2 dB; own steps -9 dB; landing +2, fall +5 dB at pitch 0.9.
- **3D:** `unit_size` 2 m, `max_db` 0 (no more +3 dB boost close up), silent at 8 m (crouch), 12 m (walk), 15 m
  (sprint and landings). Two players take turns, so a quick step does not cut the last one off (changing a player's
  stream stops what it plays, so `max_polyphony` alone would not do it).
- **Trigger:** still one step per stride of distance walked (0.65 / 0.9 / 1.25 m), not a timer, so steps follow the real
  pace on every peer (animation events would only fire on peers that run the animation). Noise radii for monsters are
  unchanged (gameplay, not loudness).

Effective loudness (file M.max + code dB + distance gain, LUFS; own steps at 1.6 m from the ears):

| Surface | Own walk | Own sprint | Other player 4 m, walk | Other player 4 m, sprint |
|---|---|---|---|---|
| concrete | -28.4 → -35.9 (-7.5) | -22.4 → -31.9 (-9.5) | -21.9 → -32.9 (-11.0) | -15.9 → -28.9 (-13.0) |
| metal | -25.2 → -33.9 (-8.7) | -22.7 → -29.9 (-7.2) | -18.7 → -30.9 (-12.3) | -16.2 → -26.9 (-10.8) |
| gravel | -20.3 → -35.1 (-14.8) | -16.6 → -31.1 (-14.6) | -13.8 → -32.2 (-18.3) | -10.1 → -28.2 (-18.1) |
| wood | -30.8 → -35.4 (-4.6) | -25.6 → -31.4 (-5.8) | -24.3 → -32.4 (-8.1) | -19.1 → -28.4 (-9.3) |
| grass | -28.4 → -37.0 (-8.6) | -19.5 → -33.0 (-13.5) | -21.9 → -34.0 (-12.1) | -13.0 → -30.0 (-17.0) |
| hay | -28.6 → -37.0 (-8.4) | -19.7 → -33.0 (-13.3) | -22.1 → -34.0 (-11.9) | -13.2 → -30.0 (-16.8) |
| water | -24.9 → -35.0 (-10.1) | -21.8 → -31.0 (-9.2) | -18.4 → -32.0 (-13.6) | -15.3 → -28.0 (-12.7) |

Mean change **-11.5 dB** (range -4.6 to -18.3: gravel was by far the loudest before, wood the quietest; all surfaces
are now within 3 dB of each other). Spectrograms: `docs/audio_pass/steps_before.png` (flat noise to 12 kHz) and
`steps_after.png` (a heel thud with the body below 2 kHz, the surface on top).

## 3. Bicycle and car

The bike no longer has a motor. `Sfx.make_loop("engine_bike" | "engine_car")` now returns a **`VehicleRideSound`**
(`game/audio/vehicle_ride_sound.gd`), so `vehicle.gd` is unchanged: it still calls `play()`/`stop()` and writes
`pitch_scale`; the ride sound runs after it each physics tick (priority 10) and sets its own layers from the
vehicle's `speed` and `max_speed` (or from its own movement).

| Bike layer (own synthesis) | When | Level | Pitch |
|---|---|---|---|
| `bike_tyres_loop` (2 s, dark rumble 50 Hz-4 kHz + grit) | rolling > 0.3 m/s | -26 → -6 dB with speed | 0.85 → 1.2 |
| `bike_freewheel_loop` (1 s, 20 pawl ticks, modes 3.3/5.2/7.6 kHz) | coasting (speed falling) | -20 → -9 dB | speed / 5 m/s, 0.45-1.6 (9-32 ticks/s) |
| `bike_chain_loop` (1 s, chain patter + pedal knock twice per turn) | pedalling (speed not falling) | -22 → -12 dB | crank turns per second (one per 5.5 m) |
| `bike_rattle_1..3` (mudguard and chain slap) | vertical jolt on a bump, every ≥ 0.35 s | -4 to 0 dB | ±5 % |

Levels move at most 90 dB/s (no clicks); after `stop()` the ride sound is silent, so a restart fades in. Pedalling is
read from the speed (holding forward keeps it rising or at the top; letting go, drag and brakes make it fall), so it
works on every peer from the replicated speed. Known limit: when the speed falls while forward is held (entering a
slower surface, pushing into a wall) the freewheel ticks for that moment. A jump of more than 5 m in one tick
(respawn, reset) is neither speed nor a bump.
Car: the CC0 engine loop now spans pitch 0.8-1.35 (was 0.75-1.9) and -8 → -2 dB with speed, with the tyre loop
under it at pitch 0.6-0.85. `docs/audio_pass/bike_before_after.png`: the old motor (broadband buzz to 16 kHz)
next to the new layers.

Other vehicle one-shots were re-levelled (M.max before → after): jack -7.7 → -22.0, crank -9.6 → -18.0,
glug -10.1 → -22.0, slurp -14.4 → -22.0, dry_click -14.4 → -24.0 (TP +0.2 → -9.4, no longer clips),
rummage -18.1 → -22.0, cough -22.5 → -24.1, shot -16.9 → -16.2 (TP -1.3), ratchet -22.4 → -23.7, reload -24.8 → -26.3
(the last four are held by their peak ceiling).

Left for the transport chat (not in this branch's files): the bike bell still plays `hit_metal` at pitch 1.6 and the car
horn `hit_metal` at 0.6 (`vehicle.gd` `_play_signal`).

## 4. Voice and radio

- **Voice bus** (`AudioMix`): high-pass 90 Hz (12 dB/oct) against rumble and handling noise, compressor 2.5:1 above
  -18 dB (attack 5 ms, release 150 ms, +3 dB make-up) for an even level, hard limiter at -2 dB. Nothing on the bus
  colours the tone, so the voice stays natural.
- **Radio bus** (sends to Voice): high-pass 300 Hz and low-pass 3.2 kHz at 12 dB/oct with low resonance (0.35, was
  6 dB/oct with 0.5: the peaky edges were the "tin can"), overdrive (drive 0.22, -3 dB after), compressor 6:1 above
  -22 dB (1 ms / 90 ms, +4 dB): the dense, slightly gritty sound of a real handheld.
- **`RadioVoiceFx`** (`game/audio/radio_voice_fx.gd`, one per handset, called from `WalkieUnit.play_voice`). The
  packets already carry `WalkieNet`'s static (more with distance), so it adds no hiss of its own. It tracks that
  static floor and measures the voice above it, so the automatic gain (toward RMS 0.16, fast down, slow up,
  ×0.25-×5) holds in pauses instead of pumping the static up; the gain glides across each packet (no step at packet
  edges); a soft saturation replaces hard clipping; a 35 ms crackle comes about every 2 s. Tests (through the real
  `band_limit` → `with_static` chain): a 1.4× full-scale shout comes out with peaks below 0.75; a quiet talker is raised;
  100 packets of pure static leave the gain where it was.
- Radio one-shots re-levelled to sit under the voice: squelch on/off -16.0/-14.6 → -22.0, static burst -13.5 → -22.0,
  trip buzz -11.9 → -20.0 (TP -0.1 → -8.2), crackle -24.7, dial/relay ticks -24.0, switch clack -22.4, arc -18.5.
- **Master** has a hard limiter at -1 dB: however many sounds pile up, the output does not clip.

## 5. Cow monster: `CowSfx` (not wired in; the monster chat does that)

`game/audio/cow_sfx.gd`, `class_name CowSfx`, static functions, local playback (the host sends the event, every peer
calls these). One-shots free themselves, never repeat a variant twice in a row, cap at 12 at once, return their
`AudioStreamPlayer3D` (null when crowded or outside a tree). All on the SFX bus with `area_mask = 1` (4.7 zones).

| Call | What it is | Variants | unit / reach (m) | File M.max |
|---|---|---|---|---|
| `CowSfx.play_idle(pos, volume_db = 0.0)` | a wet huff through the nose, a low grumble, a lick of the lips, a faint 36 Hz throb | 4 | 3 / 18 | -24 |
| `CowSfx.play_alert(pos, volume_db = 0.0)` | a snort, a chest thump, a choking bellow rising 55 → 120 Hz into a growl, a pitched-down snarl | 3 | 6 / 35 | -18 |
| `CowSfx.play_transform(pos, volume_db = 0.0)` | 4.5 s: bone cracks speeding up (25 → 120/s), flesh tearing, a stretched groan diving 95 → 40 Hz, a 33 Hz throb that speeds up like a heart, chewing | 2 | 8 / 45 | -16 |
| `CowSfx.play_roar(pos, volume_db = 0.0)` | the big one: a distorted roar at 50-76 Hz opening from "oo" to "aa", a snarl an octave down inside it, sub-bass 32-34 Hz with harmonics | 3 | 12 / 70 | -14 |
| `CowSfx.play_chase_loop(node, volume_db = 0.0)` | 4 s seamless loop on `node` (follows it, fades in 0.8 s): two heavy wet breaths, a low growl bed, a 34 Hz throb twice a second, a scrape. A second call returns the same loop | 1 | 8 / 40 | -20 |
| `CowSfx.stop_chase_loop(node)` | fades the loop out in 1.2 s and frees it (safe to call twice or with null) | - | - | - |
| `CowSfx.play_kill_hit(pos, volume_db = 0.0)` | the kill: a heavy body blow (Kenney thuds), a burst of crushed bone, a wet bite and two chomps, a snarl | 3 | 4 / 25 | -13 |

Files: `assets/audio/sfx/cow/cow_<event>_<n>.wav` and `cow_chase_loop.wav` (loops on import via its `smpl` chunk).
How they are made (`tools/make_audio_pass.py`, `build_cow`): a formant growl (jittery pulse train with vocal-fry
tremolo through moving vowel resonances, driven into saturation), sub-throbs (31-36 Hz with 2nd and 3rd harmonics so
small speakers carry them), wet crunch (bright 1-4 ms cracks over dark resonant squishes), chewing (a sliding resonance
per bite, cracks, saliva clicks), a stick-slip scrape, plus the CC0 Ogrebane snarls pitched down, the own `cow_bellow`
/ `cow_moo` pitched down and saturated, and Kenney body thuds. `docs/audio_pass/cow.png` shows all six.

Suggested wiring for the monster chat: idle every 6-12 s while wandering; alert on the switch to investigate; roar on
the switch to chase, then `play_chase_loop(self)` while hunting and `stop_chase_loop(self)` when she gives up;
transform at the S-stage changes; kill hit from the death director at the victim's position. Keep the bell.

## 6. Buses and mix (`game/audio/audio_mix.gd`, `class_name AudioMix`)

```
Master  (hard limiter -1 dB)
├─ SFX        base 0 dB     world and objects; RoomReverb adds its reverb here in the barn
├─ Ambience   base -3 dB    beds and room tone (MusicDirector's ambience loop moved here from SFX)
├─ Music      base -5 dB    the score: pieces for moments, and the hunt (section 9)
└─ Voice      base 0 dB     HP 90 Hz, compressor, limiter -2 dB
   └─ Radio   base 0 dB     HP 300, LP 3200, overdrive, compressor 6:1
```

`Settings.apply()` calls `AudioMix.ensure_buses()` (idempotent: never duplicates a bus or an effect) and sets each bus
to base level + slider (`linear_to_db`, 0 = muted). A new **Ambience volume** slider is in the settings menu
(`SET_VOLUME_AMBIENCE`, EN "Ambience volume", RU "Громкость окружения") and saved as `volume_ambience`.

## 7. Checks

- `tests/test_audio_pass.gd`: 31 tests (variant choice, gait and own-step levels, jitter limits, reach, every file
  present, mono and looping where it should; bike layers by speed, pedalling vs coasting in a simulated ride, a vehicle
  whose speed arrives in steps, silence after stop, no rattle or speed from a teleport, the car's engine and tyres, level
  smoothing; radio soft clip, automatic gain through the real static chain, gain glide; bus layout, effects, idempotence, the ambience
  slider; cow files, no repeats, chase loop start/stop/fade). Full GUT suite: see the report of this pass.
- Ship gate: `assets/audio/SOURCES.csv` (new, one row per file, 149 files) → `ship_gate.py` CLEAR.
- An independent review (QA agent) found two failing tests, the gain pumping the static, the footstep cut-off, the
  level left after stop, the teleport rattle and inexact cow credits; all are fixed and covered by the tests above.
  Not tested: two footsteps overlapping in the running game (the emitter needs a full player).
- Loudness of every file before and after: run `python tools/audio_measure.py assets/audio`.

## 8. What the developer must listen to

1. **Footsteps** on every surface, walking, sprinting, crouching, your own and a friend's: are they natural, quiet
   enough, still clear enough? Gravel, hay and water are layered (most likely to sound odd). Water's splash is synthetic.
2. **The bicycle**: rolling, coasting (freewheel ticks), pedalling (chain), bump rattles. Is it a bicycle now?
3. **The car** at idle and top speed (pitch range 0.8-1.35).
4. **Walkie-talkie** with a friend: does it sound like a radio, not a tin can? Is the static between words right (it
   is `WalkieNet.with_static`)? Are the crackles too frequent (`RadioVoiceFx.CRACKLE_PER_SECOND`)?
   Does a shout crunch nicely or distort badly? **Voice chat** without the radio: natural, even, no clipping?
5. **The cow sounds** (play the WAVs in `assets/audio/sfx/cow/` on headphones and on speakers): scary or silly? The
   roar's distortion and the transform's length are the first things to tune.
6. **The mix** in a chase: music under the cow, steps under everything, voices on top.

## 9. Silence, the score and the menu (2027-01-01, branch `feat/jan-sound`)

The owner after playing: very dark music at the most fitting moments; nothing may sound all the time ("on the farm you constantly hear the
cow being tortured"); tension is silence, and then something sharp that nobody saw coming.

### What never stopped

Measured with `tools/audio/sound_curve.tscn` (five minutes of one place through the movie writer, every speaker at the ear four times a
second) and drawn by `tools/audio/sound_curve.py`. "Quiet" is a half second under -45 LUFS.

| Place | Middle level, before / now | Quiet, before / now | Longest quiet, before / now |
|---|---|---|---|
| farm, yard, standing | -27 / -39 LUFS | 0 / 22 % | 0 / 28 s |
| farm, yard, walking | -25 / -33 LUFS | 0 / 0 % | 0 / 0 s |
| farm, house, walking | -25 / -31 LUFS | 0 / 2 % | 0 / 3 s |
| station, standing | -25 / -32 LUFS | 4 / 9 % | 3 / 12 s |
| road by the river, walking | -26 / -34 LUFS | 0 / 8 % | 0 / 8 s |
| at the tree after the tape | -25 / -31 LUFS | 0 / 0 % | 0 / 0 s |
| hunted on the road | -10 / -13 LUFS | 0 / 0 % | 0 / 0 s |

Pictures: `docs/audio_pass/quiet_farm.png`, `docs/audio_pass/quiet_road.png`.

On the farm these went on by themselves, in this order: the drone of the score (100 % of the time), the night bed and the wind (100 %), the
wire ends (350 cracks in five minutes), the farmer's presence drone (67-92 %, heard over 30 m), her bell (80 to 130 clanks), his whistle
(15 to 19 times), her far call from two sources at once. And one fault: **fully changed, she changed again at every physics step of a hunt**
(`Zorka._update_combat`): `cow_transform`, 4.5 s of bones and groans, was started anew for as long as she ran.

### What changed

| Sound | Before | Now |
|---|---|---|
| The change into the tentacle form | started at every step of a hunt | once |
| Her bell, unseen | 4-9 clanks, 4-10 s of nothing | 2-5 clanks, 75-190 s of nothing; 12-26 s only for somebody at the edge of her corn: a warning |
| Her calls, unseen | silence x2.5, and `DreadDirector` called as well | silence x7, and she alone calls |
| `DreadDirector` | every 35-80 s | every 80-210 s, first after 45 s |
| Wire ends | each cracks every 1.6-7 s, heard over 45 m | each **flashes** as often as before; one flash in 45-220 s cracks, heard over 26 m |
| Farmer: presence drone / murmurs / whistle | 30 m / 11-24 s / 9-40 s | 13 m / 28-75 s / 24-62 s (by the parts in the truck, as before) |
| Heads in the shed | moo at a noise, every 20 s | every 60 s |
| Night bed | 0 dB | -6 dB, and -14 dB more under a roof |
| Broken lamps, shut fridges | -4 dB | -9 dB |
| Insects at night | bed -2 dB, single ones -9 dB | -8 dB, -13 dB |
| Thunder of the chase in the steppe | up to +3 dB at the ear: alone it held the whole mix at the limiter | -6 dB at most near her |

What still goes on by itself: the night bed and the wind (lower, ebbing, and sinking in a lull), the insects by the river and in the steppe, a
lamp's buzz within a few metres. Who walks hears his own steps, so "quiet" stays near 0 % there. At the tree after the tape there is no lull:
the story has the word in that phase (`QuietDirector.who_has_the_word` says what keeps one away).

Two faults found on the way. `AudioMix.set_hush` compared with `is_equal_approx`, so a crumb of a scare's hush stayed for the rest of the
evening: with the lulls and the score built on it, neither came again after the first scare. And a piece that had ended began again before the
engine said that it was over.

### Lulls: `game/audio/quiet_director.gd`

The host picks the moment, every peer plays it: the Ambience and Hum buses sink by 30 dB (`AudioMix.set_lull`, separate from a scare's
hush), within about five seconds, for 10-40 s; on the farm every fourth lasts 60-85 s. 55-200 s lie between two. In four of ten, and never in
two running, there is one single sound, after 45 to 80 % of it, from behind or beside somebody: iron, a chain, a knock, a bell, a breath, a dry
stalk, water, wings, something dragged, a drop, a board (`SOUNDS`, by place in `OF_PLACE`). No lull within 20 s of a scare, a hunt, a scene, a
line or a piece of music, and any of these ends one that is on. Who joins in the middle has the rest of it.

### The score: `game/audio/music_director.gd`

There is no drone any more. Each piece comes once an evening; the host tells it, every peer plays it, and it goes as soon as a scare has its
silence, somebody hunts, the locusts come or a scene wants none. Lines and voices push it down by 7 dB.

| Piece | When | Length |
|---|---|---|
| `menu` | behind the main menu, round and round; 9 dB lower in the lobby | 126 s, circular |
| `ride` | the ride after the bridge (`RiversideStory.TO_SKIP`) | 80 s |
| `tape` | after the tape at the tree (`SteppeStory.PHONE`), gone before she is seen | 65 s |
| `farm` | the first sight of the farm (`FarmsteadStory.LOOK`) | 60 s |
| `basement` | when the night goes on after Arman was seen | 90 s |
| `caught` | carried off on his shoulder; only who is carried hears it | 19 s |
| `hunt_b_<far, near, close>` | somebody hunts the player at this machine: three layers in step, by distance (45 m to 6 m). Nothing says that she is merely near | 30-34 s, circular |
| `card` | a chapter's card: one blow | 11 s |
| `ending` | the last screen | 112 s |

`tools/make_score.py` composes them from recorded instruments only (VSCO 2 CE and VCSL, CC0; tools and room: `tools/score_kit.py`). The first
score had a piano, a low tone, a heart, drops and a whistle made of sine waves, stems by ElevenLabs Music, and a tune one could hum; the owner
called that sound cheap, and all of it is gone. Lengths, moments and levels are as they were. There is no tune any more. An old upright is
struck a few times in a piece, a little too low; the rest is basses and soft cellos that lean on each other, a big drum rolled until it is no
drum, a gong slowed to the wall of a barn, bells too far off to be sure of, bowed metal, a chain, and the room. The menu is at its loudest for a
few seconds at a time, and the faint room under it never stops. Nothing generated is left in `music/score`, so no terms but CC0 bind it.

One recording by ElevenLabs Music (`music_v1`, 2027-01-01) is still in four single sounds (`sfx/quiet/iron_far_1` to `_3`, `sfx/menu/start`):

- `s_metal`: "Solo sound stem for a horror film score, nothing else playing: bowed rusty metal, a waterphone, a bowed cymbal and a heavy chain scraped with a bow. Long thin shrieking and groaning tones with long silences between them, cold, real, acoustic. No drums, no beat, no synthesizer, no melody."

Terms, read on https://elevenlabs.io/music-terms that day: the Starter plan allows commercial use online and offline except film, TV, radio and
"Studio Games". A game is an "Indie Game" and not a Studio Game while it has earned under $500,000 since its release and its developer under
$1,000,000 with games in the last financial year. **Whoever owns the game has to watch that**; above it, 60 days to change the plan or take the
music out. Steam wants the generated parts named in the content survey.

Against the rejected hunt (`judge`: how regular the blows are, and roughness):

| | rejected | caught | menu | basement | farm | ride | tape | card | ending |
|---|---|---|---|---|---|---|---|---|---|
| Beat, was | 0.42 | 0.29 | 0.09 | 0.16 | 0.19 | 0.31 | 0.18 | 0.37 | 0.18 |
| Beat, now | | 0.11 | 0.04 | 0.09 | 0.14 | 0.16 | 0.11 | 0.15 | 0.09 |
| Roughness, was | 0.34 | 0.32 | 0.34 | 0.33 | 0.40 | 0.42 | 0.33 | 0.52 | 0.33 |
| Roughness, now | | 0.61 | 0.49 | 0.43 | 0.51 | 0.45 | 0.42 | 0.58 | 0.47 |

### Being hunted: b, the strings, chosen by the owner out of three (`tools/make_hunt.py`)

The owner threw the first one away: not frightening, cheap, and a sound that fits neither darkness nor a chase. Measured, it had a blow every
0.91 s (likeness 0.42 from one to the next: a dance beat), its layers were one recording cut into bass, middle and treble, so nearer was only a
filter that opens, a line of notes ran through it, it had no hole, and its heart was a sine wave. In the new ones nothing is synthesised and
nothing generated: recorded skins, strings, brass, stone and metal (VSCO 2 CE and VCSL, CC0), slowed down until they are too big, without a grid
(likeness 0.05-0.11), nothing above 5 kHz, all in one large dark room. Only that room is computed. `MusicDirector.HUNT_IS` chooses.

| | Far | Near | Close |
|---|---|---|---|
| a, the heart and the iron | bass drums like a heavy, stumbling run that gains on them | big drum, gong and anvil slowed until they are walls and doors, a rubbed skin | hind feet, more iron, her breath (brick on brick and a didgeridoo) |
| b, the strings | basses, falling weights, tuba and trombone that push from below | cellos and violas that climb for ever, a gong that swells | violins, bows that break, brass torn upwards |
| c, almost silence | one bowed low note, a heart of 38 beats a minute | as many beats between: 76 | twice as many again: 152, a breath, and one scream of strings in half a minute |

The heart of `c` gets faster in these three steps, not smoothly.

### The menu: `game/audio/menu_sounds.gd`

One sound for what happened on the camcorder's screen, whatever it was done with: `move` (the wheel, four takes), `open`, `back`, `choose`,
`refuse` (a line that cannot be had, an empty address), `start` (the tape is pulled in, and behind the glass a hook swings on its chain).
Main's click stays for every other button.

`game/audio/menu_haunt_sounds.gd` answers to what goes wrong in the picture behind it (`MenuHaunt`): a drop, the bulb that gives way and
catches again, something wet that goes by before the lens from the left to the right, a tear in the tape. While the light is out the piece of
the menu is 14 dB lower. The figure makes no sound.

### Nobody has heard any of this

Measured: loudness, peaks (all under -1 dBTP), seams, spectra, the longest picture as a piece begins (under 21 ms, no longer than before it).
To be judged by ear: whether the menu piece tires, whether the strings sound like strings, which hunt it shall be, whether a
breath behind somebody is understood as one, and whether the farm is too quiet now.

## Кратко (RU)

Аудит всех источников звука (таблица в разделе 1). Шаги: настоящие CC0-записи (Kenney, TinyWorlds), 6 вариантов на
каждую из 7 поверхностей, без повторов подряд, разброс питча ±5 % и громкости ±1,5 дБ, громкость зависит от походки,
свои шаги тише на 9 дБ, слышны на 8-15 м; в среднем тише на 11,5 дБ. Велосипед: мотор убран, вместо него слои
(шины, щелчки свободного хода при накате, цепь при педалировании, скрипы, дребезг на кочках), всё от скорости; у машины
сужен диапазон питча и добавлены шины. Рация и голос: на шине Voice срез низа, компрессор и лимитер; на шине Radio
полоса 300-3200 Гц без резонансных пиков, лёгкий овердрайв и компрессия; принятый голос проходит автоусиление, мягкое
ограничение и редкий треск (шум эфира уже даёт `WalkieNet`, автоусиление его не раскачивает). Горячие звуки транспорта и рации выровнены, клиппинг убран. Корова: новый класс `CowSfx`
(рёв, тревога, превращение, погоня, убийство, покой) из синтеза и CC0-слоёв, в код коровы не подключён. Шины: Master
(лимитер), SFX, Ambience (новый слайдер), Music, Voice, Radio. Ничего не прослушано: список того, что нужно послушать,
в разделе 8.

**1 января 2027 (раздел 9).** Постоянный гул убран, музыка теперь событие: девять пьес на девять моментов. На ферме ничего не звучит без
причины: колокольчик, зов коровы, искры проводов, бормотание и свист фермера в несколько раз реже; найдена ошибка, из-за которой звук
превращения коровы запускался заново на каждом шаге погони. Раз в одну-три минуты мир сам затихает на 10-40 секунд (на ферме иногда дольше
минуты), чаще всего без продолжения, иногда с одним звуком. У меню свои звуки видеокамеры и своя мрачная пьеса. На слух не проверено ничего.
