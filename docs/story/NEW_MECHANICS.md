# NEW_MECHANICS: every mechanic and interaction of the new story

> **Кратко (RU).**
> 1. Все механики новой истории расписаны как для готовой игры: правило, числа, управление, кто решает (хост/клиент), что передаётся по сети, крайние случаи, идеи тестов.
> 2. Главное новое: видеокамера Армана (видоискатель, запись, зум, ночной режим), оценка качества записи по кадру, размеру, видимости, свету, устойчивости и длительности, галерея, просмотр «последней записи», оценка доказательств для полиции и военных.
> 3. Транспорт и оружие: велосипед (разгон 3,2 м/с²), УАЗ (места, фары, бардачок, багажник, двигатель, топливо с реальным расходом), ремонт УАЗа из четырёх частей, дробовик, погоня с тараном и сдачей коровы на асфальте.
> 4. Глава 4: рации (каналы, дальность, батарея, нажми-и-говори), три щитка с окном синхронизации 2 с и реле времени для одиночки, перманентная смерть, свет вышки, который корова не пересекает.
> 5. Отдельно перечислено, что уже есть в коде (с файлами) и чего не хватает, и таблица всех интерактивных объектов с подсказкой, жестом, звуком и сетевым состоянием.

Notation: **Host** = the peer that owns the world (`multiplayer.is_server()`); **owner** = the player's own peer. "Request" =
`rpc_id(1, ...)` validated on the host by `Interactor.accepts_request_from` rules (owner, alive). [D] = my decision. Sources
for numbers: GDD, MOVEMENT_CONTROLS (MC), code constants (cited by class). Work package owners (WP-x) refer to
`NEW_STORY_PLAN.md`.

---

## M1. Arman, the NPC friend (chapter 1)

**Rule.** Arman is a scripted NPC (`ScriptedMover` + `ArmanNpc`), never a physics body the players can push. He rides ahead
in RIDE, walks at 2.5 m/s on foot, talks through `StoryNarrator.say("N1_SPK_ARMAN", id)`, and carries nothing the players need
(the camera is a separate `WorldItem` that appears at the abduction point).

| Behaviour | Numbers |
|---|---|
| Ride speed | 8 m/s, floor 3 m/s; slows from 40 m lag over 60 m (`Ch1Rules.ARMAN_SPEED`, `ARMAN_FLOOR_SPEED`, `SLOW_FROM_LAG`, `SLOW_SPAN`) |
| Walk speed | 2.5 m/s (station), 3.4 m/s at most (`Ch1Rules.ARMAN_WALK_SPEED`) |
| Toilet stay | 20 s; "Occupied!" once per 8 s on a door tap |
| Abduction rule (M1.3) | at AB for ≥ 20 s **and** no living player within 15 m of AB; or after 90 s at the tree he walks 25 m further east (to AB2 = (125, 0, -995)) and the same rule runs there, with a hard limit of 150 s total |

**Inputs.** None (NPC). Players can tap him (`StoryProp`-style interactable "Talk"): a random idle line from a pool of 6, once
per 10 s [D].

**Authority / replication.** Host moves the mover; the mover's position is sent like `Ch1Story` does (the `ScriptedMover` runs on
every peer from the same start + speed; host corrects with `_apply_*` rpcs at phase changes). Animation via `_apply_anim.rpc`.

**Edge cases.** A player stands on his path: the mover ignores collision (he walks through, as in `Ch1Story`). A player follows
him behind the tree: lines 015/016 and the 150 s limit end it. Solo: identical. Restore: Arman is re-placed for the phase (see
SPEC 1.4). Host leaves: the session ends (GDD 16).

**Tests.** Abduction rule (pure: positions + clock → fire/no fire); the 150 s limit; restore of each phase puts him where
SPEC says; line 003 only with Danil.

---

## M2. The camcorder and recording

### M2.1 The item

`camcorder.tres` (new, WP-B): `ItemData.Tool.CAMCORDER`, `is_key = true`, `is_throwable = false`, size 0.25 × 0.12 × 0.1,
placeholder model (box) until the art pass. One per team (Arman's). Each player also has a **phone** (`phone.tres`, GDD 10) that
records weak video (M2.6).

| Input (camcorder in hands) | Action |
|---|---|
| RMB hold (`aim`, new) | Viewfinder up (camera FOV becomes the camcorder's, the overlay shows). Release = down. Cannot be up while sprinting, climbing, in a hiding spot's entry animation, or driving. |
| LMB (`use_item`) in the viewfinder | REC start / stop |
| LMB with the viewfinder down | Playback on the flip screen (gallery, M4.2) |
| Mouse wheel (`slot_next` / `slot_prev`) in the viewfinder | Zoom steps 1, 1.5, 2, 3, 4, 6, 8, 10× (slot switching is blocked while the viewfinder is up) |
| N (`camera_mode`, new) | NightShot (infrared) on/off |

| Number | Value | Source |
|---|---|---|
| Horizontal field of view at 1× | 50°, divided by the zoom | [D] typical 2006 MiniDV wide end (~48°) |
| Battery | 1,200 s of recording; viewfinder up and idle drains at 25 %; NightShot +25 % | [D] |
| Charging | +1 %/s while the camera is in any slot of a player seated in a car whose engine runs (12 V cable from the UAZ glovebox); +1 %/s on the tower desk dock while power is on | [D] |
| Clip cap | 24 camcorder clips per run | [D] keeps the save small |
| Shortest clip kept | 1.0 s | [D] |
| Movement while filming | walk speed allowed; sprint lowers the viewfinder | [D] |

### M2.2 Filmable

`Filmable extends Node3D` (WP-B), group `filmables`: `category: Category`, `height: float` (m), `active: bool`,
`action_until: float` (host clock, set by scripts during an attack or a kill). Categories and weights:

| Category | Weight | Placed by | Examples |
|---|---|---|---|
| ARMAN_TAPE | 1.0 | N1 (scripted clip only) | the last recording |
| ZORKA | 2.0 | every chapter on its Zorka node, height 2.2 | the cow seen clearly |
| ZORKA_ATTACK | 2.5 | N2 kill (6 s), N3 attack (t3-t27) | the farmer's death, the police |
| FARMER | 1.5 | N2 on the farmer, height 2.5 | the hulk |
| REMAINS | 0.75 | N1 clothes, N2 stall/trough/pantry, N4 Stepanych | bloody finds |
| WRECK | 0.5 | N3 wrecked cars | |

### M2.3 Recording (authority)

1. The owner sends `request_record(true)`. Host checks: alive, the camcorder is the held item, battery > 0, not seat 0 of a
   vehicle, clip cap not reached. Refusal sends a message key (`TAPE_MSG_NO_BATTERY`, `TAPE_MSG_FULL`, `TAPE_MSG_DRIVING`).
2. Host replicates `is_recording` (reliable, to all): others see the red tally light on the camera model and hear a beep.
3. While recording, the **host samples at 5 Hz** from the holder's replicated view (`Player.view_transform()` on the host copy,
   which follows `PlayerSync` yaw/pitch) and the replicated zoom (`request_zoom(step)` from the owner, reliable). The host owns
   monster positions, so it is the only one able to score honestly.
4. Stop: owner request, battery 0, death, drop, disconnect, level change. The clip is finalised on the host (M4.1).
5. Stills: the owner keeps a 160 × 120 capture of its own view at the moments the host names (`capture_still(uid, slot)`,
   reliable to the owner): slot 0 at start, slot 1 at a new best sample (at most once per second), slot 2 at the strongest
   `action_until` sample, slot 3 at the end. On stop the owner sends the 4 PNGs (each ≤ 24 KB, else dropped) to the host,
   which broadcasts them and writes them to `user://saves/tape/<uid>_<slot>.png`.

**Edge cases.** Holder dies or leaves while recording: the clip ends at that moment; missing stills show as tape noise in
playback (a real "no signal" frame, not invented content). The camera is dropped where the holder died (key item: never lost,
`KeyItemKeeper` returns it if it falls out of the world). Recording from a hiding spot is allowed (view arc ±60°). A passenger
may film (stability ×0.7). Two players cannot record on the one camcorder; phones are separate.

### M2.4 NightShot

On: the overlay turns green with grain; a Filmable within 8 m counts as lit with factor 0.8 (M3); beyond 8 m it does nothing.
The camcorder's IR lamp is invisible to monsters [D].

### M2.5 Viewfinder overlay

`ui/tape/viewfinder.gd` (WP-B, its own CanvasLayer, not `Hud`): REC dot and timecode, battery bar, zoom bar, NightShot label,
"LOW LIGHT" when the centre subject is unlit, and AF brackets that turn solid while a Filmable is in frame with a sample
quality ≥ 0.5 (a readable hint without a score number) [D]. Hidden in cutscenes (group `hud`).

### M2.6 Phones as cameras [D]

Phone raised (Q, `phone` action, existing) + LMB: records up to 15 s, 4 clips per phone, quality × 0.4, no zoom, no NightShot,
stills 88 × 72. Same host scoring with the phone's 45° field of view. First item on the cut list (plan §6).

**Tests (M2).** Request validation (dead, not held, driver, battery 0, cap); host sampling stops on death and drop; stills size
limit and path validation (no `..`, only `user://saves/tape/`); battery drain/charge numbers; phone clip limits; two-peer probe:
client records, host clip appears in both tapes.

---

## M3. Evidence quality (pure maths, `ClipScorer`, WP-B)

For each sample and each active Filmable within 60 m:

| Factor | Rule |
|---|---|
| In frame | angle between the camera forward and the subject's centre ≤ half the horizontal FOV (25° / zoom); else q = 0 |
| Framing F | 1.0 when the angle ≤ 30 % of the half-FOV, linear to 0.3 at the frame edge |
| Size S | fill = angular height / vertical FOV (vertical FOV = 2·atan(0.75·tan(hFOV/2))). fill < 0.05 → 0; 0.05-0.25 linear 0 → 1; 0.25-0.8 → 1; > 0.8 → 0.7 |
| Visibility V | 3 rays camera → subject top, middle, bottom (collision layer 1); V = clear rays / 3 |
| Light L | 1.0 if the subject is inside a lit `LitArea`, or inside an active flashlight cone (18 m, 30°, `Flashlight` numbers) of any player, or a car headlight cone (35 m, 40°), or within 8 m of a burning hand flare; 0.8 with NightShot within 8 m; else 0.3 |
| Stability St | ω = holder's view turn speed (deg/s) × (1 + 0.15 (zoom - 1)). ω ≤ 20 → 1.0; 20-120 → linear to 0.3; above → 0.3. Then × 0.9 walking, × 0.7 in a vehicle |
| Device | × 1.0 camcorder, × 0.4 phone |

`q = F · S · V · L · St · device` (0..1).

**Clip quality per category** = 100 × the best mean q over any 3.0 s window (15 samples) for subjects of that category; a clip
shorter than 3 s scales by duration / 3. If an `action_until` window overlaps, × 1.3, capped at 100. The clip's headline is its
best category.

**Team evidence score** E = Σ over categories of (best clip quality in that category × weight). Maximum 760
(35 + 200 + 250 + 150 + 75 + 50).

Worked examples (for tests): Zorka at 25 m, 1×, inside a lit `LitArea` (a flashlight would not reach: 18 m), steady: angular height 5.0°, vertical FOV 38.6°, fill 0.13
→ S 0.4; q ≈ 0.4 → quality 40 → 80 points. The same at 4× zoom: FOV 12.5°/9.4°, fill 0.53 → S 1.0, St at ω 10 × 1.45 = 14.5 → 1.0
→ quality 100 → 200 points. Arman's tape: fixed 35 → 35 points.

**Tests.** Each factor at its breakpoints; the 3 s window; action bonus cap; E sum with weights; the two worked examples.

---

## M4. The tape: log, gallery, stills

### M4.1 Clip record (team state)

Stored in `ChapterDirector` flags `tape` (Array of Dictionary), written by the host (`TapeLog`, WP-B):
`{uid: String (8 hex), chapter: int, by: String (character key), device: "cam" | "phone", at: int (play seconds),
duration: float, scores: {category: int}, best: String, quality: int, stills: int}`.
Validation on restore: types checked like `SaveData`; unknown categories dropped; uid must match `^[0-9a-f]{8}$`.
A team reload restores `tape` from the checkpoint (DIFF decision 5); stills of clips not in the restored list are deleted.

### M4.2 Gallery (playback on the flip screen)

Camcorder in hands, viewfinder down, LMB: the flip screen overlay (WP-B `ui/tape/gallery.gd`). Wheel: previous / next clip.
Each clip shows its stills cycling every 0.8 s with timecode, the chapter, the headline category name and 0-5 stars
(quality / 20). Hold LMB 1 s on a clip: "Delete?"; hold again 1 s to delete (host request) [D]. Esc or LMB tap closes.
Players within 3 m who look at the holder see the same screen (the holder's index is replicated unreliably) [D, SHOULD].

### M4.3 Stills files

`user://saves/tape/<uid>_<slot>.png`, written only by the host; `SaveData` validation rejects any path outside that folder.
A New Game clears the folder. Clients keep stills in memory only.

**Tests.** Save round trip of `tape`; damaged entries ignored; deletion of orphan stills; gallery navigation (unit, no UI
screenshot needed) and a screenshot of the overlay.

---

## M5. Playback scenes and the police reaction

### M5.1 "The last recording" (chapter 1)

Scene `n1_last_recording` (WP-E, `CutsceneScript`): camera = Arman's POV at the tree, VHS overlay, ~22 s, skippable only when
every connected player holds Space 1.2 s (existing rule). Beats: 0-6 s Arman films himself: `N1_TAPE_001` "Live from the
steppe's finest restroom..."; 6-10 s a rustle, he turns the camera: dark bushes; 10-12 s `N1_TAPE_002` "Hello? Danil, that's
not funny."; 12-14 s a large dark shape crosses the frame (silhouette only, no cow features: GDD 2 rule kept), the frame jerks;
14-16 s the camera hits the grass, tilted view of his legs dragged out of frame; 16-22 s static. After the scene `TapeLog`
adds the scripted clip (ARMAN_TAPE, quality 35) with 4 stills captured on every peer from the scene camera at 3, 9, 13, 15 s.

### M5.2 Who can start a playback

Any living player holding the camcorder at a TV/VCR (N3 post) or the PC (N4) with "Connect the camera" (hold 2 s). The host
picks the clips.

### M5.3 Team playback scene

`tape_playback` (WP-B registers it): takes the camera (everyone watches the TV/monitor), args = up to 4 clip uids (host: the
top 4 by weighted quality, ties by time). Each clip 5 s: its 4 stills × 1.2 s with noise wipes, timecode, caption. Skippable as
above. Same scene for the police TV and the PC.

### M5.4 Police reaction (chapter 3)

After the scene: E (M3) ≥ 220 → **BELIEVE**, else **SCEPTICAL** [D]. The threshold means: Arman's tape (35) alone never
convinces; the farmer's death filmed at 60 (150) plus one decent cow clip (40 → 80) does. Believe: flare pistol, 2 flares,
4 shells on the desk; `police_believed = true`. Both branches continue to the walk-out. If no one shows the tape within 150 s,
the police saw nothing and the verdict is SCEPTICAL whatever the score [D].

**Tests.** Threshold edges (219/220); verdict without a showing; reward items are deterministic names; restore after the verdict
does not repeat it.

---

## M6. The military radio and the upload (chapter 4)

1. After POWER_ON the base radio has the emergency channel. A living player taps "Call" → scripted exchange (SPEC 4.2).
2. **Upload:** the camera holder holds E 2 s on the PC ("Connect the camera"). The selection overlay (WP-B `TapeUpload`) lists
   the tape; the player ticks up to 4 clips; "Send". Each clip uploads in 15 s [D] (the satellite link of a 2006 forestry PC);
   progress shows on the PC monitor for everyone (replicated reliable every 1 s). The holder may walk away; the upload continues
   while power is on.
3. **Verdict (M6.2):** convinced if (a) the sum of the sent clips' weighted best scores ≥ 300 **or** (b) any sent clip has
   ZORKA or ZORKA_ATTACK quality ≥ 75. Else "need more": FILM_MORE (SPEC 4.2), and the next upload may start at once.
   Condition (b) is always reachable: the cow circles the light at 28-34 m (M17.4), lit, and a 4-6× zoom gives fill > 0.25.
4. Only living players can call or upload; spectators watch.

**Edge cases.** The holder dies outside the light before uploading: the camera lies where he died; the clips are team state, but
the PC needs the camera connected, so someone must fetch it [D] (the phones' clips can be sent by a phone holder connecting a
phone instead: the PC accepts phones too). Power cannot fail after POWER_ON (M17), so the upload cannot be cut. Selecting zero
clips: "Send" disabled.

**Tests.** Verdict rule (a)/(b) edges; upload timing (4 clips = 60 s); a reload at `cp4_2` drops an unfinished upload.

---

## M7. The petrol station: shop search and the toilet scare (chapter 1)

### M7.1 Search spots

`SearchSpot` (WP0 writes it, generic): a `StaticBody3D` with an `Interactable` (HOLD 1.5 s, prompt `PROMPT_SEARCH`), a list of
item names it reveals (deterministic node names), `searched` (stateful, saved). On completion the host makes the listed
`WorldItem`s visible and takeable at the spot; an empty spot says `MSG_NOTHING_HERE`. Noise 4 m per search (rummaging) [D].

| Spot (shop) | Contents |
|---|---|
| Shelf 1 | spare batteries (1 per player, `battery.tres`) |
| Shelf 2 | 2 bottles |
| Shelf 3 | matches, hand flare (1) |
| Counter drawer | district road map note `N1_DOC_MAP` |
| Cash register | tap: drawer springs open with a "ding" (6 m noise), 3 old tenge coins (flavour) |
| Fridge | tap: door opens, rotten smell line (bark), nothing |
| Storeroom shelf | 1 bottle |
| Moskvich trunk | 1 bottle |

### M7.2 Doors

Shop door 1.0 m (`Door`, unlocked); storeroom door 1.0 m; outhouse door (`Door`, opens outward). Existing door noise 6 m,
slam 15 m (`NoiseSystem.DOOR_RADIUS`, `SLAM_RADIUS`).

### M7.3 The outhouse

While Arman is inside, the door is locked from inside (tap: his line). In CHECK, the first player who opens it triggers the
crow: a black box bird bursts from the hole towards that player's head and away over the roof in 0.8 s, wing flaps and a caw,
camera trauma 0.4 for that player only. Looking at the hole (`StoryProp` "Look down"): darkness, a drip sound. This is the one
"cheap" jump scare of chapter 1 (GDD 2). Once per run (saved).

**Tests.** Search spot state and save; the crow fires once, for the opener; nothing spawns twice after a restore.

---

## M8. The cow in chapter 1 and scripted cow events

### M8.1 Who she is

A real `Zorka` node with her own AI parked (process mode disabled, as `CarPursuit` requires), moved by `N1Chase`. Bell, bellow,
breathing come from her sound states (existing). `Filmable` ZORKA child.

### M8.2 Approach (COW phase)

From C0: stand 4 s (head down, grazing), head up, walk 1.8 m/s for 6 s, then trot 4.0 m/s along the road toward the nearest
player. CHASE_ROAD starts when she is within 50 m of the nearest player or any player rides faster than 2 m/s (bellow +
1.0 s wind-up first). If every player hides in the shop and nobody rides, she paces 15-25 m from the shop door, bellows every
20 s; at 60 s `N1_HINT_STUCK` "She can't get in... but we can't stay here." The chase starts the moment someone rides.

### M8.3 The pursuer (`N1Chase`)

| Stretch | desired gap | gain | max boost | max ease | floor speed | top speed |
|---|---|---|---|---|---|---|
| Road | 16 m | 0.5 | 3.0 | 4.0 | 6.0 m/s | 16 m/s |
| Corn | 12 m | 0.5 | 2.5 | 4.0 | 4.5 m/s | 12 m/s |

Speed = `max(ChaseRubber.speed_for(rider_speed, gap), floor)` clamped to the top (pattern of `Ch3Chase`). Target = the
rearmost living player by straight-line distance (on-foot players included). Road: she runs along R1; corn: a
`NavigationAgent3D` on a nav mesh of the whole field (stalks are not obstacles for her), so she cuts corners but the rubber keeps
the gap. Kill: within 3.8 m of a rider or 1.5 m of a player on foot, with line of sight, then `DeathDirector.kill`. A flare or a
vehicle hit stuns her as usual (`on_stunned`); after it she resumes with the boost rule. The Director's peak rule is off
(`MonsterDirector.scripted = true`) for the chase.

Fairness check: a rider holding 14 m/s on the road keeps the 16 m gap; in the ruts at 9 m/s the gap stays 12 m; a rider who
turns back in a 20 m dead end at 3 m/s loses 1.5 m/s against the 4.5 m/s floor for ~7 s (≈ 10 m) and survives from 12 m only if he
does not stop; off the ruts (3.5 m/s cap) he loses 1 m/s and is caught in ~8 s.

### M8.4 Edge stop

At x = 372 she stops, bellows (`ALERT` 1 s), backs 10 m into the corn and is sent backstage once no player sees her
(`Zorka.go_backstage`). Players beyond x = 372 cannot be caught.

### M8.5 Corn feel

Visibility: corn 2.6 m vs eye height on a bike ~1.5 m, fog density ×1.5 inside the field; the bike lamp (28 m) shows the ruts.
Her position is told by the bell and a stalk-snapping loop (3D, 40 m). Riders on foot in the corn: crouched inside a
`ConcealVolume` they are invisible to her eyes beyond 2.5 m (`Ch3Rules.is_concealed`), but the scripted pursuer hunts by
distance, so hiding in the corn does **not** save you in the chase [D] (stated by a hint on the first stop:
`N1_HINT_KEEP_MOVING` "She hears us. Keep moving!").

### M8.6 Scripted cow events (N2 kill, N3 attack)

`Zorka.scripted_charge(point: Vector3, speed: float, ignore_players: bool)` (WP-D): parks the AI, plays bell → bellow → charge
in a straight line to the point at `speed`, then holds until released (`release_script()`). While `ignore_players`, a player
within 1.2 m of her path is pushed 2 m sideways, input-locked 1 s and gets camera trauma 0.6, never killed. Shots stagger her
visually but do not change the script timeline.

**Tests.** Rubber numbers at the table's situations (pure); kill reach; edge stop line; the hide-in-shop wait; scripted charge
pushes but never kills; the Director stays off during the chase and on after it.

---

## M9. The bicycle

Existing (`Vehicle.create(Kind.BIKE)`), numbers from the code:

| Rule | Value | Source |
|---|---|---|
| Top speed | 14 m/s | `Vehicle.max_speed`, MC 10.1 decision 2026-12-13 |
| Acceleration | 3.2 m/s² (0 → 14 in 4.4 s) | `Vehicle.BIKE_ACCELERATION` |
| Braking (S or Space) | 16 m/s² (14 → 0 in 0.9 s) | `braking` |
| Coasting drag | 3 m/s² (14 → 0 in 4.7 s) | `drag` |
| Reverse (walk the bike back) | 4 m/s | `reverse_speed` |
| Steering | 1.9 rad/s at full speed; weaker below 4.9 m/s (35 % of top) | `steer_rate`, `yaw_change` |
| Health | 70; a head-on hit at ≥ 9 m/s throws the rider off and costs 10 | `create`, `CRASH_SPEED`, `CRASH_DAMAGE` |
| Bell | R, 25 m noise, 1 s cooldown | `BELL_RADIUS`, `SIGNAL_COOLDOWN` |
| Lamp | spot 28 m / 38°, always on | `ch1_steppe._build_bikes` pattern |
| Look while riding | ±2.4 rad | `Player.RIDE_LOOK_LIMIT` |
| Pose | hands on grips, pedalling crank, lean ≤ 9° | `docs/CHARACTER_INTERACTION.md` |

**New (WP-C):** per-surface caps for bikes: `ruts` 9 m/s, `corn` 3.5 m/s with steering ×0.6, `grass` 8 m/s, `dirt` 12 m/s
[D]; the cap is applied with `Vehicle.cap_speed` (fade, not snap). Corn rustle noise 10 m every 0.5 s above 2 m/s (no
listener in chapter 1, kept for consistency). Hard pedalling (MC Shift 8 m/s) stays unbuilt by decision.

Getting on/off: E (first free seat = the only seat); a rider thrown off stands up at once (no 1.5 s tumble in the arcade
version). A wrecked bike (0 health) cannot be boarded; outside a chase it is repaired after 6 s (`Ch1Rules.BIKE_REPAIR_SECONDS`
pattern, N1 owns it). Bikes are stateful (`Vehicle.get_state`).

**Tests.** Surface caps fade; corn steering factor; existing `test_vehicle*.gd` stays green.

---

## M10. The car (UAZ, police Niva)

| Interaction | Rule | Numbers | Authority / replication |
|---|---|---|---|
| Enter | E at the car: first free seat (driver first) | 4 seats (`seat_offsets`) | host `_apply_occupants` (existing) |
| Exit | E while seated | only below 5 km/h (`EXIT_MAX_SPEED`) | host (existing) |
| Seat cycling (new) | crouch key while seated: move to the next free seat; the driver may leave seat 0 only below 5 km/h | – | request → host → `_apply_occupants` |
| Drive | W/S throttle/brake-reverse, A/D steer, Space brake (existing `_simulate`) | road 19.4 m/s, off-road 11.1 m/s (`CAR_ROAD_SPEED`, `CAR_OFFROAD_SPEED`); UAZ acceleration 4.0 m/s² [D] (0 → 70 km/h in 4.9 s); steer 1.4 rad/s | driver's peer simulates; pose rpc every 2 ticks (existing) |
| Engine (new) | states OFF, CRANKING, RUNNING, STALLED. Driver holds E on "Ignition" 1.5 s to crank. Needs the car's `can_start()` (fuel > 0, battery, rotor, wheels: N2 repair hooks); the first crank after a repair coughs, the second runs (`Ch5Rules.START_ATTEMPTS_TO_RUN` = 2); later starts take one crank | crank noise 20 m; running engine noise 20 m every 0.5 s (`CAR_ENGINE_RADIUS`) only while RUNNING [D] (today it runs whenever someone drives) | host decides; state replicated reliable |
| Horn | H, driver | 60 m (`HORN_RADIUS`) | existing |
| Headlights (new) | L, driver toggles; two spots 35 m / 40° [D] | the car counts as "lit" for monster sight of its occupants while on [D]; lights Filmables (M3) | request → host → reliable state |
| Look back (new) | driver holds RMB (`look_back`): view yaw +180°, steering still works | – | owner only |
| Use held item | passengers: LMB fires/throws out of the window; the driver only with look back (M12.6) | thrown items keep the car's speed (existing) | existing inventory requests |
| Glovebox (new) | front-passenger seat or a driver at < 2 m/s: E "Glovebox" | UAZ: box of 4 shells, 12 V camera cable | host, stateful |
| Search cabin (new) | E "Search" on the rear seat, hold 2 s, from outside or seated | UAZ: the shotgun | host, stateful |
| Trunk (new) | E at the rear door with an item in hands: store it; empty-handed: take the last stored | 6 items, heavy ones too (canisters) | host, stateful (`VehicleStorage`) |
| Hood (new) | E at the front: open/close (tap) | needed for battery and rotor | host, stateful |
| Filler cap (new) | E at the rear-left with a canister: pour (M13) | | host |
| Damage | crash ≥ 9 m/s head-on −10; monster ram −25, 4 rams wreck (`take_ram`); the car rams a monster at ≥ 6 m/s: stun 3 s (`RAM_SPEED`, `RAM_STUN_SECONDS`) | existing | host |
| Wreck | `hurt()` at 0: everybody thrown out (existing). **M10.8:** in the N2 chase a wreck also kills every occupant (`DeathDirector.kill` each) → reload `cp2_3` | | host |
| Gate ram (M10.9) | `VehicleBreakable` (new): a static gate that breaks when a vehicle hits it at ≥ 5 m/s; leaves fall (0.6 s tween), bang 30 m, vehicle −10 | | host decides from the driver's crash report rule (`_report_crash` pattern) |
| Asphalt escape (M10.10) | `CarPursuit`: pursuer top speed 15 m/s while the car's `surface` is `road`, 21 m/s otherwise (`model.rubber.top_speed`); on road a gap ≥ 60 m ends the pursuit (`gave_up` signal) | | host |
| Pursuer start (new) | `CarPursuit.begin(vehicle, monster, keep_position := true)`: seeds the trail from the monster's real position to the car instead of teleporting her | | host |

The police Niva in N3 is locked to players (E: `MSG_LOCKED`) [D]: no keys in the story.

**Edge cases.** A dead driver frees the seat (existing MA-14). Leaving players free their seat. A player in the trunk zone
when the car moves: storage is on the car, not a seat. Reload restores position/health (`Vehicle.set_state`), engine OFF.

**Tests.** Seat cycling rules; exit speed; engine state machine (needs, cough-then-run, one crank later); headlights state
replicated; glovebox/search/trunk state and save; `VehicleBreakable` threshold; asphalt cap and give-up; `keep_position` start
has no jump of the pursuer.

---

## M11. Repairing the UAZ (chapter 2, co-op puzzle)

### M11.1 Parts list (also the notebook checklist `N2_NOTE_CAR`)

| Part | Item (new unless noted) | Where (seeded: `SeedService.seed_value`) | Tools | Steps at the car | Noise |
|---|---|---|---|---|---|
| Front-left wheel | `uaz_wheel` (heavy, two-person) | W1 barn west aisle or W2 behind the water tower | jack, lug wrench | 1 jack under the sill (hold 3 s, jack in slots) → 2 pull the block (tap) → 3 wheel on (hold 3 s, wheel carried) → 4 nuts (hold 6 s, lug wrench in slots; **a second player holding E on the wheel at the same time halves it**) → 5 jack down (hold 3 s) | jack creak 6 m per step; ratchet 8 m every 1.5 s during nuts |
| Battery | `car_battery` (existing, heavy, two-person) | the tractor in the machinery shed: "Unbolt battery" hold 5 s | – | hood open → battery tray (hold 5 s, `Ch5Rules.INSTALL_HOLD`) | clank 8 m |
| Distributor rotor | `rotor` (light, key) | farmhouse office closet behind `DateLock` (P9 code from photo + calendar + note, seeded, existing rules) | – | hood open → distributor (hold 2 s) | – |
| Petrol | `petrol_can_small` (light, 0.55 L) | P1 barn feed kitchen or P2 house back hall | – | filler cap (hold 3 s) | glug 4 m |
| Jack | `jack` (light, key) | burnt Lada trunk (search hold 2 s) | – | – | – |
| Lug wrench | `lug_wrench` (light, key) | generator shed workbench | – | – | – |
| Shotgun + shells | `shotgun` (2 loaded), `shell` ×4 (M12) | UAZ cabin search, glovebox | – | – | – |

Order rules (host, `N2Repair`): the wheel steps in order; battery and rotor need the hood open; any part in any order. A step
done out of order says why (`N2_MSG_NEED_JACK`, `N2_MSG_HOOD_CLOSED`...). Nothing is consumed until its step succeeds.
Installed parts are stateful (saved).

### M11.2 Co-op shape

Four players can each take a part. Heavy items (wheel, battery) carried by two at full speed (existing two-person carry). Assisted
nuts. One player can keep watch at the shed's open front: the farmer is lit by nothing, but his hum and steps (25 m) are heard.

### M11.3 Solo

Everything is possible alone: heavy items at ×0.7 speed (`Inventory.HEAVY_SPEED_FACTOR`), nuts 6 s.

### M11.4 Farmer pressure

After each completed part the Director dispatches the farmer to the shed zone 15 s later (`patrol_towards`, the GDD 9.5 rule of
sending to an area, not a player) [D]. Crank noise 20 m and herd moos reach him (he hears noises of 9 m and more). He cannot
damage the car or take parts [D]. Hiding near the car: under the burnt Lada (UNDER_BED rule: beats the farmer), barn office
locker, hay in the loft.

### M11.5 Failure and fallback

Death → doom/reload as usual; installed parts and checkpoint progress (`cp2_1`, `cp2_2`) stay. Parts dropped by a dead player lie
where he died; key items that leave the world return home after 30 s (`KeyItemKeeper`). A part carried into the cellar is fine.
A player may install a part while the farmer is in the shed: allowed, the hold simply gets interrupted by death or by walking
away (> 3.5 m, `Interactable.MAX_HOLD_DISTANCE`).

### M11.6 Hints

`HintDirector` per objective (clock resets on any progress): 180 s spoken (`N2_HINT_PART_1` "We still need..." + the first
missing part), 360 s notebook (where to look for it), 600 s nudge (a sound at the part's spot).

### M11.7 The escape timeline (host, `N2Escape`)

| t (s after RUNNING) | Event |
|---|---|
| 0 | farmer hum loudens; he walks to K at 3.6 m/s by navigation from wherever he is (if dead/backstage he is placed at the house back door, unseen) |
| ≤ 20 | Zorka appears at the north fence (-20, 0, -64) when the farmer is within 12 m of K or the car leaves the shed, whichever first (20 s at most) |
| +1.0 | bell; +1.8 bellow; then `scripted_charge(K, 8.5)` |
| impact | farmer death: fall tween, blood burst (`Vfx.burst`), scream; `Filmable` ZORKA_ATTACK active 6 s |
| +2 after impact | she stands over him; then CHASE if everyone is aboard, else she waits at K until they are (or until a player on foot comes within 10 m: she charges him, normal kill rules) |

If the car has already left the farm, the kill still plays (they hear it), and the pursuit starts from K with `keep_position`.

**Tests.** Step order table; assisted nuts halve; consumed only on success; restore keeps installed parts; the start needs all
four; the escape timeline's two triggers; no chase while a living player is outside.

---

## M12. The shotgun

| Rule | Value |
|---|---|
| Item | `shotgun.tres` (heavy-feeling but one-handed slot item, `Tool.SHOTGUN`), `shell.tres` (`Tool.SHELLS`, ammo stacks as separate items like flares) |
| Capacity | 2 loaded; found loaded with 2, plus 4 in the glovebox = 6 shells in chapter 2 [D] |
| Fire | LMB; both barrels can fire 0.35 s apart; not while sprinting, climbing, hidden |
| Reload | R (`reload`, new): 1.2 s per shell from the slots; interrupted by LMB |
| Hit test | 9 pellets in a 3.5° cone, 25 m; a hit = 3 or more pellets on the same monster [D] |
| Effect on Zorka on foot | `on_shot()` (WP-D): stagger 2.0 s, no flee, then she resumes her state; shot-immune 8 s (a second hit inside 8 s does nothing) [D]. Weaker than a flare (5 s stun, 10 s flee, 30 s immune, GDD 9.2) on purpose |
| Effect in the car chase | `CarPursuit` gets `shot_hit()`: she falls back 15 m, immune 4 s [D] (a flare is 40 m) |
| Effect on the farmer | stagger 1.5 s [D] |
| Noise | 60 m (same class as the horn) [D] |
| Recoil | view pitch kick 5°, recovers in 0.3 s; spread ×1.5 while moving, ×1.3 from a vehicle |
| From a vehicle | passengers fire out of the window; the ray starts 1.2 m out of the car's side so it never hits the own car |
| Friendly fire | pellets ignore players [D] (no player damage exists in the game) |

### M12.6 Solo driver

The solo driver may fire while holding look back (RMB): spread ×2, steering input ×0.5 while aiming [D]; the flare pistol works
the same way (MC 10.2 rule for the solo driver).

**Authority.** Owner sends `request_fire(direction)`; host checks held item, shells loaded, cooldown, alive; host casts the
pellets, applies effects, reports noise, broadcasts the muzzle flash and the sound. Loaded shells are replicated per gun
(stateful). **Edge cases.** Out of shells: dry click. Dead holder drops gun and shells. Reload interrupted by entering a vehicle.

**Tests.** Pellet rule (3 of 9); immune windows; car chase fall-back; spread from a vehicle; reload timing; save of loaded shells.

---

## M13. Fuel

### M13.1 Tank (`FuelTank`, WP-C, a child of `Vehicle`)

`litres`, `capacity` 60 L (UAZ) [D]; burn while RUNNING: off-road 0.25 L/km, road 0.18 L/km, idle (speed < 1 m/s) 0.8 L/h
(UAZ-469 order of magnitude, 16-25 L/100 km). At 0 L the engine sputters 2 s (speed fades with `cap_speed` to 0) and STALLS.
Stateful; replicated to all every 1 s and on change > 0.05 L.

### M13.2 Gauge

Driver only: `ui/vehicle/dash.gd` (WP-C, own CanvasLayer) shows a needle 0-1 of capacity, a reserve lamp under 5 L, and the
litres as a small number (a readable stand-in for "about 6 litres" in N3) [D].

### M13.3 Chapter 2 run-out

0.55 L poured. Shed → gate ~110 m off-road (0.03 L) + field ~800 m (0.20 L) + road 1,500 m (0.27 L) + ~2 min idle (0.03 L) =
0.53 L: the car runs dry near the village sign. Guards: (1) while `CarPursuit` runs, the tank cannot go below 0.05 L [D];
(2) the village-sign trigger forces the stall if fuel remains. If the tank empties after the chase but before the sign, the
chapter ends there (the village lights are visible from the whole road).

### M13.4 Canisters (chapter 3)

| Item | Litres | Weight class |
|---|---|---|
| `canister` (existing, heavy, two-person) | 10 L full | heavy |
| `canister_empty` (new) | 0 | light |
| siphoned canister | 6 L, spawns as a `canister` instance at the Moskvich | heavy |
| `petrol_can_small` (N2) | 0.55 L | light |

Per-instance litres are kept as metadata on the `WorldItem` and saved by a stateful helper (WP-C). Pour at the filler: hold for
litres / 2 L/s, at least 1.5 s; one pourer at a time; glug 4 m each second; the canister becomes empty (a `canister_empty` swap
for the big one). Pouring into a full tank stops at capacity (rest stays in the can).

### M13.5 Siphon

At the dead Moskvich's filler with `hose` and `canister_empty` in slots: hold 10 s; slurp 6 m every 2 s; result: the empty is
consumed and a 6 L `canister` appears beside the Moskvich. Once only (the Moskvich is then dry).

**Edge cases.** The car is moved by nobody while pouring (hold breaks at 3.5 m). A canister dropped in the trunk keeps its
litres. Death mid-pour: nothing poured (all-or-nothing [D]).

**Tests.** Burn per km by surface and idle; the 0.05 L chase floor; forced stall; pour all-or-nothing; siphon once; litres saved.

---

## M14. Walkie-talkies (chapter 4)

| Rule | Value |
|---|---|
| Where | tower dock: 4 handsets (`walkie_talkie.tres`, existing data, `Tool.WALKIE`); Stepanych's own lies by his body |
| Talk | hold B (`walkie_talkie`, existing action) with a walkie in any slot: push-to-talk; normal voice still goes out in 3D (`VoiceChat`) |
| Channels | 1 and 2; LMB with the walkie in hands switches; the dock handsets start on 1, Stepanych's and the one left on the dock on 2 |
| Range | the whole level (≤ 600 m); beyond 450 m from the talker the voice gets static ×(d-450)/150 [D] |
| Battery | 100 % = 40 min of transmitting; standby free; below 10 % transmissions break up; the dock recharges +1 %/s while power is on [D] |
| Noise | crackle 6 m at the talker and at every receiving handset (MC 6, GDD 9.8) |
| Hearing | the receiving handset plays the voice as a 3D source on its holder (band-passed, bus "Radio"), so players near the holder hear it too |
| Dead players | their walkie is silent (dead hear everyone anyway, the living never hear the dead: `VoiceChat.can_hear`) |
| Scripted transmissions | the host can play a line on a channel (`WalkieNet.broadcast(channel, line_id)`) for every handset on it (Stepanych, scares) |

**Authority / replication.** Owner sets `transmitting` (reliable, on press and release); voice packets already go to every peer
(`VoiceChat._receive`); each receiver decides locally: if the sender is transmitting and both handsets are on the same channel
and the listener holds a live walkie, push the frames to the handset speaker as well. The host emits the crackle noise. Channel
and battery are replicated per handset (stateful).

**Edge cases.** Two players talk at once: both heard (no half-duplex lockout) [D]. A walkie in the trunk/ground: it still
receives (a speaker on the ground), heard by whoever is near. Solo: receives scripted transmissions only.

**Tests.** Channel filter (pure); range static curve; crackle noise at both ends; battery drain while transmitting only; the
dead never trigger the radio.

---

## M15. Simultaneous fuse panels (chapter 4)

### M15.1 Panel (`FusePanel`, WP-D)

| Part | Interaction | State |
|---|---|---|
| Door latch | tap: open/close (metal 6 m) | `open` |
| Main switch | hold E 0.5 s on an open panel: throw ON (heavy clack 10 m) | `on`, `on_at` (host time) |
| Time relay | E on the dial: a small dial UI; wheel or A/D sets 10-240 s in 5 s steps; E starts; E on a running relay cancels | `relay_left` (ticks 3 m noise every 1 s while running) |
| Status lamp | red = off, amber = relay running, green = on (lamps run on the panel's battery) | derived |

### M15.2 The sync rule (`LineSync`, host)

When the first panel turns ON at host time t0, the window is **2.0 s** [D]. If all 3 are ON by t0 + 2.0: SUCCESS → `TowerPower`
RESTORED. Else at t0 + 2.0: TRIP: every panel OFF, every relay cleared, an arc bang 30 m at each panel that was ON, sparks, and
10 s of "breaker resetting" (switches refuse, `PANEL_MSG_RESET`). Unlimited retries. The Director investigates the loudest arc
(`investigate`), so a failed sync draws the cow [D].

### M15.3 Co-op handshake

Players at the panels count down over the walkies ("3, 2, 1, now") and throw. Host time of the request arrival is used; at
ping ≤ 300 ms two honest throws land well inside 2.0 s.

### M15.4 Solo and small teams

Relays close at exact host ticks. Solo plan (taught by the hint ladder and the wall diagram): set the first panel to 240 s,
walk to the second (via the tower: ~95 s at walking speed), set it to the first's remaining time, then the third the same way.
Mixed: one player sets a relay and coordinates the manual throws of the others to its readout.

### M15.5 Edge cases

A player dies holding the switch: no throw. A relay set by a player who dies still runs. A panel closed (latch) while its relay
runs: still runs (the relay is inside). A manual throw before a relay finishes starts the window at the throw. The cow cannot
damage panels [D]. Reload at `cp4_1` resets panels to OFF and relays cleared (latches kept).

**Tests.** LineSync pure: success inside 2.0 s, trip at 2.0 s + one tick, cooldown refuses, relays exact; save/restore; the solo
walk plan is feasible with the map's distances (a scripted test walker).

---

## M16. Death, checkpoints and permanent death

### M16.1 Chapters 1-3 (existing rules kept)

`DeathDirector`: a caught player dies (cow 1.5 s, farmer 2 s first-person sequence when it exists), drops what he carries,
spectates a living teammate (`Spectator`, mouse buttons switch); dead hear everyone, the living never hear the dead. Doom when
dead ≥ half the team (2 → 1, 3 → 2, 4 → 2, `doom_threshold`), 6 s, then the team reloads the last checkpoint. Reaching a
checkpoint first revives the dead there (`on_checkpoint`). Solo: a death reloads at once. A team reload rewinds the tape too.

### M16.2 Chapter 4: permanent death

`DeathDirector.permanent` (WP0) is set from `Chapters.info(chapter)["permadeath"]` on `chapter_changed` and on restore. With it:
no doom; `on_checkpoint` does not revive; dead players spectate until the end; when every player is dead (solo: the player) the
signal `team_wiped` fires and the chapter plays `n4_end_static` then `finish_game(&"STATIC")`.

### M16.3 Persistence

At each death in chapter 4 the host adds the character key to `dead_chars` and immediately rewrites the save file's
`flags.story.dead_chars` (the world snapshot stays the checkpoint's) [D, DIFF open question 4]. On restore, players whose
character is in `dead_chars` are set dead (spectators) after spawning.

**Tests.** Permanent flag follows the chapter; no doom with 3 of 4 dead; wipe → STATIC once; dead stay dead after a restore;
`dead_chars` validation (known character keys only).

---

## M17. The tower light as a safe zone

| Rule | Value |
|---|---|
| Zone | `LightFearZone` (WP-D), circle radius 26 m around T; active only while `TowerPower` is ON or RESTORED and its floodlights are visible |
| Cow rule | Zorka never chooses a goal inside an active zone (goals are projected to the boundary + 2 m); if she is inside when it turns on, she flees to 40 m at trot speed; a chase target that runs inside is dropped (the chase ends as an escape, counted for escalation) |
| Light pool | the floodlights reach 36 m: `LitArea` 72 × 72 at T. Players inside it count as "lit" (cow sight 20 m), which matters only outside the 26 m zone; the cow on her edge ring (M17.4) stands inside the pool, so she is lit for filming (M3) |
| Power states | ON (start) → CUT (scripted, SPEC 4.2) → RESTORED (sync). CUT = zone off, floodlights off, the cow may enter the clearing (she still cannot enter the cabin: 1 m door) |
| After RESTORED | power never fails again in this story [D] |

### M17.4 Edge patrol (final phase)

From MILITARY on, the cow walks a ring of radius 31 m ± 3 at 1.8 m/s, stops every 40-60 s to stare at the nearest player for
6 s, bellows once per minute. She remains a normal hunter outside the zone: a player who steps beyond 26 m can be caught.

**Edge cases.** A player exactly at the boundary: the cow's reach (1.5 m) from 26 m means a player at r ≥ 24.5 m can be gored if
she stands at 26 m; so her goals are projected to 28 m [D] and the ground shows the light falloff starting at 22 m. A hand flare
outside the zone still repels her 3 m (existing).

**Tests.** Goal projection; flee on activation; chase drop on entry; ring patrol radius; no entry over 10 simulated minutes.

---

## M18. Systems that already exist, and what is missing for the new story

| System | Exists (file) | Missing for the new story (owner) |
|---|---|---|
| Hiding | `HideSpot` (kinds OTHER, LOCKER, UNDER_BED, DESK, HAY, TALL_GRASS), `HideController` (0.8/0.6 s, ±60°, hold breath 12/s), `HidingRules`, `ConcealVolume` | nothing; levels set the `kind` |
| Doors | `Door` (open 6 m, slam 15 m, locks, `breakable_by_monsters`, `monster_open`) | nothing |
| Items: pick-up, drop (G), throw (hold LMB 0.2-1.0 s, 7-13.5 m/s), heavy ×0.7, two-person carry | `WorldItem`, `Inventory`, `InventoryModel`, `HeldPose`, `ViewmodelArm` | tool dispatch for camcorder/shotgun/walkie (WP0), per-instance litres (WP-C) |
| Use: flare pistol 25 m stun, battery +50 % | `Inventory._request_fire`, `_request_battery` | shotgun (WP-C) |
| Flashlight | `Flashlight` (480 s, 18 m/30°, dims below 15 %, 4 m last-ditch, flickers near monsters) | nothing |
| Noise | `NoiseSystem` (kinds FOOTSTEP...CLIMB), `FootstepEmitter`, `BreathNoise` | new kinds not needed: use ITEM for glug/ratchet, ENGINE for crank/shot [D] |
| Stamina | `Stamina` (100, sprint 14/s, regen 20/s after 1.2 s, exhausted until 35) | coffee +30 once (WP-H) |
| Crouch / climb | `Stance`, `Climbable`, `BoostSpot`, `Player.climb_to` (4 m noise) | nothing |
| Hand flare, firecracker, alarm clock | `HandFlares`, `WorldItem` fuse, `ItemData.ring_*` | nothing |
| Notes, notebook, hints, dialogue | `NoteSheet`, `Notebook`, `HintDirector`, `HintNudge`, `DialogueDirector`, `BarkLimiter` | `Notebook.set_page(id, title, text, codes)` for the live repair checklist (WP0) |
| Voice | `VoiceChat` | walkie routing (WP-D) |
| Search containers | – | `SearchSpot` (WP0) |
| Vehicles | `Vehicle`, `CarPursuit`, `Ch5ChaseModel` | M9-M10 list (WP-C) |
| Death | `DeathDirector`, `Spectator` | permanent mode (WP0) |

### M18.4 Start kit by flags (WP0)

`Chapters.TABLE[...]["kit"]` entries become `[item_file, count_or_flag, condition_flag?]`: a count may be an int or `"flag:<name>"`
(read from story flags), an optional third element names a bool flag that must be true. Chapter Select (no flags yet) uses the
defaults: chapter 2 camcorder; chapter 3 camcorder, shotgun, 4 shells; chapter 4 camcorder, shotgun, 2 shells.

### M18.5 Resources (new `ResourcePlanner` table, WP0)

| Resource | N1 | N2 | N3 | N4 |
|---|---|---|---|---|
| Spare batteries | 1 per player (shop) | 1 per player | 1 per player (shop) | 1 per player (cabin) |
| Bottles | 4 | 6 | 8 | 2 |
| Firecrackers | 0 | 1 per player | 1 per player | 1 per player |
| Hand flares | 1 | 1 | 1 | 2 |
| Shotgun shells | – | 6 (2 loaded + 4 in the glovebox) | 2 (shop) + 4 (police, if believed) | 0 |
| Flare pistol flares | – | – | 2 with the pistol (if believed) | cabin locker: 2 / 3 / 4 / 5 for 1 / 2 / 3 / 4 players |

Per-player counts rise with the team, totals per head fall (flares), which keeps GDD 14 "the more players, the harder". [D]

---

## M19. Every interactable (prompt, gesture, sound, replicated state)

Gesture = `PlayerSync.gesture(clip, point)`; "interact @" = the hand goes to the hit point (pose layer 3d/3e). Sounds marked *
do not exist yet (WP-owner adds a CC0 or synthesised sound per `gd-sfx` / `gd-sfx-licensing` and records credits; nobody has
heard them: the developer must listen). Prompt keys checked against `localization/strings.csv`: `PROMPT_OPEN`, `PROMPT_CLIMB`,
`PROMPT_PICK_UP`, `PROMPT_HIDE`, `PROMPT_READ`, `PROMPT_RIDE`, `PROMPT_ENTER_CODE`, `MSG_LOCKED` exist; `PROMPT_SEARCH` and
`MSG_NOTHING_HERE` are new (WP0 adds them); every other key is new in its package's CSV.

| Object | Prompt key | Kind / time | Gesture | Sound | Replicated state | Owner |
|---|---|---|---|---|---|---|
| Bike | `PROMPT_RIDE` | tap | pose (ride) | `engine_bike` loop (pedal noise), bell `hit_metal` | occupants, pose, health | existing |
| Car door | `PROMPT_RIDE` | tap | pose (driver/passenger) | `door_open`/`door_close` | occupants | existing + C |
| Car ignition | `VEH_PROMPT_START` | hold 1.5 s (driver) | interact @ wheel marker | crank*, cough*, `engine_car` | engine state | C |
| Headlights / horn | key L / H | tap | – | `switch`, horn `hit_metal` (pitch 0.6) | lights on | C / existing |
| Glovebox | `VEH_PROMPT_GLOVEBOX` | tap | interact @ | `click` | opened, contents | C |
| Rear seat search | `PROMPT_SEARCH` | hold 2 s | interact @ | rummage* | searched | C |
| Trunk | `VEH_PROMPT_TRUNK` | tap | interact @ | `door_open` | stored list | C |
| Hood | `VEH_PROMPT_HOOD` | tap | interact @ | `slam_metal` | open | C |
| Filler cap | `FUEL_PROMPT_POUR` | hold litres/2 s | interact @ (low) | glug* | litres | C |
| UAZ repair points (jack, block, wheel, nuts, battery tray, distributor) | `N2_PROMPT_*` | per M11.1 | interact @ (low) / carry pose | jack creak*, ratchet*, `hit_metal` | step states | F (uses C's `RepairPoint`) |
| Tractor battery | `N2_PROMPT_UNBOLT` | hold 5 s | interact @ | ratchet* | removed | F |
| Burnt Lada trunk | `PROMPT_SEARCH` | hold 2 s | interact @ | `hit_metal` | searched | F |
| Gate (chained) | – (vehicle hit) | – | – | `bang`, `slam_metal` | broken | C (`VehicleBreakable`), F places it |
| Shop shelves / drawers / storeroom | `PROMPT_SEARCH` | hold 1.5 s | interact @ | rummage* | searched | WP0 `SearchSpot`, E places |
| Cash register | `N1_PROMPT_REGISTER` | tap | interact @ | ding* | opened | E |
| Fridge | `PROMPT_OPEN` | tap | interact @ | `door_open` | open | E |
| Shop / storeroom / house doors | `PROMPT_OPEN` | tap | interact @ | `door_open`, `door_close`, `door_locked` | open, locked | existing `Door` |
| Outhouse door | `PROMPT_OPEN` | tap | interact @ | `door_creak_open`, crow* | open, crow done | E |
| Outhouse hole | `N1_PROMPT_LOOK` | tap | interact @ (low) | drip* | – | E (`StoryProp`) |
| Bloody clothes | `N1_PROMPT_INSPECT` | tap | interact @ (low) | cloth* | found | E (`StoryProp`) |
| Camcorder (pick up) | `PROMPT_PICK_UP` | tap | interact @ (low) | `click` | holder | B / existing `WorldItem` |
| Camcorder REC / zoom / NightShot | keys | – | hold pose (3a) + view raise | beep*, zoom whirr* | recording, zoom, battery | B |
| Phone video | Q + LMB | – | hold pose | beep* | recording | B |
| Notes (map, diary, diagram) | `PROMPT_READ` | tap | interact @ | paper* | read (notebook) | existing `NoteSheet` |
| Date lock closet | `PROMPT_ENTER_CODE` | keypad UI | interact @ | `click`, `door_unlock` | solved | existing `DateLock` |
| Herd cows | – | – | – | moo | head | existing `HerdCow` |
| Hiding spots | `PROMPT_HIDE` | tap 0.8 s | hiding pose (3h) | `door_creak_open` | occupant | existing |
| Village canisters | `PROMPT_PICK_UP` | tap (heavy carry) | carry pose | `hit_metal` | litres | C items, G places |
| Hose / empty canister | `PROMPT_PICK_UP` | tap | interact @ | `click` | holder | C items, G places |
| Moskvich filler (siphon) | `FUEL_PROMPT_SIPHON` | hold 10 s | interact @ (low) | slurp* | dry | C |
| Shop window (village) | `N3_PROMPT_BREAK` | tap (with any item in hands) | throw-like swing | `glass_break` (20 m) | broken | G |
| Police TV / VCR | `TAPE_PROMPT_CONNECT` | hold 2 s (camcorder in hands) | interact @ | `click`, VCR whirr* | shown | B (`TapeScreen`), G places |
| Police officers | `N3_PROMPT_TALK` | tap | – | – | – (story) | G |
| Police safe (believe) | – (items appear) | – | – | `door_unlock` | opened | G |
| Niva | `PROMPT_RIDE` → `MSG_LOCKED` | tap | interact @ | `door_locked` | wrecked | G |
| Cabin door (tower) | `PROMPT_OPEN` | tap | interact @ | `door_open` | open | H |
| Kettle / coffee | `N4_PROMPT_COFFEE` | hold 2 s | interact @ | pour* | used per character | H |
| CCTV monitor | `N4_PROMPT_WATCH` | tap (opens a 4-view overlay while powered) | – | motor whirr* | camera pan (scripted) | H |
| Base radio | `N4_PROMPT_RADIO` | tap | interact @ | static*, squelch* | channel, call done | H |
| PC | `TAPE_PROMPT_CONNECT` | hold 2 s | interact @ | modem* | upload queue, progress | B (`TapeUpload`), H places |
| Walkie dock | `PROMPT_PICK_UP` (each handset) | tap | interact @ | `click` | handsets present | D (`WalkieDock`), H places |
| Walkie | B key / LMB channel | – | hold pose | squelch*, static* | transmitting, channel, battery | D |
| Signal-pistol locker | `PROMPT_OPEN` | tap | interact @ | `door_open` | open | H |
| Fuse panel latch / switch / relay | `PANEL_PROMPT_OPEN` / `PANEL_PROMPT_SWITCH` / `PANEL_PROMPT_RELAY` | tap / hold 0.5 s / dial UI | interact @ | `slam_metal`, clack*, tick*, arc* | open, on, relay_left | D, H places |
| Kiosk doors | `PROMPT_OPEN` | tap | interact @ | `door_open` | open | H |
| Hunter's high seat | `PROMPT_CLIMB` | tap | climb (3f) | `hit_wood` | – | existing `Climbable` |
| Lookout stairs | – (ramp) | – | – | footsteps (metal ×1.5) | – | H |
| Stepanych's body | `N4_PROMPT_INSPECT` | tap | interact @ (low) | – | found | H |

### M19.3 Cutscene registration (WP0)

`CutsceneLibrary.register(id: StringName, builder: Callable)` and `build()` looks up registered ids after its own; each chapter
calls `N<k>Scenes.register_all()` from its level `_ready()` on every peer (idempotent). `IDS` stays for the built-in scenes.

---

## M20. Input map changes (WP0, `project.godot` + `ControlBindings`)

| Action | Default | Pad | Notes |
|---|---|---|---|
| `aim` (new) | right mouse button | LT | camcorder viewfinder; the same button as `look_back` (only one applies: driving vs on foot); on the pad LT raises the phone only when no camcorder is in hands [D] |
| `reload` (new) | R | Y (hold 0.4 s; a tap stays the flashlight) | the bike bell is also R but only while riding |
| `camera_mode` (new) | N | D-pad up | NightShot |
| existing reused | `use_item` LMB, `slot_next/prev` wheel (zoom in the viewfinder), `crouch` (seat cycling in a car), `walkie_talkie` B, `headlights` L, `horn` H, `look_back` RMB, `phone` Q | | the rebinding screen lists the three new actions |
