# Sound and voice placeholders (SOUND_TODO)

Date: 2026-12-13. Built by reading the code and docs (`grep STUB`, `synth:`, `hit_metal`, `Sfx.play*`, `cue(`).
Nothing was downloaded. I cannot hear: every "what plays now" below comes from the code, not from listening.
Candidate pool = where to look under the project's licence rule (`gd-sfx-licensing`: CC0 first, record each file in
`assets/audio/CREDITS.md`). No specific third-party file has been checked for these events, so the pool says where to
search, not what to take. `assets/audio/SOURCES.csv` (the ship-gate record) does not exist yet: create it before a release.

## A. Marked STUB in code or docs

| File | Event | Plays now | Should be | CC0 pool / note |
|---|---|---|---|---|
| `game/ch3/tractor_horn.gd:32` | Tractor horn (ch3) | `slam_metal` played low | A real horn blast | Freesound CC0 filter "tractor horn", "truck horn"; own synth (gd-sfx) is possible for a flat air horn |
| `levels/ch3_hunt/ch3_hunt.gd:354-361` | Field rustle (something moves through the crop) | 12 soft `click` one-shots along the path | Foliage / corn rustle, a short loop with a fade | Freesound CC0 "grass rustle", "corn leaves"; OpenGameArt CC0 foliage packs |
| `levels/ch3_hunt/ch3_hunt.gd:375` | Phone buzz (ch3 lying phone) | `click` at pitch 0.5 every 1.4 s | Vibrating phone on a hard surface | Freesound CC0 "phone vibrate"; own synth (short buzz burst) |
| `game/ch4/farm_scares.gd:180-181` | TV turns on, the 2006 advert | `switch` at pitch 0.6; the advert is text only | Jingle + muffled voice-over, then static | Own synth or a CC0 jingle; the voice-over needs recording (also a picture, art pass) |
| `game/ch4/farm_scares.gd:232-233` | Siren after generator + 3 fuses | `engine_car` at pitch 0.45 for 5 s | An air-raid / farm siren, rising and falling | Freesound CC0 "siren", "air raid"; own synth (sweep) is feasible |

## B. Own synthesised placeholders (`SynthSounds`, `synth:` cues, generated WAVs)

| File | Event | Plays now | Should be | Note |
|---|---|---|---|---|
| `game/ch1/synth_sounds.gd` (`static`) | Radio / phone / tape static: `ch1_story.gd:418`, `ch2_story.gd:232`, `radio_set.gd:39`, `cutscene_library.gd:34,151` | White noise at 0.35 amplitude, 2 s | Radio static with tuning crackle and dropouts | CC0 "radio static", "white noise radio" |
| `synth_sounds.gd` (`chew`) | The thing eating at the radio / hum: `ch2_story.gd:304`, `radio_set.gd:96` | Noise gated 4 times a second | Wet chewing / crunching, organic | CC0 "chewing", "eating" (Foley) |
| `synth_sounds.gd` (`ring`) | Police landline rings: `ch2_police.gd:270` | Two sine tones with tremolo | Real bell telephone ring | CC0 "old telephone ring" |
| `synth_sounds.gd` (`dial`) | Dial tone after the chewing: `ch2_story.gd:305` | 425 Hz sine | Proper dial tone (fine as is; low priority) | Synth is acceptable here |
| `assets/audio/sfx/breathing_placeholder.wav` (`game/player/breathing.gd:3`) | Own breathing when tired | Generated noise | Breath loops (light, heavy, exhausted) | CC0 "heavy breathing" Foley; needs 2-3 intensity layers |
| `assets/audio/sfx/test_beep_placeholder.wav` | Not referenced by code | A test beep | Delete the file (dead asset) | |
| `assets/audio/sfx/cow_bell.wav`, `cow_bellow.wav`, `cow_breath.wav`, `cow_moo.wav` (`tools/make_cow_sounds.py`) | Zorka, herd cows, farmer's bell/bellow/breath slots (`farmer.gd:47-49`), Ch5 chase cow, Ch1 narrator | Math-made tones | Recorded cow, a real cowbell | CC0 "cow moo", "cow bell" (bell is simple); the bellow of the monster may stay processed synth |
| `assets/audio/sfx/farmer_hum.wav` (`tools/make_music.py`) | Farmer's hum (also his "bell" slot) | Math-made hum | A male hum / whistle, recorded or sung | Needs a person; CC0 "humming" is rare |
| `assets/audio/sfx/step_*.wav` (`tools/make_step_sounds.py`) | Footsteps per surface (concrete, grass, gravel, hay, metal, water, wood) | Math-made noise bursts | Recorded steps, 3-4 variants per surface | CC0 footstep packs (Kenney, OpenGameArt, Freesound); keep the surface names |

## C. Real CC0 sounds that stand in for something else (reuse)

| File | Event | Plays now | Should be | CC0 pool / note |
|---|---|---|---|---|
| `game/vehicles/vehicle.gd:549` | Car horn (60 m) and bike bell (25 m) | `hit_metal`, pitch 0.6 (car) / 1.6 (bike) | A car horn; a bicycle bell | CC0 "car horn", "bicycle bell" |
| `vehicle.gd:392` | Vehicle takes damage | `hit_metal` pitch 0.8 | Crunch / dent, scrape | CC0 "car crash", "metal crunch" |
| `vehicle.gd:399`, `ch5_chase.gd:241`, `ch5_finale.gd:180` | Wreck, ram by the cow, bridge impact | `slam_metal` | Heavier crash with glass and tearing metal | CC0 "car crash" layers |
| `game/ch5/ch5_car.gd:87`, `game/puzzles/generator.gd:113` | Engine / generator cough | `hit_metal` pitch 0.5-0.55 | Starter motor failing to catch, sputter | CC0 "engine fail start", "engine sputter" |
| `game/ch5/ch5_obstacle.gd:82` | Car hits an obstacle | `hit_metal` pitch 0.7 | Impact with the specific material (wood, cart) | |
| `game/ch5/ch5_finale.gd:143` | Bridge starts to groan (before Zorka) | `slam_wood` pitch 0.4, -10 dB | Timber creak and distant bellow | CC0 "wood creak", "bridge" |
| `ch5_finale.gd:197` | Zorka lands in the canal | `glass_break` pitch 0.4 | Large water splash | CC0 "big splash" |
| `game/ch5/ch5_ashes.gd:276` | Barn fire starts | `bang` pitch 0.6 | Whoosh of ignition, fire loop | CC0 "fire ignite", "fire loop" |
| `game/ch5/ch5_gate.gd:116, 121` | Gate opening; gate beep | `slam_metal` pitch 0.5; `click` pitch 2.0 | Motor gate rattle; electronic beep | CC0 "gate", "beep" |
| `game/ch5/ch5_charger.gd:135` | Battery charged | `switch` pitch 0.6 | Charge-complete tone | |
| `game/ch4/feeding_bell.gd:31` | Feeding bell rings (80 m) | `hit_metal` pitch 0.45 | A large iron bell | CC0 "bell", "dinner bell" |
| `game/ch4/colour_socket.gd:21` | Wrong fuse slot | `hit_metal` pitch 1.6 | Electric zap / spark | CC0 "electric spark" |
| `game/ch4/spark_plug_source.gd:45` | Plug clank | `hit_metal` pitch 0.8 | Metal-on-metal tool clank (acceptable) | |
| `game/ch3/ch3_fence.gd:162` | Fence panel cut | `hit_metal` pitch 1.4 | Wire cutter snip / twang | CC0 "wire cut", "fence" |
| `game/ch3/barn_door_leaf.gd:90, 103` | Barn door latches / slams | `slam_wood` pitch 0.6-0.8 | Heavy barn door (acceptable for now) | |
| `game/ch2/ch2_story.gd:290` | Hoofbeats on the roof, 8 hits | `hit_metal` pitch 0.5 | Hooves on a flat roof, gallop | CC0 "hooves", "horse gallop" |
| `game/ch2/hide_event.gd:261` | Visitor's footsteps | `hit_wood` pitch 0.45 | Heavy hoof steps on a wooden floor | |
| `game/ch1/campfire.gd:99, 115` | Branch thrown on; fire lit | `hit_wood`; `switch` pitch 0.6 | Wood drop; fire ignition and crackle loop | CC0 "campfire", "fire crackle" |
| `game/ch4/farm_scares.gd:181` | (see A) | `switch` | | |
| `game/puzzles/hint_nudge.gd:25, 28` | Hint nudge | `click` / `hit_wood` | Soft UI tick (fine) | |
| `game/death/death_director.gd:160` | Any player death | `hurt` (4 variants, shared by all characters) | Per-character pain / death, or a neutral death thump | Needs voice acting for the four characters |
| `game/monsters/zorka.gd:273` | Zorka snarl | `monster_snarl` (6 variants from a pack) | Her own signature growl | The pack is CC0 (Ogrebane); a custom layer on top is optional |
| `game/audio/sfx.gd` `SINGLE`: `engine_bike`, `generator`, `engine_car` | Loops | CC0 loops | Fine; `engine_car` also stands in for the siren (A) | |

## D. Voice

| Where | Event | Plays now | Should be | Note |
|---|---|---|---|---|
| `game/dialogue/dialogue_director.gd:15` (`res://assets/audio/voice/<character>/<id>.ogg`) | Every bark, story line and cutscene subtitle | Nothing: the folder `assets/audio/voice` does not exist, so every line is subtitle only | About 200 recorded lines per language (GDD, voice acting budget proposal) | Needs actors; AI voices need the Steam disclosure (see `gd-sfx-licensing`). Not a CC0 task |
| Ch1 Arman, Bekov, other NPC lines | Story dialogue | Subtitles only | Recorded | Same as above |

## E. Music

| File | Event | Plays now | Should be | Note |
|---|---|---|---|---|
| `assets/audio/music/lib/drone_cavern.ogg`, `chase_infestation.ogg`, `ambience_hall.ogg` | Drone, chase layer, barn ambience (`game/audio/music_director.gd`) | CC0 loops (credited) | Per-chapter ambience and a proper chase theme | Fine to ship; one drone for all chapters is thin |
| `tools/make_music.py` | Earlier math-made music | Replaced by the loops above | | |

## Not heard

All lines above are from code and file names. Nobody listened to the pitch-shifted reuses (pitch 0.4-0.6 can sound muddy or
fine; only an ear can say). The developer should listen to C first: car horn, bell, feeding bell, bridge groan.

## Кратко (RU)

Таблица всех заглушек звука: A (5 пометок STUB в коде), B (свои синтезированные: статика, жевание, звонок, дыхание,
звуки коров, шаги), C (CC0-звуки, которые заменяют другое: `hit_metal` вместо гудка, звонка, чихания двигателя и так далее),
D (голоса: папки `assets/audio/voice` нет, все реплики только субтитрами), E (музыка). Ничего не скачивалось; я не слышу
звук, поэтому звучание заменителей на слух не проверено. Пул CC0 указывает, где искать, а не конкретные файлы.

| `alarm_clock` ring (WorldItem._apply_ring_sound) | placed alarm clock | `hit_metal` pitched up, once a second | a real bell/alarm ring loop | CC0 pool: Freesound CC0 "alarm clock", Kenney |
