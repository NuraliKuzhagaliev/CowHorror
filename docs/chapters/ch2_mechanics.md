# Chapter 2 "The Police Station" - mechanics (graybox build)

Sources: `GDD.md` 8 (Ch2), 9.1, 9.7, 10, 10.1, 11 (P2-P4), 13, 14; `SCRIPT.md` 4, 8 (D2-1..D2-7), 10.
Code: `levels/ch2_police/ch2_police.gd` (world), `game/ch2/ch2_story.gd` (host beat machine), `game/ch2/hide_event.gd`
(the visitor), `game/ch2/ch2_rules.gd` (pure rules), `game/ch2/radio_set.gd`, `game/ch2/key_lock.gd`, `game/ch2/logger_deck.gd`.
**[D]** = my decision where the docs are silent. Seconds are host clock.

## 1. Layout (metres, x east, z south, floor y = 0, ceiling 3.2)

Post footprint x [-10, 10], z [-6, 6]. Front door in the south wall. Corridor z [-2, 0] runs the whole width.

| Room | Box (x, z) | Contents |
|---|---|---|
| Hall / duty room | [-10, 2] x [0, 6] | front door (gap x -5..-4), duty desk (-3, 3.4), desk key spots, landline, base radio table (-7, 0.9), duty locker + keypad (east wall x=1.7, z 4.5), roster board, hide spots: 2 lockers (west wall), under the desk |
| Chief's office | [2, 10] x [0, 6] | door from the corridor (gap x 5..6); locker note, notes D2-3/D2-5, walkie-talkie dock (2), district map |
| Archive | [-10, -3] x [-6, -2] | missing-persons folder D2-2, vet report D2-4, hide spot (locker) |
| Holding cell | [-3, 3] x [-6, -2] | bloody straw, small bell, bunk (hide spot under it) |
| Storage | [3, 10] x [-6, -2] | padlocked door (gap x 5..6), radio fuse on the shelf, evidence fridge (7.8, -4.4), evidence box with E2 |
| Yard (east) | x [10, 26] | back door (x=10, gap z -1.5..-0.5), dead payphone (16, 3), pole with the cut wire (22, -3) |

Spawn: (-4.5, 0.5, 24) on the street in front of the post; 4 bikes parked at z 22. Village: dark house boxes along the street.
The front door is closed and unlocked. Lamps: one `FlickeringLamp` per room, all lit at the start.

## 2. Beat table (host timeline `Ch2Story`)

| # | Beat | Trigger | What happens |
|---|---|---|---|
| 2.1 | ARRIVAL | level ready | Objective `C2_OBJ_PHONE`. First player in the hall: line `GRP_001`, bark EMPTY_PLACE (once). Cold tea, knocked chair (props). Landline E: "no dial tone" message + bark PHONE_DEAD |
| 2.2 | KEY | - | P2 below. Objective `C2_OBJ_TAPE` after the first player enters the hall |
| 2.2 | TAPE | desk unlocked, E on the logger | Section 4. Bark AFTER_TAPE 8 s after the end |
| 2.3 | RADIO | fuse in the radio | P3 below. Objective `C2_OBJ_RADIO` when the tape ends, `C2_OBJ_SEARCH` when the radio is heard |
| 2.4 | DOCUMENTS / LOCKER | any time | P4 below. Pistol hint on pickup: "LMB fires a flare". Walkie-talkie hint "B talks on the radio" |
| 2.5 | SCARES | section 5 | hoofbeats, payphone, cell, fridge |
| 2.6 | VISITOR | section 6 | scripted hide event |
| end | LEAVE | event done | objective `C2_OBJ_FARM`. The ride-out zone (z >= 46 on the street, riders only) completes the chapter: at once when everyone is in it, else 12 s after the first |

## 3. Puzzles

All values come from the seed (`SeedService.seed_value`) through `Ch2Rules` (pure, tested).

### P2 desk-duty key

| State | Rule |
|---|---|
| Key spot | `Ch2Rules.key_spot(seed)` = 0 jacket on the hook (-9.4, 1.3, 5.1), 1 desk tray (-3.4, 0.95, 3.1), 2 shelf behind the kettle (-9.3, 1.15, 1.0). The key item (existing desk key) is created only at that spot |
| Desk (`KeyLock`) | locked until E with the desk key in the hands/pockets: unlocks (key is kept: it is a ring). Wrong item or none: message "locked, needs the key". Unlocking reveals the logger deck, the duty log (D2-1) and the padlock key ring in the drawer (the same desk key opens the storage padlock too) **[D]** |
| Hints | 3 / 6 / 10 min: "look where an officer leaves keys", "jacket, tray, kettle shelf", "the key is at the spot named in `C2_HINT_KEY_3` (not named: the notebook line says the 3 places)" - the last hint states the exact spot |

### P3 base radio

| State | Rule |
|---|---|
| Fuse | radio fuse item in the storage room, behind the padlocked door; the storage door opens with the desk key (E, key kept) |
| Radio | `fused` false -> E: "dead, fuse blown". Fuse in (consumed) -> `fused`. Then E opens the dial (any player, other players can still move: the dial locks only its user) |
| Frequency | `Ch2Rules.FREQUENCIES = [148.250, 150.775, 152.400, 146.925]`; `radio_frequency(seed)` picks the index; the duty log prints it. Dial range 144.000..154.000, step 0.025 (buttons +-1, +-0.1, +-0.025) |
| Tuned right | `abs(f - target) < 0.0125`: the live sequence plays (section 4) |
| Wrong | static (pitch and gain vary with the distance to the nearest of the 4 options); decoy options play static only; no penalty, no lockout |
| Co-op | one reads the log (notebook), one tunes; solo does both. The dial state lives on the host |
| Hints | 3 / 6 / 10 min: "the radio is dead: a fuse", "storage room, the padlock key is on the duty ring", "tune to the patrol channel in the duty log" |

### P4 duty locker (4 digits)

| State | Rule |
|---|---|
| Officer | `Ch2Rules.officer_index(seed)` in 0..2; table K. Kasymov 14.03, M. Mukanov 09.07, S. Seitkali 22.10 (birthdays `DDMM`: 1403, 0907, 2210) **[D]** |
| Note | chief's office: "My locker = my birthday. - {initial}." with the chosen officer's initial |
| Roster | wall board in the hall lists the 3 officers with birthdays (D2-6) |
| Code | the birthday digits of the chosen officer (`Ch2Rules.locker_code(seed)`); `CodeLock` (5 wrong tries = 10 s lockout, existing) |
| Open | the locker door unlocks; inside: flare pistol + 3 flares (the chapter's whole flare budget) |
| Hints | 3 / 6 / 10 min: "the locker keypad wants a birthday", "the note names an initial; the roster board has birthdays", "enter the 4 digits DDMM of that officer" |

## 4. Timelines

**Tape (E on the logger, desk unlocked).** t=0 click, 1.5 `LOGGER` "Twenty-one ten.", 4.0 `BEK_001`, 13.0 `LOGGER`
"Twenty-one forty.", 15.0 `BEK_002`, 24.0 static, 26.0 `LOGGER` "Twenty-two oh five.", 28.0 `BEK_003` (whisper), 38.0 long low moo + hiss,
44.0 end (`tape_heard`). While playing, E again: message "already playing". Replay allowed after the end.

**Radio (tuned right).** t=0 static, 3 chewing (6 s), 9 cowbell, 13 heavy breathing very close (6 s), 20 `BEK_004` "...help... me...",
24 humming (8 s, `farmer_hum`), 33 click -> `radio_done`, bark AFTER_RADIO at 36. Re-tuning away stops the sound at once; it counts as done only
when the click was reached. The transmit lamp is dark (no transmit action exists).

## 5. Scares (non-lethal, once each; solo gets x1.5: the phone always rings, extra barks)

| Scare | Trigger | Rule |
|---|---|---|
| Hoofbeats | chapter time >= 150 s, a player inside the post, no UI open, visitor not started | 8 hits (`hit_metal`) from x=-9 to x=9 over 4 s at y=3.6, bark IMPOSSIBLE |
| Payphone | time >= 330 s, a player inside; rings for 20 s (a 1 s ring every 2 s, heard to 40 m) | `Ch2Rules.payphone_rings(seed, players)`: solo always, group 50% by seed. E picks up: 3 s chewing, then dial tone; solo-only bark ALONE |
| Cell | always there | straw with blood, small bell (E rings it once) |
| Fridge | E "Open" (first time) | meat bags with case numbers, bark GORE_MILD. The visitor later takes them |

## 6. The visitor (hide event). Non-lethal, scripted. No `Farmer` AI, not in group `monsters`, exempt from the Director

**Start.** `idle` -> `prep` when (`radio_done` AND locker open) OR chapter time >= 720 s, AND no player has a UI open, AND 6 s have passed since the
last puzzle completed. `prep` 4 s, then T0.

**Timeline** (seconds after T0; visitor speed 1.4 m/s, 0.7 m/s ducking in doorways **[D]**):

| T | Event |
|---|---|
| 0 | power cut: all lamps off, fridge hum and radio hiss stop; hint `C2_HINT_HIDE` "Something is coming. HIDE. [E]" |
| 3 | back door creaks open (`Door.monster_open`) |
| 6 | the visitor appears at the yard start (22, 0, -1): a huge dark silhouette (black material, 2.5 m), heavy steps every 0.9 s (3D, noise radius 0: no monster reacts) |
| ~14 | at the back door D (10, 0, -1): check point A |
| ~20 | storage door S, then the fridge F (7.8, 0, -4.4): check point B. Fridge light on 3 s, a grey arm is seen, the meat bags vanish (the `bags_taken` flag) |
| ~26 | leaves F. He re-reads who is hidden. Hidden players present: walks the route to the stop in front of the nearest hidden player's spot (straight-line distance from F, ties to the lower peer id), hint `C2_HINT_BREATH` "Hold [Space] to hold your breath", stands 4 s facing the spot, breathing. No hidden player: no stop |
| +4 | back along the route to D, check point C, out to the yard end (22, 0, -1), disappears |
| +5 | after he is gone: power returns, `FlickeringLamp`s on |
| +2 / +7 | `GRP_040` (whisper) / `GRP_041` [G]; solo `SOLO_041` at +2. At +7 objective `C2_OBJ_FARM`, `event_done` |

Total about 75 s with one stop; hard cap `EVENT_MAX = 120 s` (watchdog: the visitor vanishes, lights return, `event_done`).

**Exposed.** At each check point (A, B, C) a living, not-hidden player inside the post footprint (x -10.5..10.5, z -6.5..6.5) or within 6 m of
the visitor is *exposed*. If someone is exposed and fewer than 2 pauses happened: the visitor stops, turns towards the nearest exposed player
for 3 s while the lights flicker (the "mercy" of SCRIPT 2.6), then goes on. He never touches anyone (no collision, no damage).

**Nobody hides:** same timeline without the stop; with players in the post, the pause above. **Solo:** identical. **Closed doors on his route**
are opened by him (`Door.monster_open(from, true)`, even locked); doors stay open. **A player stuck in a spot:** the spot is a normal `HideSpot`, E leaves;
nothing locks him. **Disconnect:** the event reads the live player list at each check; zero players -> the timeline keeps running to the end.
**Spots full** (4 players, 5 spots): the extra player is exposed or goes outside (outside the footprint and > 6 m from him = safe).

**Why it cannot break:** the visitor's position is a pure function of the clock and the route list; no physics body; doors are forced open; the watchdog ends it.

## 7. Players, budget, checkpoint

| Item | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Lines | `_S` variants | `_G` | `_G` | `_G` |
| Payphone | rings | 50% by seed | 50% | 50% |
| Extra solo barks | yes | no | no | no |
| Hide spots needed | 1 | 2 | 3 | 4 (5 exist) |
| Walkie-talkies | 2 handsets | 2 | 2 | 2 (share) |

Budget: flares 3 + pistol 1 (locker), spare batteries 1 per player (a battery item per player spawns in the office, count = max(team, 1) **[D]**),
firecrackers 0. Checkpoint: only `cp2_0` (level index 5, at the spawn). Stateful nodes: key, desk, radio, locker, logger, story, event.

## 8. What could break

1. Both `desk key` and `radio fuse` unreachable: the key spot is one of 3 fixed free positions; items that fall below y -3 return to the spawn spot within 1 s.
2. Event starts while a player types in the keypad/dial: start waits until no UI is open.
3. A locked door on the visitor's route: forced open. A closed door he opens stays open: no soft-lock.
4. Radio re-tuned mid-sequence by another player: the sequence restarts from the new state on the host; every peer follows the host's state.
5. Tape played twice at once: second E refused while playing.
6. Players leave before the event: the ride-out zone refuses ("not yet") until `event_done`; the 12-minute fallback starts the event anyway.
7. Host disconnect: session ends. Client disconnect: handled by the live player list.
8. Save/restore: all puzzle nodes and `Ch2Story` implement `get_state`/`set_state`; a restore in the middle of the event ends it cleanly (lights on, `event_done` false, restart on the next trigger).


## 9. Implementation notes
* Classes: `Ch2Rules` (seed rules, routes, timings), `KeyLock` (desk and padlock, key not consumed), `RadioSet` + `RadioUi` (fuse, dial, live sequence), `DutyLocker` (CodeLock whose code is the seed's officer birthday), `HideEvent` (the visitor), `Ch2Story` (host beat machine), `levels/ch2_police/ch2_police.gd` (graybox).
* The desk drawer content (tape deck, duty log) is invisible and not collidable until the desk is open (`Ch2Story._reveal_drawer`).
* The visitor is a `ScriptedMover` with the farmer model painted black. Doors on his route open by themselves (`Door.monster_open`, locked doors too). Exposure is only checked at three points (back door in, fridge, back door out), at most twice per event (mercy), so nobody is ever "caught": the worst case is a 3 s look and a light stutter.
* A restore during the event cancels it (lights back on, visitor hidden); the tape is cancelled too. `get_state` keeps `elapsed`, `tape`, `hoof`, `phone`, `arrival`, `event_done`.
* P2 hint 3 names the exact spot class (jacket, tray, kettle shelf) rather than the single spot; the key itself is still on one of three seed spots.
* Not implemented: caption text for the visitor's footsteps (they are 3D cues only), the cut-wire detail beyond a hanging line on the pole.
