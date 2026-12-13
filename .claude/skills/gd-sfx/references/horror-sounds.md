# Horror and PS1 sound design notes

Source of the set: `recipes/horror_psx.json` (data only, seed 20060801). Synthesized sounds are a strong start for
rough, mechanical, low or abstract sounds (hum, heartbeat, growl, stingers, impacts). Grounded organic sounds (breath,
real footsteps, doors, glass) are usually more convincing as recorded CC0 layered with a synthesized sub or tail:
see `gd-sfx-licensing`. The project already uses CC0 recordings for doors, glass and slams.

## Principles that the set follows
- Anchor each sound with 3 parts: a transient (what touched what), a body (the material's resonance: `modal`) and a tail
  (room, `chain.room`). Footsteps are dry (the game's reverb zones do the room); stingers and growls carry their own room.
- Dread lives in roughness: `tremolo` at 30-150 Hz on a saw or pulse sounds like growling; slower (15-25 Hz) like a creaking board.
- Low frequencies need harmonics: a 50 Hz boom is inaudible on laptop speakers; add a 100-150 Hz layer or `saturation`.
- Variants: footsteps 6, one-shots 3-5, with `pitch_cents` 90-220, `time_pct` 8-12, `gain_db` 1.5-2. In Godot use the
  `AudioStreamRandomizer` the export writes (no-repeat mode), plus a small `pitch_scale` jitter.
- PS1 dullness: `style.tilt_db` -2 and `eq.high_cut_hz` 9-12 kHz; avoid a bright top. The 48 kHz masters are downsampled by the
  engine, so the dull look is in the spectrum, not the sample rate.
- Muffled copies (through a wall, locker, hand): `sfxkit.muffled(sound, hz=650)`: `eq.high_cut_hz`, `tilt` -6 dB, -3 dB trim.
  Or do it live with a `LowPassFilter` on a bus (`gd-audio-system`); render muffled files only if the live filter is too costly.

## Loudness hierarchy (`level.mode: match`, target -16 LUFS plus `trim_db`)
jumpscare 0 > stinger -2 > door slam -4 > growl near -6 > door creak / glass -6..-8 > breath panic -12 > footsteps -13..-17 >
heartbeat -11..-12 > flashlight click -16 > ambience loops -20..-22 (integrated). Retune per mix; keep the order.
The jumpscare is limited by 2-5 dB (the limiter is allowed 6 dB): normal for a peaky hit, lower `level.limit_db` to keep more transient.

## The set (all rendered, measured, none auditioned by ear)
Footsteps `step_wood/concrete/dirt/metal` (6 each); `door_creak` (4), `door_slam` (4); `flashlight_on/off` (4); `heartbeat_slow`
(1.2 s loop, 50 bpm), `heartbeat_fast` (1.0 s loop, 120 bpm); `breath_calm`, `breath_panic`, `gasp` (4 each); `growl_near`,
`growl_distant`, `bellow_cow` (the monster cow), `stinger_swell_hit`, `jumpscare_hit`; `glass_shatter` (5);
`thrown_wood/metal/soft` (5); loops `amb_barn_night` (20 s stereo), `amb_room_hum` (12 s, 50 Hz mains), `amb_night_outside`
(18 s, wind and crickets); muffled copies of `step_wood`, `step_concrete`, `door_creak`, `growl_near`, `heartbeat_slow`,
`breath_calm`, `breath_panic`.
Rebuild or edit: copy the JSON, change layers, `validate`, `render --output NEW_FOLDER --sound ID` for a quick one.
Renders of the whole set take about 80 s (the `room` reverb dominates); a single sound takes seconds.

## Flags left in the render
`buried_event` on `heartbeat_slow`, `heartbeat_fast` and `heartbeat_slow_muffled`: false positive, each beat is the background of the other.
`door_creak_muffled` has `crackle: true`: the click check fired on a residue over 60 dB under the peak at the creak's end.

## Known weak points to listen for
- Breaths are filtered noise: the likeliest to sound like a hiss. Layer a recorded breath if it does.
- Door creak and cow bellow are saw/FM glides: pleasing as dread beds, may not read as wood or as a cow. Compare with the
  project's CC0 `door_creak_*` and `tools/make_cow_sounds.py` sounds.
- Footstep materials differ mainly in brightness and body; check them next to the project's own `step_*` sounds.
- `amb_night_outside` crickets are sine bursts with 36 Hz tremolo: tune `pitch` and burst times by ear.
