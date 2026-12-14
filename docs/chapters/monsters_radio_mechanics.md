# WP-D: monsters, walkie-talkies, fuse panels, tower light

Design note and status of package D of the new 4-chapter story. All numbers below are in code (constants named in
brackets); the tests assert them.

## 1. Authority

The host decides, clients replicate. Every request is `@rpc("any_peer", "call_local", "reliable")` and validated on
the host (`get_remote_sender_id()`: 0 or 1 is the host). Every reply is `@rpc("authority", "call_local", "reliable")`.
Nodes are built identically on every peer in `_ready`, so node paths are equal everywhere.

## 2. The cow (Zorka)

| Contract | Behaviour |
|---|---|
| `on_shot(from)` | staggers 2 s (`SHOT_STAGGER_SECONDS`) without fleeing, immune to the next shot 8 s (`SHOT_IMMUNE_SECONDS`), flinch RPC. During a script or while STUNNED/FLEE she only flinches. |
| `scripted_charge(point, speed, ignore_players)` | WINDUP 0.8 s with a bellow (only if `speed >= chase_speed`), then straight at `point`, then HOLD (state RECOVER), emits `script_reached`. Players in reach are shoved 2 m, input locked 1 s, camera trauma, never killed, unless `ignore_players` is false. |
| `release_script()` | goal = nearest living player, state ALERT. |
| `patrol_ring(centre, radius)` | patrols the edge: points on the ring with 3 m jitter every 9 m, stares inward 6 s, bellow every 60 s. |

`CowTable.for_chapter(chapter, players)` gives the per chapter and per player count numbers (no difficulty levels,
harder with more players): dispatch interval, pace, hearing, backstage pause. Chapters 2 (farmer), 3 and 4 have rows;
the rest are neutral. `MonsterDirector.cow_table()` caches it from `escalation.chapter` and the applied player count.

| | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| ch3 dispatch (s) | 20 | 18 | 16 | 14 |
| ch3 pace / hearing | 1 / 1 | 1 / 1 | 1.03 / 1.03 | 1.05 / 1.06 |
| ch4 dispatch (s) | 18 | 16 | 14 | 12 |
| ch4 pace / hearing | 1 / 1 | 1.02 / 1.03 | 1.05 / 1.06 | 1.08 / 1.10 |

These numbers are my own, to be tuned in play.

## 3. Light fear and the tower

`LightFearZone` (group `light_fear_zones`): radius 26 m, goals are projected to 28 m (`MARGIN`). Active only while the
tower is powered. A cow inside is driven out (FLEE to a point 40 m away), never chases a player inside, and her
velocity cannot go inward. `TowerPower` is ON, CUT or RESTORED; RESTORED is permanent ("never goes dark again") and
is saved. `TowerSite.build(parent, centre, with_boundary)` makes poles with floodlights, a `LitArea`, the zone, the
power and a ground glow; `with_boundary` draws the 26 m ring for debugging.

## 4. Fuse panels and the line

Three `FusePanel`s (door latch, 0.5 s hold switch, relay dial) and one `LineSync`.

- Window: all three switches ON within 2.0 s (`LineSync.WINDOW`); 2.0 s exactly still succeeds, a tick later trips.
- A trip switches every panel off, clears all relays, cuts the line for 10 s (`RESET_SECONDS`), and the cow goes to
  look at the arc (noise 30 m). Retries are unlimited.
- Solo: the dial sets a relay of 10-240 s in steps of 5 s (`TimeRelay`). `LineSync.solo_plan(total, walks)` gives
  the times for a walker (A 240, B 145, C 65 on the real map). The dial has a line monitor listing the relay of every
  panel so a lone player can read what is left and set the next one to match.
- Noises: latch 6 m, switch 10 m, relay tick 3 m, arc 30 m.
- Saved: latch and ON per panel; relays and half done syncs are cleared on reload; `solved` is kept.

## 5. Walkie-talkies

- `WalkieUnit` (child "Walkie" of the item, saved): channel 1/2, battery, transmitter, docked.
- `WalkieHub` (`/root/WalkieHub`) is the single RPC root: `request_channel`, `request_transmit`, replies for
  channel, transmit, batched sync and scripted lines. It also creates the "Radio" audio bus (high and low pass).
- `VoiceChat` sends voice as before; the walkie key (B) records while down, and on every received chunk the hub copies
  the voice to handsets of the same channel in range (`MAX_RANGE` 600 m, static grows from 450 m). A handset within 8 m
  of the talker is skipped (it would echo; normal 3D voice stays). Below 10 % battery the speech breaks up.
- Battery: 40 min of talking, standby costs nothing, a powered dock charges 1 %/s. A talking handset and each one that
  hears it crackle 6 m every second (noise).
- `WalkieDock`: 4 handsets on channel 1 and a spare on channel 2 (for the call in the story).
- `WalkieNet.broadcast(tree, channel, line_id)` plays a scripted line (subtitle within 10 m) on every live handset.
- `WalkieHud`: channel, battery bar, TX / RX / idle lamp. Sounds: `tools/make_radio_sounds.py` synth, 9 WAVs.

## 6. Decisions and weak points

- The dock holds one spare handset on channel 2 (my reading of the spec).
- The radio bus is built at run time, not in project settings.
- Restore of a unit is best effort: the unit must exist before the level restore.
- Everything audio is unheard by me; every sound is synthesized and needs the developer's ear.
- Voice network behaviour (two real machines, Steam voice) is not verified here; see the report.

## 7. Tests

`test_monster_tables`, `test_zorka_script`, `test_lightfear_zone`, `test_walkie_net`, `test_panel_line`, plus the
contract tests. Screenshots: `captures/wpd_panel.png`, `wpd_dial.png`, `wpd_zone.png`, `wpd_zone_off.png`,
`wpd_walkie.png` (lab scene `tools/capture_wpd.tscn`).
