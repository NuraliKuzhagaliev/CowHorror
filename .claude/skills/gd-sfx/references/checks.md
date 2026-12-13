# Reading the checks

`render` writes `check.json` and prints the flags; `check RENDER [--traits]` repeats it; `spectrogram` and `readout` look inside.
A flag means "listen here", not "wrong". A clean run does not make a sound good: the checks cannot hear. Mark a designed
exception instead of ignoring it: `"crackle": true` (isolated clicks on purpose), `peak_at` (the main event's time).

## Flags (check.json `flags[].kind`)
| kind | means | usual fix |
|---|---|---|
| `click` | a short spike above 3 kHz far over its surroundings | soften a layer's attack (env), lower a noise burst, or `crackle: true` if designed (grain, shards) |
| `seam` | a loop's end does not meet its start (after encoding too) | bed curves must start and end on the same value; Ogg needs the loop set in the engine, so a flag there is expected |
| `ending` | the file is cut while still audible | lengthen the layer or its env decay; a one-shot is auto-trimmed at -70 dB |
| `dc` | an offset in the signal | remove a very low sine or brown noise without `low_cut_hz` |
| `clipped`, `true_peak` | samples at full scale or inter-sample peaks over the ceiling | lower `gain_db`, `trim_db`, or `drive`; `level.limit_db` limits how much the limiter may take |
| `loop_halves` | one half of a loop is silent, or the halves differ in level (a swell or gap repeats each cycle) | add a quiet bed under the events (as the heartbeats do), or remove a fading whole-loop envelope |
| `buried_event` | an event in a loop barely rises over the bed in its own octave | raise the event, or lower or filter the bed in that band |
| `loop_level` | a loop is within a few dB of the loudest one-shot, so it will sit on top of the sounds played over it | give the loop a negative `trim_db` unless it should lead |
| `peak_at` | the first variant's loudest moment is not where `peak_at` says | move the layer or correct `peak_at` |
| `variant_level` | variants of one sound differ by more than 0.5 dB in loudness | they are matched when `level.target_lufs` is set (the horror set: none left); in `peak` mode they keep the spread of `vary.gain_db` and pitch, which is natural variation |
| `variant_timing` | the variants' main hit lands more than 20 ms apart after file start, so a repeated sound falls unevenly | line them up (a layer's `start`), reduce `time_pct`, or set `peak_at` |
| `stereo` | left and right are anti-correlated, so it may cancel in mono | check `pan` and `spread`; keep one-shots mono |
| `onset`, `band` | (category `ui` only) late start; most energy outside 150 Hz-5 kHz | not used by the horror set |

## Traits (`check --traits`)
`LUFS` (what the level step matched), `moment` (loudest 400 ms), `plr` (peak-to-loudness, dB; transients are 15-20),
`centroid` Hz (brightness), `flat` (0 tonal .. 1 noise), `active` s, `attack` ms, `decay` ms (20 dB fall), `small` (loss through
a laptop speaker: low sounds like a heartbeat read about -30 dB here, so give them a second harmonic or test on the target
hardware), `bands %` (sub / low / low-mid / mid / high-mid / high / air shares).

## Spectrogram and readout
- `spectrogram RENDER [--sound ID]` writes `RENDER/spectrograms/ID_01.png`: level on top, log frequency (20 Hz-20 kHz), time to the
  right. A creak is a rising comb of lines (stick-slip); a transient is a vertical stripe; a boom is a bright bottom band.
- `readout RENDER --sound ID [--from S --to S] [--view decay|compare --against OTHER]` prints octave bands over time, tonal lines
  and events. `--view decay` gives each band's decay time (what makes a material sound like wood, steel or glass).
- A tonal line near 50/100/150 Hz in a hum, or a band that dies at the muffled cut-off, confirms the design did what it says.

## What cannot be checked here
Whether it is scary, whether the footstep sounds like wood rather than a box, whether a loop is boring after a minute: the
user's ear decides. Hand over a render folder and a short list of what to listen for.
