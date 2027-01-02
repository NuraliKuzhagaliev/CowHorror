# Sound and music credits

Everything below is CC0 (public domain dedication) as stated on each OpenGameArt page when it was
downloaded on 2026-12-12. Credit is not required; it is given anyway. The files were converted
(mono, Ogg Vorbis, normalised, loops cross-faded) by `tools/import_sfx.py`.

| Used as | Source page (opengameart.org/content/...) | Author |
|---|---|---|
| door_open, door_close, door_creak_* | various-sound-effects | see page |
| door_locked, door_unlock | door-lock-sounds | see page |
| hit_wood, hit_metal, keys, slam_wood, slam_metal | 100-cc0-metal-and-wood-sfx | rubberduck |
| glass_break | glass-break | TinyWorlds |
| engine_car | racing-car-engine-sound-loops | see page |
| generator | generator-loop | see page |
| monster_snarl | monster-sound-effects-pack | Ogrebane |
| hurt | hurt-sound-effects | see page |
| bang | 25-cc0-bang-firework-sfx | rubberduck |
| click, switch | 51-ui-sound-effects-buttons-switches-and-clicks | Kenney |
| music/lib/ambience_hall | abandoned-passages-horror-ambience-loop | congusbongus |

Where the table says "see page", the page lists the uploader; the licence line there read CC0.

Downloaded on 2026-12-16 for the audio pass (docs/AUDIO_PASS.md), CC0 as stated on each page:

| Used as | Source page | Author |
|---|---|---|
| sfx/steps (all surfaces, layered), cow alert and kill hit thuds | https://kenney.nl/assets/impact-sounds ("Impact Sounds", CC0) | Kenney |
| sfx/steps (wood, concrete, grass, gravel, hay, water layers) | https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud | TinyWorlds |

The Kenney files were taken from a CC0-1.0 mirror of that pack (github.com/Boyquotes/kenney-impact-sounds-for-godot,
file names unchanged), because kenney.nl only offers the zip behind a button. Before release, download the original
zip from kenney.nl once and check the files match (same names; the licence is CC0 either way).

`assets/audio/SOURCES.csv` holds one row per shipped file (licence, author, source, date, what was done); check it with
`python -I .claude/skills/gd-sfx-licensing/scripts/ship_gate.py assets/audio/SOURCES.csv --audio-dir assets/audio`.

Own work, synthesised by `tools/make_audio_pass.py`: the bicycle (`sfx/vehicles/bike_*`: tyres, freewheel, chain,
rattles), the splash of the water steps, and the cow monster (`sfx/cow/`), whose layers also use the CC0 `monster_snarl`
(Ogrebane) and Kenney thuds listed above.

The farmer's hum and the cow sounds are our own, made by `tools/make_music.py` and
`tools/make_cow_sounds.py`.

The flickering lamp sounds (`sfx/synth/lamp/`: buzz loop, stutter, tick, dying) are our own, synthesised from the JSON in `audio_source/lamp/` with the gd-sfx tool (no third-party recordings).

The crows of the slaughterhouse roof (`sfx/synth/crows/`) are our own too, from `audio_source/crows/crows.json` (2026-12-22).

`sfx/whistle.wav`: the friend's tune behind the tree, synthesized for this project (2026-12-16); no third-party source.

Generated with ElevenLabs sound effects (`eleven_text_to_sound_v3`, paid plan) on 2026-12-20 for the cow's voice
(docs/COW_VOICE.md): `sfx/ai/cow_roar_1..3`, `cow_breath_1..2`, `cow_step_1..5`, `cow_moo_3..5`, `cow_far_4`. Prompts and
cutting: `tools/make_cow_voice.py`. Steam asks for AI content to be disclosed.

The flat tyre and its repair (`sfx/vehicles/tyre_hiss|tape_rip|pump_stroke.wav`): our own, synthesised by
`tools/make_repair_sounds.py` (2026-12-22); no third-party recordings.

From the project's artist: `map_v15/*.wav` (nine drafts; the artist's README says they are synthesised by code, see
docs/reference/artist_v15) and `dream/*.wav` (made by their `make_audio_v25.py`). `map_v23/*.wav` (nine drafts),
`papers/*.wav` (five rustles) and the camera, phone, radio, flashlight, can and Arman's clips in `sfx/items/` came unchanged with
the packs of 2026-12-25. Those packs hold scripts that synthesise files of these names (`make_audio.py`, `make_audio_v20.py`),
but no licence: their rows say `unknown` and the ship gate says BLOCKED until the artist has confirmed them.

Every other sound generated with ElevenLabs (things, steps, the farmer, the corn, Arman's cries) has its row, with the script that
holds its prompt, in `SOURCES.csv`.

## The score, the silences and the menu (2027-01-01)

`music/score/*` is composed for this game by `tools/make_score.py` and `tools/make_hunt.py` from recorded instruments of two sample
libraries by Versilian Studios, both CC0 1.0 (licence files read on 2027-01-01): VSCO 2 Community Edition
(https://github.com/sgossner/VSCO-2-CE) and VCSL (https://github.com/sgossner/VCSL): an old upright piano, double bass, cellos, violas,
violins, tuba, trombone, didgeridoo, bass drums, big drum, ocean drum, gong, tubular bells, bowed cymbals, struck metal, brake drum, anvil,
chain and scraped brick. Nothing in it is synthesised or generated.

`sfx/quiet/*` and `sfx/menu/*` are own synthesis by `tools/make_quiet_sounds.py`, but for `quiet/iron_far_1` to `_3` and `menu/start`: they are cut
from a recording of bowed metal generated with ElevenLabs Music (paid plan); its prompt and terms are in `docs/AUDIO_PASS.md` section 9.

## The cards and the notebook (2027-01-03)

`sfx/dread/*` (a new objective, a hint, the book and what breathes in it) are cut from takes generated with ElevenLabs sound effects (paid
plan) and layered with own synthesis by `tools/make_dread_sounds.py`, which holds the prompts.
