---
name: gd-sfx-licensing
description: "Use when adding, downloading or shipping any third-party sound or music in a commercial Godot game: licence rules (CC0 default, CC-BY credit, no NC or Sampling+), the credits/sources record, and the BLOCKED/CHECK/CLEAR gate before a Steam release."
---

# Sound licensing for a paid Steam game

Not legal advice; a record that lets you answer "where did this file come from and may it ship" for every file. Licence
terms change: write down the date you read them. Needs no network and no keys.

## Rules

| Licence / source | Commercial game | What to do |
|---|---|---|
| Own work (synth from `gd-sfx`, own recording) | yes | row `own`; nothing owed |
| CC0 (Freesound CC0 filter, Kenney, OpenGameArt CC0, VSCO 2 CE / VCSL instrument samples) | yes | default choice; credit is not required but this project gives it anyway |
| CC-BY | yes | credit the author, title, link and licence in the game's credits; keep the row |
| CC-BY-SA | risky | share-alike can reach derivatives; avoid, or ask first |
| CC-BY-NC, "Sampling+" (old Freesound) | NO | never use in a game sold for money |
| No licence shown, "free to use", ripped from a game or film, BBC Sound Effects archive | NO | treat as unknown: replace it |
| Sonniss GDC bundles and paid packs | per EULA | read it: usually fine in a game, not for re-sale as sounds |
| AI-generated audio | check | Steam wants disclosure of pre-generated AI content that ships; procedural synth is not AI. ElevenLabs on a paid plan (Starter and up include commercial use, read 2026-12-18): row licence `ai-elevenlabs`, the gate lists it under "disclosure owed" |

- A re-encoded, trimmed, layered or pitched copy is still a derivative: the source licence and credit carry through.
- Prefer CC0, so no credit page is needed. Take CC-BY only for a sound you cannot find as CC0.
- A Freesound preview (lossy MP3/OGG from the API) is not a master: download the original file from the sound page.
- Do not recreate a named film's or brand's signature sound.

## Getting sounds without any script

1. Freesound: search, then filter Licence = Creative Commons 0, check the licence line on the sound's own page (the
   filter can lag), download the original. Needs the user's own login; never ask for or paste their password.
   An API key (`FREESOUND_API_KEY`) is optional and only for bulk work; read it from the environment, never from chat or files.
2. Kenney (kenney.nl) and OpenGameArt: take the CC0 packs; on OpenGameArt read the licence of the single asset.
3. Put every download in its own folder outside the game project first, convert, then copy the finished file in.

## The record (`assets/audio/SOURCES.csv`, one row per shipped file)

`file,licence,author,source_url,retrieved,notes` - `file` relative to `assets/audio`; `licence` one of `own`, `cc0`, `cc-by`,
`cc-by-sa`, `cc-by-nc`, `sampling+`, `unknown`; `retrieved` is an ISO date; `notes` says what was done (trimmed, looped, mixed).
`assets/audio/CREDITS.md` stays the human-readable table (used as, source page, author, one line saying the licence and the
retrieval date); regenerate it from the CSV when rows change. For CC-BY the credits table must also reach the player
(in-game credits screen or the Steam page).

## Ship gate

```
python -I <skill>/scripts/ship_gate.py assets/audio/SOURCES.csv --audio-dir assets/audio
```

- **BLOCKED** (exit 2): an NC or Sampling+ row, an unknown or unrecognised licence, or an audio file on disk with no row.
  Fix: replace the file or find its real source. Do not ship.
- **CHECK** (exit 1): a row without `source_url` or `retrieved`, or a share-alike file. Fill it in or decide, then rerun.
- **CLEAR** (exit 0): every file has a known commercial-safe licence and a source. Also confirm CC-BY credits are in the game.

Run it before a release build and after every audio import. The script only reads the CSV and lists the folder.

## Related

- `gd-sfx`: own synthesized sounds (row `own`).
- `gd-audio-system`: playback, buses, spatial sound.
- `gd-assets-pipeline`: importing audio into the project.
