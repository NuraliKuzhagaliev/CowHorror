# WP-B Tape: camcorder, recording, scoring, gallery, playback, upload

> **Кратко (RU).** Реализованы M2-M6 из NEW_MECHANICS: камера Армана (видоискатель, запись, зум, NightShot, батарея), оценка клипа
> по кадру/размеру/видимости/свету/устойчивости (`ClipScorer`), лента с кадрами-стоп, галерея, сцена `tape_playback`, телевизор
> полиции и ПК с очередью отправки, вердикты. Хост принимает решения и сам семплирует запись 5 Гц; владелец камеры только
> просит. Звуки синтезируются в коде и никем не слышаны.

## Design note (what, who decides, numbers)

| Part | Class (file) | Decides |
|---|---|---|
| Maths | `ClipScorer` (pure) | M3 factors, 3 s window, x1.3 action bonus |
| Camera state | `CamState` (pure) | battery 1,200 s, idle 25 %, NightShot +25 %, charge 1 %/s, zoom 1..10x (8 steps) |
| World query | `TapeSampler` | Filmables in frame, 3 rays, lit by `LitArea` / flashlight 18 m 30 deg / group `headlights` 35 m 40 deg / burning flare 8 m |
| Recording | `TapeRecording` | samples to clip, headline = best quality x weight |
| Net + list | `TapeLog` (Main child "TapeLog") | host rules, rpcs, stills exchange, clips in flag `tape` |
| Stills | `TapeStills` | PNG header + size + 24 KB checks, files under `user://saves/tape/` |
| Input glue | `CamcorderTool`, `PhoneVideoTool` | owner's peer only |
| UI | `TapeViewfinder`, `TapeGallery`, `TapePlaybackView`, `TapeUploadPanel`, `TapeDraw` | local |
| Screens | `TapeScreen` (police TV, PC), `TapeDock` | host |
| Playback | `TapePlayback` (scene `tape_playback`) | all peers build the same script |
| Verdict | `TapeVerdict` | police 220, military 300 / 75 |

Authority. The owner asks (`ask_record / ask_view / ask_zoom / ask_night / ask_delete`); the host validates in `host_*` (owner of a living
player, the camcorder (or phone) is the held item, not seat 0 of a vehicle, battery > 0, cap 24, phone 4 per phone). Refusals are keys
`TAPE_MSG_*` sent to the owner. The host samples at 5 Hz from the holder's view; zoom, NightShot, battery, recorder are replicated
(`_apply_camera`, reliable, 1 Hz while the battery changes). A recording ends on stop, empty battery, death, drop, leaving a seat to
drive, disconnect, level change (holder gone). Stills: the host asks the owner for slots 0 (start), 1 (new best), 2 (strongest action),
a last one at the end (slot 3); the owner sends up to 4 PNGs at the end (<= 24 KB, <= 160x120, header read before decode); the host writes the
files, broadcasts them and adds the clip after the PNGs arrive (3 s wait, then without stills). Clips <1 s or with no scoring subject are not kept
(`TAPE_MSG_EMPTY`; a flag entry needs a score to survive `SaveData.clean_clip`). The first clip under quality 20 shows `TAPE_HINT_CLOSER`.

Decisions that differ from or add to NEW_MECHANICS (all [D]):
- The camera's vertical FOV is `vfov(hfov/zoom)` of a 4:3 frame (38.6 deg at 1x) so the screen height is the 4:3 frame; the viewfinder pillarboxes the sides.
- Viewfinder down while recording scores 0 (the camera hangs at the side).
- Gallery navigation is A/D or arrows, not the wheel (the wheel would change the held item; Inventory polls it). The player is `input_locked` while it is open.
- Arman's scripted clip cannot be deleted.
- Headline category = best quality x weight (ranking in `top_uids` follows it).
- At most 8 capture requests per clip, 1 per second.
- Battery state is not saved (a reload restores a full battery to every peer only through the host's live state; not part of the checkpoint).
- Charging: a camcorder carried by a player seated in a car with `engine == RUNNING`, or within 0.8 m of a powered `TapeDock` (group `tape_docks`).
- Playback shows the stills that exist, sharing the 5 s equally; a clip with none shows "no signal" static.
- Upload: 15 s per clip while `TapeScreen.is_powered()` (a `power_check` Callable set by the level), progress replicated every 1 s, Label3D "Monitor" on the screen.

State tables.
Camcorder: STANDBY (view down) -> aim -> VIEW_UP -> LMB -> RECORDING -> LMB / end -> VIEW_UP. View down + LMB = gallery. N toggles NightShot, wheel zooms (view up).
TapeScreen: IDLE -> hold E 2 s with camera -> (TV) playing -> `shown`; (PC) panel -> Send -> uploading -> `upload_done(uids, convinced)`.

What could break: a stale `ChapterDirector` (clips read from its flag); stills of a restored save are read from disk on the host only
(clients get them when the host publishes them or a peer joins); a hostile PNG header is rejected before decoding; no real-peer test was run.

## Contracts for other packages
- WP-C: add each headlight `SpotLight3D` to group `headlights`; `Vehicle.engine == Vehicle.EngineState.RUNNING` charges the camera.
- WP-H: place `TapeScreen(UPLOAD_PC)` with `power_check`, a `TapeDock`; WP-G: `TapeScreen(POLICE_TV)`, read `TapeLog.score()` after `shown`.
- WP-E: `TapeLog.add_scripted_clip(ARMAN_TAPE, 35, stills)` (up to 4 `Image`s, any size).
- Item `res://game/items/data/camcorder.tres` (primitive model `camcorder_model.tscn`, key item, node "Tally" is the red light).

## Sounds (synthesised in `TapeSounds`, no files, no licences; NOBODY HAS HEARD THEM)
beep_start, beep_stop, whirr (defined, not yet played), click, static, modem (defined, not yet played), low_battery (defined), ding (defined).
Played: start/stop beeps on every peer, click (gallery, playback start), static (playback stills).

## Tests
`test_tape_scorer.gd` (16), `test_tape_state.gd` (19), `test_tape_record.gd` (27), `test_tape_ui.gd` (16) plus the existing `test_tape_log.gd`.
Lab: `levels/test/tape_lab.tscn`; tour: `godot --path . res://levels/test/tape_lab.tscn -- tour OUT_DIR`.
